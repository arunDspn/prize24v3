import { createHash, randomUUID } from "node:crypto";
import { HttpsError } from "firebase-functions/v2/https";
import { Access, Caller, IdentityService } from "./identity";
import { RecordData, Store, Transaction } from "./store";

const hash = (value: string): string => createHash("sha256").update(value).digest("hex");
function fail(code: ConstructorParameters<typeof HttpsError>[0], message: string): never {
  throw new HttpsError(code, message);
}
function id(value: unknown): string {
  if (typeof value !== "string" || !/^[A-Za-z0-9_-]{1,128}$/.test(value)) fail("invalid-argument", "Invalid identifier.");
  return value;
}
function name(value: unknown): string {
  if (typeof value !== "string" || !value.trim() || value.length > 100) fail("invalid-argument", "Name must contain 1–100 characters.");
  return value.trim();
}
function bool(value: unknown): boolean {
  if (typeof value !== "boolean") fail("invalid-argument", "Expected a boolean.");
  return value;
}
function fields(data: RecordData, allowed: string[]): void {
  if (Object.keys(data).some((key) => !allowed.includes(key))) fail("invalid-argument", "Unexpected fields.");
}
type Section = "shops" | "libraries" | "buckets" | "items" | "milestones";
export const SHOP_TIMEZONE = "Asia/Kolkata";
export const SHOP_CURRENCY = "INR";

/** Configuration only. Check-ins, entitlements, stock and fulfillment have no write path here. */
export class CatalogService {
  private readonly identity: IdentityService;
  constructor(readonly store: Store, readonly deploymentId: string, readonly now = () => Date.now()) {
    this.identity = new IdentityService(store, deploymentId, now);
  }

  private async record(tx: Transaction, path: string): Promise<RecordData> {
    const value = await tx.get(path);
    if (!value) fail("not-found", "Configuration record unavailable.");
    return value;
  }

  private owner(access: Access): void {
    if (access.role !== "owner") fail("permission-denied", "Owner permission required.");
  }

  private async shop(tx: Transaction, access: Access, shopId: string): Promise<RecordData> {
    if (access.role !== "owner" && (access.role !== "staff" || !access.shopIds.includes(shopId))) {
      fail("permission-denied", "Shop permission required.");
    }
    return this.record(tx, `shops/${shopId}`);
  }

  private event(tx: Transaction, caller: Caller, role: string, event: string, requestId: string, metadata: RecordData, outcome = "success"): void {
    tx.create(`audit/${randomUUID()}`, { schemaVersion: 1, deploymentId: this.deploymentId,
      actorUid: caller.uid, actorRole: role, event, requestId, timestamp: this.now(), outcome, ...metadata });
  }

  async execute(caller: Caller, operation: string, data: RecordData): Promise<RecordData> {
    const requestId = id(data.requestId);
    const requestPath = `requests/catalog-${hash(`${caller.uid}:${requestId}`)}`;
    const fingerprint = hash(JSON.stringify({ operation, fields: Object.keys(data).sort().map((key) => [key, data[key]]) }));
    // Stable across Firestore transaction retries; no user supplied IDs on creation.
    const newId = randomUUID();
    const outcome = await this.store.run(async (tx) => {
      let access: Access | undefined;
      try {
        access = await this.identity.access(tx, caller.uid);
        this.owner(access); // Also enforced before reconciling an old request.
        const previous = await tx.get(requestPath);
        if (previous) {
          if (previous.uid !== caller.uid || previous.fingerprint !== fingerprint) {
            fail("already-exists", "Request identifier already used.");
          }
          return { value: previous.result };
        }
        const result = await this.apply(tx, caller, operation, data, requestId, newId);
        tx.create(requestPath, { uid: caller.uid, scope: "catalog", fingerprint, result, timestamp: this.now() });
        return { value: result };
      } catch (error) {
        if (!(error instanceof HttpsError)) throw error;
        this.event(tx, caller, access?.role ?? "unresolved", "CATALOG_ACTION_REJECTED", requestId,
          { operation: operation.slice(0, 80), reason: error.code }, "rejected");
        return { error: { code: error.code, message: error.message } };
      }
    });
    if (outcome.error) throw new HttpsError(outcome.error.code, outcome.error.message);
    return outcome.value!;
  }

  private async apply(tx: Transaction, caller: Caller, operation: string, data: RecordData, requestId: string, newId: string): Promise<RecordData> {
    const created = { createdBy: caller.uid, createdAt: this.now() };
    const updated = { updatedBy: caller.uid, updatedAt: this.now() };
    if (operation === "createShop" || operation === "updateShop") {
      const editing = operation === "updateShop";
      fields(data, ["requestId", "name", ...(editing ? ["shopId", "revision"] : [])]);
      const shopId = editing ? id(data.shopId) : newId;
      const before = editing ? await this.record(tx, `shops/${shopId}`) : undefined;
      this.revision(before, data.revision);
      const value = { ...(before ?? { ...created, status: "active", giftLibraryId: null, milestones: [] }), ...updated,
        name: name(data.name), timezone: SHOP_TIMEZONE, currency: SHOP_CURRENCY, revision: (before?.revision ?? 0) + 1 };
      tx.set(`shops/${shopId}`, value);
      this.event(tx, caller, "owner", editing ? "SHOP_UPDATED" : "SHOP_CREATED", requestId,
        { shopId, before: before ? { name: before.name } : null, after: { name: value.name } });
      return { id: shopId, ...value };
    }
    if (operation === "setShopLibrary") {
      fields(data, ["requestId", "shopId", "libraryId", "revision"]);
      const shopId = id(data.shopId);
      const before = await this.record(tx, `shops/${shopId}`);
      this.revision(before, data.revision);
      const libraryId = data.libraryId === null ? null : id(data.libraryId);
      if (libraryId !== null && !(await this.record(tx, `libraries/${libraryId}`)).active) {
        fail("failed-precondition", "Choose an active library.");
      }
      const value = { ...before, ...updated, giftLibraryId: libraryId, revision: (before.revision ?? 0) + 1 };
      tx.set(`shops/${shopId}`, value);
      this.event(tx, caller, "owner", libraryId ? "SHOP_GIFT_LIBRARY_CONNECTED" : "SHOP_GIFT_LIBRARY_DISCONNECTED",
        requestId, { shopId, previousLibraryId: before.giftLibraryId ?? null, libraryId });
      return { id: shopId, ...value };
    }
    if (operation === "createMilestone" || operation === "updateMilestone") {
      const editing = operation === "updateMilestone";
      fields(data, ["requestId", "shopId", "visits", ...(editing ? ["id", "revision"] : [])]);
      const shopId = id(data.shopId);
      const shop = await this.record(tx, `shops/${shopId}`);
      if (!Number.isSafeInteger(data.visits) || data.visits < 1) fail("invalid-argument", "Visits must be a positive whole number.");
      const milestoneId = editing ? id(data.id) : newId;
      const milestones: RecordData[] = shop.milestones ?? [];
      const before = editing ? milestones.find(milestone => milestone.id === milestoneId) : undefined;
      if (editing && !before) fail("not-found", "Configuration record unavailable.");
      this.revision(before, data.revision);
      if (milestones.some(milestone => milestone.visits === data.visits && milestone.id !== milestoneId)) {
        fail("already-exists", "This visit threshold is already configured.");
      }
      const value = { ...(before ?? created), ...updated, id: milestoneId, shopId, visits: data.visits,
        adjustmentPolicy: "nextEligibleVisit", effectiveAt: this.now(), revision: (before?.revision ?? 0) + 1 };
      tx.set(`shops/${shopId}`, { ...shop, milestones: [...milestones.filter(milestone => milestone.id !== milestoneId), value] });
      this.event(tx, caller, "owner", editing ? "SHOP_MILESTONE_UPDATED" : "SHOP_MILESTONE_CREATED", requestId,
        { shopId, milestoneId, previousVisits: before?.visits ?? null, visits: data.visits, revision: value.revision, version: value });
      return value;
    }
    const kinds: Record<string, Section> = {
      createLibrary: "libraries", updateLibrary: "libraries", createBucket: "buckets", updateBucket: "buckets", createItem: "items", updateItem: "items",
    };
    const section = kinds[operation];
    if (!section) fail("invalid-argument", "Unknown catalog operation.");
    const editing = operation.startsWith("update");
    const isBucket = section === "buckets";
    const isItem = section === "items";
    fields(data, ["requestId", "name", "active", ...(editing ? ["id", "revision"] : []),
      ...(isBucket || isItem ? ["libraryId"] : []), ...(isItem ? ["bucketId"] : []), ...(isBucket ? ["independentAllocationEnabled"] : [])]);
    const recordId = editing ? id(data.id) : newId;
    const libraryId = isBucket || isItem ? id(data.libraryId) : undefined;
    const bucketId = isItem ? id(data.bucketId) : undefined;
    const collection = section;
    const before = editing ? await this.record(tx, `${collection}/${recordId}`) : undefined;
    if (before && ((isBucket || isItem) && before.libraryId !== libraryId || isItem && before.bucketId !== bucketId)) {
      fail("not-found", "Configuration record unavailable.");
    }
    this.revision(before, data.revision);
    if (libraryId) await this.record(tx, `libraries/${libraryId}`);
    if (bucketId) await this.bucket(tx, libraryId!, bucketId);
    const enabled = isBucket ? (data.independentAllocationEnabled === undefined && !editing ? false : bool(data.independentAllocationEnabled)) : undefined;
    const value = { ...(before ?? created), ...updated, name: name(data.name), active: bool(data.active),
      ...(libraryId ? { libraryId } : {}), ...(bucketId ? { bucketId } : {}),
      ...(isBucket ? { independentAllocationEnabled: enabled,
        permissionUpdatedBy: caller.uid, permissionUpdatedAt: this.now() } : {}), revision: (before?.revision ?? 0) + 1 };
    tx.set(`${collection}/${recordId}`, value);
    const type = section === "libraries" ? "LIBRARY" : isBucket ? "BUCKET" : "ITEM";
    this.event(tx, caller, "owner", `GIFT_${type}_${editing ? "UPDATED" : "CREATED"}`, requestId,
      { recordId, libraryId: libraryId ?? recordId, bucketId: bucketId ?? (isBucket ? recordId : null),
        before: before ? { name: before.name, active: before.active, ...(isBucket ? { independentAllocationEnabled: before.independentAllocationEnabled ?? false } : {}) } : null,
        after: { name: value.name, active: value.active, ...(isBucket ? { independentAllocationEnabled: enabled } : {}) } });
    return { id: recordId, ...value };
  }

  private revision(before: RecordData | undefined, expected: unknown): void {
    if (before && (!Number.isSafeInteger(expected) || expected !== (before.revision ?? 0))) {
      fail("failed-precondition", "Configuration changed. Reload before saving.");
    }
  }

  private async bucket(tx: Transaction, libraryId: string, bucketId: string): Promise<RecordData> {
    const bucket = await this.record(tx, `buckets/${bucketId}`);
    if (bucket.libraryId !== libraryId) fail("not-found", "Configuration record unavailable.");
    return bucket;
  }

  private async authorizePage(tx: Transaction, caller: Caller, section: Section, libraryId?: string, bucketId?: string, shopId?: string): Promise<Access> {
    const access = await this.identity.access(tx, caller.uid);
    if (access.role === "customer") fail("permission-denied", "Staff permission required.");
    if (access.role === "staff") {
      if (!shopId) fail("permission-denied", "Select an assigned shop.");
      const shop = await this.shop(tx, access, shopId);
      if (!["shops", "milestones"].includes(section) && (!shop.giftLibraryId || shop.giftLibraryId !== libraryId)) {
        fail("permission-denied", "Library is not connected to this shop.");
      }
    } else if (shopId) await this.shop(tx, access, shopId);
    if (libraryId) await this.record(tx, `libraries/${libraryId}`);
    if (bucketId) await this.bucket(tx, id(libraryId), bucketId);
    return access;
  }

  async page(caller: Caller, data: RecordData): Promise<RecordData> {
    fields(data, ["section", "cursor", "shopId", "libraryId", "bucketId"]);
    const section = data.section as Section;
    if (!["shops", "libraries", "buckets", "items", "milestones"].includes(section)) fail("invalid-argument", "Invalid section.");
    const libraryId = data.libraryId === undefined ? undefined : id(data.libraryId);
    const bucketId = data.bucketId === undefined ? undefined : id(data.bucketId);
    const shopId = data.shopId === undefined ? undefined : id(data.shopId);
    const cursor = data.cursor === undefined ? undefined : id(data.cursor);
    if (section === "milestones" && !shopId) fail("invalid-argument", "Select a shop.");
    if ((section === "buckets" || section === "items") && !libraryId || section === "items" && !bucketId) {
      fail("invalid-argument", "Select the parent library or bucket.");
    }
    if (section === "milestones") {
      return this.store.run(async tx => {
        const access = await this.authorizePage(tx, caller, section, libraryId, bucketId, shopId);
        const shop = await this.record(tx, `shops/${shopId}`);
        const milestones: RecordData[] = shop.milestones ?? [];
        const records = milestones.filter(m => !cursor || m.id > cursor)
          .sort((a, b) => a.id < b.id ? -1 : a.id > b.id ? 1 : 0).slice(0, 50);
        return { items: access.role === "owner" ? records : records.map(m => ({ id: m.id, visits: m.visits })),
          nextCursor: records.length === 50 ? records.at(-1)!.id : null };
      });
    }
    if ((section === "shops" && shopId) || (section === "libraries" && libraryId)) {
      return this.store.run(async (tx) => {
        const access = await this.authorizePage(tx, caller, section, libraryId, bucketId, shopId);
        const recordId = section === "shops" ? shopId! : libraryId!;
        const value = await this.record(tx, `${section}/${recordId}`);
        return { items: [{ id: recordId, ...(access.role === "owner" ? value :
          { name: value.name, ...(section === "shops" ? { status: value.status, giftLibraryId: value.giftLibraryId ?? null } : { active: value.active }) }) }], nextCursor: null };
      });
    }
    const filters: Record<string, string> = {};
    if (section === "buckets" || section === "items") filters.libraryId = libraryId!;
    if (section === "items") filters.bucketId = bucketId!;
    await this.store.run((tx) => this.authorizePage(tx, caller, section, libraryId, bucketId, shopId));
    const records = await this.store.list(section, 50, cursor, filters);
    // Close the revocation/disconnection window while the paged query was in flight.
    const access = await this.store.run((tx) => this.authorizePage(tx, caller, section, libraryId, bucketId, shopId));
    let items = records;
    if (access.role === "staff") {
      if (section === "libraries") items = items.filter((r) => r.id === libraryId);
      items = items.map((r) => ({ id: r.id, name: r.name, active: r.active,
        ...(section === "buckets" ? { independentAllocationEnabled: r.independentAllocationEnabled === true } : {}) }));
    }
    return { items, nextCursor: records.length === 50 ? records.at(-1)!.id : null };
  }
}
