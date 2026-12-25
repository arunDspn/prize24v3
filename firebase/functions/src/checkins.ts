import { createHash, randomUUID } from "node:crypto";
import { HttpsError } from "firebase-functions/v2/https";
import { SHOP_CURRENCY, SHOP_TIMEZONE } from "./catalog";
import { Access, Caller, IdentityService } from "./identity";
import { nextMilestoneVisit } from "./milestones";
import { RecordData, Store, Transaction } from "./store";

export const key = (...parts: string[]): string => createHash("sha256").update(JSON.stringify(parts)).digest("hex");
const pageSize = 50;
export function fail(code: ConstructorParameters<typeof HttpsError>[0], message: string, reason?: string): never {
  throw new HttpsError(code, message, reason ? { reason } : undefined);
}
export function id(value: unknown): string {
  if (typeof value !== "string" || !/^[A-Za-z0-9_-]{1,128}$/.test(value)) fail("invalid-argument", "Invalid identifier.");
  return value;
}
export function customerUid(value: unknown): string {
  if (typeof value !== "string" || !value || value.length > 128 ||
      value.trim() !== value || value.includes("/") || value === "." || value === "..") {
    fail("invalid-argument", "Invalid Customer QR.", "invalid_customer");
  }
  return value;
}
export function fields(data: RecordData, allowed: string[]): void {
  if (Object.keys(data).some(field => !allowed.includes(field))) fail("invalid-argument", "Unexpected fields.");
}
export function localDate(timestamp: number): string {
  const parts = new Intl.DateTimeFormat("en-CA", { timeZone: SHOP_TIMEZONE, year: "numeric", month: "2-digit", day: "2-digit" }).formatToParts(timestamp);
  const part = (type: string) => parts.find(p => p.type === type)!.value;
  return [part("year"), part("month"), part("day")].join("-");
}

export async function authorizedShop(tx: Transaction, access: Access, shopId: string): Promise<RecordData> {
  if (access.role !== "owner" && (access.role !== "staff" || !access.shopIds.includes(shopId))) {
    fail("permission-denied", "Shop permission required.");
  }
  const shop = await tx.get(`shops/${shopId}`);
  if (!shop || shop.status !== "active") fail("failed-precondition", "Shop is unavailable.", "shop_unavailable");
  return shop;
}

export async function activeCustomer(tx: Transaction, uid: string): Promise<Access> {
  const recipient = await tx.get(`users/${uid}`);
  if (!recipient || recipient.role !== "customer" || recipient.status !== "active" ||
      !Array.isArray(recipient.shopIds) || recipient.shopIds.length !== 0 || typeof recipient.displayName !== "string") {
    fail("failed-precondition", "Scan an active Customer QR.", "invalid_customer");
  }
  return recipient as Access;
}

export class CheckInService {
  private readonly identity: IdentityService;
  constructor(readonly store: Store, readonly deploymentId: string, readonly now = () => Date.now()) {
    this.identity = new IdentityService(store, deploymentId, now);
  }

  private event(tx: Transaction, caller: Caller, role: string, event: string, requestId: string,
    timestamp: number, context: RecordData, outcome = "success"): void {
    tx.create(`audit/${randomUUID()}`, { schemaVersion: 1, deploymentId: this.deploymentId,
      actorUid: caller.uid, actorRole: role, event, requestId, timestamp, outcome, ...context });
  }

  async execute(caller: Caller, operation: string, data: RecordData): Promise<RecordData> {
    const requestId = id(data.requestId);
    const requestPath = `requests/checkin-${key(caller.uid, requestId)}`;
    const fingerprint = key(JSON.stringify({ operation, fields: Object.keys(data).sort().map(field => [field, data[field]]) }));
    const timestamp = this.now();
    const outcome = await this.store.run(async tx => {
      let access: Access | undefined;
      let shopId: string | undefined;
      let uid: string | undefined;
      let canSaveRejection = false;
      try {
        access = await this.identity.access(tx, caller.uid);
        shopId = id(data.shopId);
        const shop = await authorizedShop(tx, access, shopId);
        if (operation !== "lookup" && operation !== "credit") fail("invalid-argument", "Unknown check-in operation.");
        const previous = await tx.get(requestPath);
        if (previous) {
          if (previous.uid !== caller.uid || previous.fingerprint !== fingerprint) fail("already-exists", "Request identifier already used.");
          return previous.error ? { error: previous.error } : { value: previous.result };
        }
        canSaveRejection = true;
        uid = customerUid(data.customerUid);
        const recipient = await activeCustomer(tx, uid);
        if (operation === "lookup") {
          fields(data, ["requestId", "shopId", "customerUid"]);
          return { value: { displayName: recipient.displayName, shopName: shop.name } };
        }
        fields(data, ["requestId", "shopId", "customerUid", "billNumber", "billAmountMinor"]);
        const value = await this.credit(tx, caller, access, shopId, shop, uid, data, requestId, timestamp);
        tx.create(requestPath, { uid: caller.uid, scope: "checkin", fingerprint, result: value, timestamp });
        return { value };
      } catch (error) {
        if (!(error instanceof HttpsError)) throw error;
        const reason = (error.details as RecordData | undefined)?.reason ?? error.code;
        const event = reason === "duplicate_day" ? "CHECKIN_DUPLICATE_DAY" :
          reason === "duplicate_bill" ? "BILL_NUMBER_DUPLICATE" : "CHECKIN_REJECTED";
        this.event(tx, caller, access?.role ?? "unresolved", event, requestId, timestamp,
          { shopId: shopId ?? null, customerUid: uid ?? null, reason, operation: operation.slice(0, 40),
            shopLocalDate: localDate(timestamp),
            ...(operation === "credit" && canSaveRejection ? {
              billNumber: typeof data.billNumber === "string" ? data.billNumber.trim().slice(0, 128) : null,
              billAmountMinor: Number.isSafeInteger(data.billAmountMinor) ? data.billAmountMinor : null,
            } : {}) }, "rejected");
        const rejection = { code: error.code, message: error.message, reason };
        if (canSaveRejection) tx.create(requestPath, { uid: caller.uid, scope: "checkin", fingerprint, error: rejection, timestamp });
        return { error: rejection };
      }
    });
    if (outcome.error) throw new HttpsError(outcome.error.code, outcome.error.message, { reason: outcome.error.reason });
    return outcome.value!;
  }

  private async credit(tx: Transaction, caller: Caller, access: Access, shopId: string,
    shop: RecordData, uid: string, data: RecordData, requestId: string, timestamp: number): Promise<RecordData> {
    const billNumber = typeof data.billNumber === "string" ? data.billNumber.trim() : "";
    const billAmountMinor = data.billAmountMinor;
    if (!billNumber || billNumber.length > 128 || !Number.isSafeInteger(billAmountMinor) || billAmountMinor <= 0) {
      fail("invalid-argument", "Enter a bill number and positive INR amount.", "invalid_bill");
    }
    const date = localDate(timestamp);
    const checkInId = key(shopId, uid, date);
    const billKey = key(shopId, billNumber);
    const progressId = key(shopId, uid);
    const [existingBill, existingDay, progress, follow] = await Promise.all([
      tx.get(`billKeys/${billKey}`), tx.get(`checkIns/${checkInId}`),
      tx.get(`shopProgress/${progressId}`), tx.get(`follows/${progressId}`),
    ]);
    if (existingBill) fail("already-exists", "This bill number was already used at this shop.", "duplicate_bill");
    if (existingDay) fail("already-exists", "Customer already checked in at this shop today.", "duplicate_day");
    const oldCount = progress ? progress.eligibleVisitCount : 0;
    if (!Number.isSafeInteger(oldCount) || oldCount < 0 || oldCount >= Number.MAX_SAFE_INTEGER) {
      fail("failed-precondition", "Visit progress is unavailable.");
    }
    const count = oldCount + 1;
    const milestones = await this.milestones(tx, shopId, uid, shop, oldCount);
    const earned = milestones.filter(m => m.nextVisit === count).map(m => ({
      id: m.entitlementId, customerUid: uid, shopId, milestoneId: m.terms.id,
      milestoneSnapshot: m.terms, triggerCheckInId: checkInId, achievedAt: timestamp,
      achievedVisitCount: count, giftLibraryIdAtEarn: shop.giftLibraryId ?? null,
      origin: "milestone", status: "PENDING_OWNER_ALLOCATION", allocationId: null,
    }));
    const visit = { shopId, customerUid: uid, scannedByUid: caller.uid, scannerRoleAtTime: access.role,
      billNumber, billAmountMinor, currency: SHOP_CURRENCY, checkedInAt: timestamp, shopLocalDate: date,
      shopTimezoneAtEvent: SHOP_TIMEZONE, requestId, eligibilityRuleVersion: 1, resultingVisitCount: count };
    const context = { shopId, customerUid: uid, checkInId, shopLocalDate: date };
    // All validation and reads precede the first write, including milestone reads.
    tx.create(`checkIns/${checkInId}`, visit);
    tx.create(`billKeys/${billKey}`, { shopId, billNumber, checkInId });
    tx.set(`shopProgress/${progressId}`, { ...progress, shopId, customerUid: uid,
      eligibleVisitCount: count, lastEligibleCheckInAt: timestamp, lastCreditedLocalDate: date, updatedAt: timestamp });
    this.event(tx, caller, access.role, "CHECKIN_COMPLETED", requestId, timestamp,
      { ...context, ...visit, previousVisitCount: oldCount, entitlementIds: earned.map(e => e.id) });
    for (const entitlement of earned) {
      tx.create(`milestoneEntitlements/${entitlement.id}`, entitlement);
      this.event(tx, caller, access.role, "MILESTONE_EARNED", requestId, timestamp,
        { ...context, entitlementId: entitlement.id, milestoneId: entitlement.milestoneId,
          milestoneSnapshot: entitlement.milestoneSnapshot, achievedVisitCount: count });
    }
    if (!progress && !follow) {
      tx.create(`follows/${progressId}`, { shopId, customerUid: uid, status: "active",
        followSource: "first_eligible_checkin", firstFollowedAt: timestamp, updatedAt: timestamp, unfollowedAt: null });
      this.event(tx, caller, access.role, "FOLLOW_CREATED", requestId, timestamp, context);
    } else if (follow?.status === "unfollowed") {
      tx.set(`follows/${progressId}`, { ...follow, status: "active", followSource: "eligible_checkin_refollow",
        followedAgainAt: timestamp, updatedAt: timestamp, unfollowedAt: null });
      this.event(tx, caller, access.role, "FOLLOW_REACTIVATED", requestId, timestamp, context);
    }
    return { checkInId, shopLocalDate: date, eligibleVisitCount: count, earned: earned.map(e => ({
      id: e.id, visits: e.milestoneSnapshot.visits, achievedVisitCount: count,
    })) };
  }

  private async milestones(tx: Transaction, shopId: string, uid: string, shop: RecordData, count: number) {
    const terms: RecordData[] = shop.milestones ?? [];
    return Promise.all(terms.map(async term => {
      const entitlementId = key(shopId, uid, id(term.id));
      const entitlement = await tx.get(`milestoneEntitlements/${entitlementId}`);
      return { terms: term, entitlementId, entitlement,
        nextVisit: nextMilestoneVisit({ visits: term.visits, revision: term.revision }, count, Boolean(entitlement)) };
    }));
  }

  async page(caller: Caller, data: RecordData): Promise<RecordData> {
    const cursor = data.cursor === undefined ? undefined : id(data.cursor);
    if (data.section === "progress") {
      fields(data, ["section", "cursor"]);
      const authorize = async (tx: Transaction) => {
        if ((await this.identity.access(tx, caller.uid)).role !== "customer") fail("permission-denied", "Customer permission required.");
      };
      await this.store.run(authorize);
      const records = await this.store.list("shopProgress", pageSize, cursor, { customerUid: caller.uid });
      const items = await this.store.run(async tx => {
        await authorize(tx);
        return Promise.all(records.map(async record => {
          const progress = (await tx.get(`shopProgress/${record.id}`))!;
          const shop = await tx.get(`shops/${progress.shopId}`);
          const milestones = shop ? await this.milestones(tx, progress.shopId, caller.uid, shop, progress.eligibleVisitCount) : [];
          const upcoming = milestones.flatMap(m => m.nextVisit === null ? [] : [m.nextVisit]);
          return { id: record.id, shopId: progress.shopId, shopName: shop?.name ?? progress.shopId,
            eligibleVisitCount: progress.eligibleVisitCount, lastCreditedLocalDate: progress.lastCreditedLocalDate,
            nextMilestoneVisit: upcoming.length ? Math.min(...upcoming) : null,
            earned: milestones.flatMap(m => m.entitlement ? [{ id: m.entitlementId,
              visits: m.entitlement.milestoneSnapshot.visits, achievedVisitCount: m.entitlement.achievedVisitCount,
              status: m.entitlement.status }] : []) };
        }));
      });
      return { items, nextCursor: records.length === pageSize ? records.at(-1)!.id : null };
    }
    if (data.section === "buckets") {
      fields(data, ["section", "cursor", "shopId", "entitlementId"]);
      const shopId = id(data.shopId);
      const entitlementId = id(data.entitlementId);
      const authorize = async (tx: Transaction) => {
        const access = await this.identity.access(tx, caller.uid);
        const shop = await authorizedShop(tx, access, shopId);
        const entitlement = await tx.get(`milestoneEntitlements/${entitlementId}`);
        if (!entitlement || entitlement.shopId !== shopId || entitlement.status !== "PENDING_OWNER_ALLOCATION") {
          fail("failed-precondition", "Pending milestone unavailable.");
        }
        const libraryId = shop.giftLibraryId;
        if (!libraryId || (await tx.get(`libraries/${libraryId}`))?.active !== true) return null;
        return libraryId as string;
      };
      const libraryId = await this.store.run(authorize);
      if (!libraryId) return { items: [], nextCursor: null };
      const records = await this.store.list("buckets", pageSize, cursor, { libraryId, active: true });
      const items = await this.store.run(async tx => {
        if (await authorize(tx) !== libraryId) fail("failed-precondition", "Connected library changed. Reload.");
        const current = await Promise.all(records.map(async record => {
          const bucket = await tx.get(`buckets/${record.id}`);
          return bucket?.active === true && bucket.libraryId === libraryId ? { id: record.id, name: bucket.name } : null;
        }));
        return current.filter(item => item !== null);
      });
      return { items, nextCursor: records.length === pageSize ? records.at(-1)!.id : null };
    }
    return fail("invalid-argument", "Unknown loyalty section.");
  }
}
