import { randomUUID } from "node:crypto";
import { HttpsError } from "firebase-functions/v2/https";
import { activeCustomer, authorizedShop, customerUid, fail, fields, id, key, localDate } from "./checkins";
import { Access, Caller, IdentityService } from "./identity";
import { Filters, RecordData, Store, Transaction } from "./store";

const PENDING = "PENDING_OWNER_ALLOCATION";
const ALLOCATED = "ALLOCATED";
const REDEEMED = "REDEEMED";
const pageSize = 50;
const independentId = (shopId: string, uid: string, itemId: string, date: string) => key("independent", shopId, uid, itemId, date);

export class RewardService {
  private readonly identity: IdentityService;
  constructor(readonly store: Store, readonly deploymentId: string, readonly now = () => Date.now()) {
    this.identity = new IdentityService(store, deploymentId, now);
  }

  private async entitlement(tx: Transaction, shopId: string, entitlementId: string): Promise<RecordData> {
    const record = await tx.get(`milestoneEntitlements/${entitlementId}`);
    if (!record || record.shopId !== shopId || record.status !== PENDING || record.allocationId) {
      fail("failed-precondition", "Pending milestone unavailable.", "milestone_unavailable");
    }
    return record;
  }

  private async bucket(tx: Transaction, shop: RecordData, bucketId: string, independent: boolean) {
    const libraryId = shop.giftLibraryId;
    const library = libraryId ? await tx.get(`libraries/${libraryId}`) : undefined;
    const bucket = await tx.get(`buckets/${bucketId}`);
    if (!library || library.active !== true || !bucket || bucket.active !== true || bucket.libraryId !== libraryId) {
      fail("failed-precondition", "Gift bucket is unavailable in the connected library.", "bucket_unavailable");
    }
    if (independent && bucket.independentAllocationEnabled !== true) {
      fail("failed-precondition", "Independent allocation is disabled for this bucket.", "bucket_disabled");
    }
    return { libraryId: libraryId as string, library, bucket };
  }

  private event(tx: Transaction, caller: Caller, role: string, event: string, requestId: string,
    timestamp: number, context: RecordData, outcome = "success"): void {
    tx.create(`audit/${randomUUID()}`, { schemaVersion: 1, deploymentId: this.deploymentId,
      actorUid: caller.uid, actorRole: role, event, requestId, timestamp, outcome, ...context });
  }

  async execute(caller: Caller, operation: string, data: RecordData): Promise<RecordData> {
    const allowedFields: Record<string, string[]> = {
      lookupGift: ["bucketId", "customerUid"],
      prepareMilestone: ["entitlementId", "bucketId", "itemId"],
      allocateMilestone: ["entitlementId", "bucketId", "itemId"],
      allocateIndependent: ["bucketId", "itemId", "customerUid"],
      redeemGift: ["allocationId"],
    };
    if (!Object.hasOwn(allowedFields, operation)) fail("invalid-argument", "Unknown gift operation.");
    const requestId = id(data.requestId);
    const requestPath = `requests/gift-${key(caller.uid, requestId)}`;
    const fingerprint = key(JSON.stringify({ operation, fields: Object.keys(data).sort().map(field => [field, data[field]]) }));
    const timestamp = this.now();
    const outcome = await this.store.run(async tx => {
      let access: Access | undefined;
      let shopId: string | undefined;
      let context: RecordData = {};
      let canSaveRejection = false;
      try {
        access = await this.identity.access(tx, caller.uid);
        shopId = id(data.shopId);
        if (["allocateMilestone", "redeemGift"].includes(operation) && access.role !== "owner") {
          fail("permission-denied", "Owner confirmation required.");
        }
        const shop = await authorizedShop(tx, access, shopId);
        const previous = await tx.get(requestPath);
        if (previous) {
          if (previous.uid !== caller.uid || previous.fingerprint !== fingerprint) fail("already-exists", "Request identifier already used.");
          return previous.error ? { error: previous.error } : { value: previous.result };
        }
        canSaveRejection = true;
        fields(data, ["requestId", "shopId", ...allowedFields[operation]]);
        // Preserve validated references in rejection events, without copying arbitrary input.
        context = { shopId };
        for (const field of ["bucketId", "itemId", "entitlementId", "allocationId"]) {
          if (data[field] !== undefined) context[field] = id(data[field]);
        }
        if (data.customerUid !== undefined) context.customerUid = customerUid(data.customerUid);
        let value: RecordData;
        if (operation === "redeemGift") {
          value = await this.redeem(tx, caller, shopId, context.allocationId, requestId, timestamp);
        } else {
          const independent = operation === "lookupGift" || operation === "allocateIndependent";
          const entitlement = independent ? null : await this.entitlement(tx, shopId, id(context.entitlementId));
          const uid = customerUid(independent ? context.customerUid : entitlement!.customerUid);
          context.customerUid = uid;
          const recipient = await activeCustomer(tx, uid);
          const { libraryId, library, bucket } = await this.bucket(tx, shop, id(context.bucketId), independent);
          context.libraryId = libraryId;
          if (operation === "lookupGift") {
            return { value: { customerUid: uid, displayName: recipient.displayName, shopName: shop.name, bucketName: bucket.name } };
          }
          const itemId = id(context.itemId);
          const item = await tx.get(`items/${itemId}`);
          if (!item || item.active !== true || item.libraryId !== libraryId || item.bucketId !== context.bucketId) {
            fail("failed-precondition", "Gift item is unavailable.", "item_unavailable");
          }
          const itemSnapshot = { name: item.name, libraryName: library.name, bucketName: bucket.name, revision: item.revision ?? 0 };
          const selection = { libraryId, bucketId: context.bucketId, itemId, itemSnapshot,
            selectedByUid: caller.uid, selectorRoleAtTime: access.role, selectedAt: timestamp };
          if (operation === "prepareMilestone") {
            tx.set(`milestoneEntitlements/${context.entitlementId}`, { ...entitlement, selection });
            this.event(tx, caller, access.role, "MILESTONE_GIFT_SELECTION_PREPARED", requestId, timestamp, { ...context, selection });
            value = { status: PENDING, entitlementId: context.entitlementId, itemSnapshot };
          } else {
            const date = localDate(timestamp);
            const allocationId = independent ? independentId(shopId, uid, itemId, date) : key("milestone", context.entitlementId);
            if (await tx.get(`allocations/${allocationId}`)) {
              fail("already-exists", independent ? "This Customer already received this item allocation at this shop today." : "Milestone already allocated.",
                independent ? "duplicate_gift_day" : "milestone_unavailable");
            }
            const prepared = entitlement?.selection;
            const initiator = prepared?.itemId === itemId && prepared.libraryId === libraryId && prepared.bucketId === context.bucketId ? prepared : selection;
            const allocation = { ...context, allocationId, customerUid: uid, shopName: shop.name,
              libraryId, itemSnapshot, quantity: 1, entitlementId: entitlement ? context.entitlementId : null,
              triggerCheckInId: entitlement?.triggerCheckInId ?? null, milestoneSnapshot: entitlement?.milestoneSnapshot ?? null,
              origin: independent ? "independent_bucket_scan" : "milestone", status: ALLOCATED,
              initiatedByUid: initiator.selectedByUid, initiatorRoleAtTime: initiator.selectorRoleAtTime,
              allocatedByUid: caller.uid, allocatorRoleAtTime: access.role, approvedByUid: independent ? null : caller.uid,
              allocatedAt: timestamp, shopLocalDate: date, requestId, redeemedByUid: null, redeemedAt: null };
            tx.create(`allocations/${allocationId}`, allocation);
            if (entitlement) tx.set(`milestoneEntitlements/${context.entitlementId}`, { ...entitlement,
              status: ALLOCATED, allocationId, allocatedAt: timestamp, allocatedByUid: caller.uid });
            this.event(tx, caller, access.role, independent ? "BUCKET_GIFT_ALLOCATED" : "MILESTONE_GIFT_ALLOCATED",
              requestId, timestamp, allocation);
            value = { allocationId, status: ALLOCATED, itemSnapshot };
          }
        }
        tx.create(requestPath, { uid: caller.uid, scope: "gift", fingerprint, result: value, timestamp });
        return { value };
      } catch (error) {
        if (!(error instanceof HttpsError)) throw error;
        const reason = (error.details as RecordData | undefined)?.reason ?? error.code;
        this.event(tx, caller, access?.role ?? "unresolved", operation === "redeemGift" ? "GIFT_REDEMPTION_REJECTED" : "GIFT_ALLOCATION_FAILED",
          requestId, timestamp, { ...context, shopId: shopId ?? null, operation, reason }, "rejected");
        const rejection = { code: error.code, message: error.message, reason };
        if (canSaveRejection) tx.create(requestPath, { uid: caller.uid, scope: "gift", fingerprint, error: rejection, timestamp });
        return { error: rejection };
      }
    });
    if (outcome.error) throw new HttpsError(outcome.error.code, outcome.error.message, { reason: outcome.error.reason });
    return outcome.value!;
  }

  private async redeem(tx: Transaction, caller: Caller, shopId: string, allocationId: string,
    requestId: string, timestamp: number): Promise<RecordData> {
    const allocation = await tx.get(`allocations/${id(allocationId)}`);
    if (!allocation || allocation.shopId !== shopId || allocation.status !== ALLOCATED) {
      fail("failed-precondition", "Gift is unavailable for handover.", "handover_unavailable");
    }
    // The committed allocation remains valid through catalog edits and bucket permission changes.
    const redeemed = { ...allocation, status: REDEEMED, redeemedByUid: caller.uid, redeemedAt: timestamp, redemptionRequestId: requestId };
    tx.set(`allocations/${allocationId}`, redeemed);
    this.event(tx, caller, "owner", "GIFT_REDEEMED", requestId, timestamp, {
      allocationId, shopId, customerUid: allocation.customerUid, libraryId: allocation.libraryId,
      bucketId: allocation.bucketId, itemId: allocation.itemId, origin: allocation.origin,
      entitlementId: allocation.entitlementId, triggerCheckInId: allocation.triggerCheckInId,
      redeemedByUid: caller.uid, redeemedAt: timestamp,
    });
    return { allocationId, status: REDEEMED, itemSnapshot: allocation.itemSnapshot };
  }

  async page(caller: Caller, data: RecordData): Promise<RecordData> {
    const cursor = data.cursor === undefined ? undefined : id(data.cursor);
    const section = data.section;
    if (section === "giftItems") return this.items(caller, data, cursor);
    if (section === "giftShops") {
      fields(data, ["section", "cursor", "libraryId", "bucketId"]);
      const libraryId = id(data.libraryId);
      const authorize = async (tx: Transaction) => {
        if ((await this.identity.access(tx, caller.uid)).role !== "owner") fail("permission-denied", "Owner permission required.");
        await this.bucket(tx, { giftLibraryId: libraryId }, id(data.bucketId), true);
      };
      await this.store.run(authorize);
      const records = await this.store.list("shops", pageSize, cursor, { giftLibraryId: libraryId, status: "active" });
      const items = await this.store.run(async tx => {
        await authorize(tx);
        return (await Promise.all(records.map(async record => {
          const shop = await tx.get(`shops/${record.id}`);
          return shop?.status === "active" && shop.giftLibraryId === libraryId ? { id: record.id, name: shop.name } : null;
        }))).filter(item => item !== null);
      });
      return { items, nextCursor: records.length === pageSize ? records.at(-1)!.id : null };
    }
    const own = ["myPendingGifts", "myAvailableGifts", "myRedeemedGifts"].includes(section);
    const pending = section === "giftPending" || section === "myPendingGifts";
    if (!own && !["giftPending", "giftHandovers"].includes(section)) fail("invalid-argument", "Unknown gift section.");
    fields(data, own ? ["section", "cursor"] : ["section", "cursor", "shopId"]);
    const shopId = own ? undefined : id(data.shopId);
    const authorize = async (tx: Transaction) => {
      const access = await this.identity.access(tx, caller.uid);
      if (access.role !== (own ? "customer" : "owner")) fail("permission-denied", "Reward permission required.");
      if (shopId) await authorizedShop(tx, access, shopId);
    };
    const collection = pending ? "milestoneEntitlements" : "allocations";
    const filters: Filters = own ? { customerUid: caller.uid } : { shopId: shopId! };
    if (pending) filters.status = PENDING;
    else filters.status = section === "myRedeemedGifts" ? REDEEMED : ALLOCATED;
    await this.store.run(authorize);
    const records = await this.store.list(collection, pageSize, cursor, filters);
    const items = await this.store.run(async tx => {
      await authorize(tx);
      return (await Promise.all(records.map(async record => {
        const current = await tx.get(`${collection}/${record.id}`);
        if (!current || Object.entries(filters).some(([field, value]) => current[field] !== value)) return null;
        const shop = await tx.get(`shops/${current.shopId}`);
        const recipient = own ? null : await tx.get(`users/${current.customerUid}`);
        const context = { id: record.id, shopId: current.shopId, shopName: current.shopName ?? shop?.name ?? current.shopId,
          status: current.status, origin: current.origin, ...(!own ? { customerUid: current.customerUid, customerName: recipient?.displayName ?? current.customerUid } : {}) };
        if (pending) return { ...context, visits: current.milestoneSnapshot.visits, achievedVisitCount: current.achievedVisitCount,
          achievedAt: current.achievedAt, ...(!own ? { selection: current.selection ?? null } : {}) };
        return { ...context, itemSnapshot: current.itemSnapshot, quantity: current.quantity, allocatedAt: current.allocatedAt,
          redeemedAt: current.redeemedAt, entitlementId: current.entitlementId, visits: current.milestoneSnapshot?.visits ?? null };
      }))).filter(item => item !== null);
    });
    return { items, nextCursor: records.length === pageSize ? records.at(-1)!.id : null };
  }

  private async items(caller: Caller, data: RecordData, cursor?: string): Promise<RecordData> {
    const independent = data.entitlementId === undefined;
    fields(data, ["section", "cursor", "shopId", "bucketId", independent ? "customerUid" : "entitlementId"]);
    const shopId = id(data.shopId);
    const bucketId = id(data.bucketId);
    const authorize = async (tx: Transaction) => {
      const access = await this.identity.access(tx, caller.uid);
      const shop = await authorizedShop(tx, access, shopId);
      const entitlement = independent ? null : await this.entitlement(tx, shopId, id(data.entitlementId));
      const uid = customerUid(independent ? data.customerUid : entitlement!.customerUid);
      const recipient = await activeCustomer(tx, uid);
      const { libraryId, bucket } = await this.bucket(tx, shop, bucketId, independent);
      return { libraryId, bucketName: bucket.name, shopName: shop.name, uid, customerName: recipient.displayName,
        visits: entitlement?.milestoneSnapshot.visits ?? null, preparedItemId: entitlement?.selection?.itemId ?? null };
    };
    const initial = await this.store.run(authorize);
    const records = await this.store.list("items", pageSize, cursor, { libraryId: initial.libraryId, bucketId });
    const date = localDate(this.now());
    const items = await this.store.run(async tx => {
      const context = await authorize(tx);
      if (context.libraryId !== initial.libraryId) fail("failed-precondition", "Connected library changed. Reload.");
      return (await Promise.all(records.map(async record => {
        const item = await tx.get(`items/${record.id}`);
        if (item?.active !== true || item.libraryId !== context.libraryId || item.bucketId !== bucketId) return null;
        const alreadyAllocated = independent && !!(await tx.get(`allocations/${independentId(shopId, context.uid, record.id, date)}`));
        return { id: record.id, name: item.name, alreadyAllocated, shopName: context.shopName, customerName: context.customerName,
          bucketName: context.bucketName, visits: context.visits, prepared: context.preparedItemId === record.id };
      }))).filter(item => item !== null);
    });
    return { items, nextCursor: records.length === pageSize ? records.at(-1)!.id : null };
  }
}
