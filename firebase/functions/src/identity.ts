import { createHash, randomUUID } from "node:crypto";
import { HttpsError } from "firebase-functions/v2/https";
import { RecordData, Store, Transaction } from "./store";

export interface Caller {
  uid: string;
  token: { email?: string; email_verified?: boolean; name?: string; firebase?: { sign_in_provider?: string } };
}
export type Role = "customer" | "staff" | "owner";
export interface Access extends RecordData {
  uid: string;
  deploymentId: string;
  role: Role;
  status: "active";
  shopIds: string[];
  revision: number;
}
const hash = (value: string): string => createHash("sha256").update(value).digest("hex");
const fail = (code: ConstructorParameters<typeof HttpsError>[0], message: string): never => {
  throw new HttpsError(code, message);
};
function text(value: unknown, label: string, max = 128): string {
  if (typeof value !== "string" || !value.trim() || value.length > max) {
    return fail("invalid-argument", `Invalid ${label}.`);
  }
  return value.trim();
}
function id(value: unknown): string {
  const result = text(value, "identifier");
  if (!/^[A-Za-z0-9_-]+$/.test(result)) return fail("invalid-argument", "Invalid identifier.");
  return result;
}
function shops(value: unknown): string[] {
  if (!Array.isArray(value) || value.length > 50) return fail("invalid-argument", "Invalid shops.");
  return [...new Set(value.map(id))].sort();
}
function fields(data: RecordData, allowed: string[]): void {
  if (Object.keys(data).some((key) => !allowed.includes(key))) fail("invalid-argument", "Unexpected fields.");
}

/** All authority is read in the same transaction as the protected mutation. */
export class IdentityService {
  constructor(readonly store: Store, readonly deploymentId: string, readonly now = () => Date.now()) {}

  async access(tx: Transaction, uid: string): Promise<Access> {
    const [raw, config] = await Promise.all([tx.get(`access/${uid}`), tx.get("deployment/current")]);
    if (!raw || raw.uid !== uid || raw.deploymentId !== this.deploymentId || raw.status !== "active" ||
        !["customer", "staff", "owner"].includes(raw.role) || !Array.isArray(raw.shopIds) ||
        !Number.isSafeInteger(raw.revision) || raw.shopIds.some((s: unknown) => typeof s !== "string")) {
      return fail("permission-denied", "Account authorization is unavailable.");
    }
    if (config && config.deploymentId !== this.deploymentId) fail("permission-denied", "Deployment mismatch.");
    if ((raw.role === "owner") !== (config?.ownerUid === uid)) fail("permission-denied", "Inconsistent Owner authorization.");
    if (raw.role === "staff") {
      const membership = await tx.get(`memberships/${uid}`);
      if (!raw.shopIds.length || membership?.status !== "active" || membership.uid !== uid || membership.deploymentId !== this.deploymentId ||
          JSON.stringify(membership.shopIds) !== JSON.stringify(raw.shopIds)) {
        fail("permission-denied", "Inconsistent Staff authorization.");
      }
    } else if (raw.shopIds.length) fail("permission-denied", "Inconsistent shop authorization.");
    return raw as Access;
  }

  private owner(access: Access): void {
    if (access.role !== "owner") fail("permission-denied", "Owner permission is required.");
  }

  private async validateShops(tx: Transaction, shopIds: string[]): Promise<void> {
    const records = await Promise.all(shopIds.map((shopId) => tx.get(`shops/${shopId}`)));
    if (records.some((shop) => !shop || shop.deploymentId !== this.deploymentId || shop.status === "archived")) {
      fail("failed-precondition", "Select existing shops in this deployment.");
    }
  }

  private event(tx: Transaction, actorUid: string, actorRole: string, event: string,
    requestId: string, metadata: RecordData, outcome = "success"): void {
    tx.create(`audit/${randomUUID()}`, {
      schemaVersion: 1, deploymentId: this.deploymentId, actorUid, actorRole,
      event, requestId, outcome, timestamp: this.now(), ...metadata,
    });
  }

  async session(caller: Caller): Promise<RecordData> {
    return this.store.run(async (tx) => {
      const [existing, profile, config] = await Promise.all([
        tx.get(`access/${caller.uid}`), tx.get(`profiles/${caller.uid}`), tx.get("deployment/current"),
      ]);
      if (!existing) {
        if (profile || config?.ownerUid === caller.uid || (config && config.deploymentId !== this.deploymentId)) {
          fail("permission-denied", "Account requires administrative review.");
        }
        if (!["google.com", "apple.com"].includes(caller.token.firebase?.sign_in_provider ?? "")) {
          fail("permission-denied", "Use Google or Apple to sign in.");
        }
        const access: Access = { uid: caller.uid, deploymentId: this.deploymentId, role: "customer", status: "active", shopIds: [], revision: 1 };
        const createdProfile = { uid: caller.uid, deploymentId: this.deploymentId,
          displayName: (caller.token.name ?? "").slice(0, 100), phone: "", phoneVerified: false, createdAt: this.now() };
        tx.create(`access/${caller.uid}`, access);
        tx.create(`profiles/${caller.uid}`, createdProfile);
        this.event(tx, caller.uid, "customer", "CUSTOMER_REGISTERED", randomUUID(), { affectedUid: caller.uid });
        return { ...access, profile: createdProfile };
      }
      const access = await this.access(tx, caller.uid);
      if (access.role === "customer" && (!profile || profile.uid !== caller.uid || profile.deploymentId !== this.deploymentId)) {
        fail("permission-denied", "Customer profile is unavailable.");
      }
      return { ...access, profile: access.role === "customer" ? profile ?? {} : null };
    });
  }

  async execute(caller: Caller, operation: string, data: RecordData): Promise<RecordData> {
    const requestId = id(data.requestId);
    const requestPath = `requests/${hash(`${caller.uid}:${requestId}`)}`;
    const fingerprint = hash(JSON.stringify({ operation, fields: Object.keys(data).sort().map((key) => [key, data[key]]) }));
    const result = await this.store.run(async (tx) => {
      let access: Access | undefined;
      try {
        access = await this.access(tx, caller.uid);
        // Reconciliation still requires the operation's current role authority.
        if (["addStaffByQr", "setStaffShops"].includes(operation)) this.owner(access);
        if (operation === "updateProfile" && access.role !== "customer") {
          fail("permission-denied", "Customer permission is required.");
        }
        const previous = await tx.get(requestPath);
        if (previous) {
          if (previous.fingerprint !== fingerprint) fail("already-exists", "Request identifier was used for another operation.");
          return previous.result;
        }
        const output = await this.apply(tx, caller, access, operation, data, requestId);
        const result = { value: output };
        tx.create(requestPath, { deploymentId: this.deploymentId, uid: caller.uid, fingerprint, result, timestamp: this.now() });
        return result;
      } catch (error) {
        if (!(error instanceof HttpsError)) throw error;
        // Validations precede writes in apply(). Rejections commit only a bounded failure event.
        this.event(tx, caller.uid, access?.role ?? "unresolved", "IDENTITY_ACTION_REJECTED", requestId,
          { operation: operation.slice(0, 80), reason: error.code }, "rejected");
        return { error: { code: error.code, message: error.message } };
      }
    });
    if (result.error) throw new HttpsError(result.error.code, result.error.message);
    return result.value;
  }

  private async apply(tx: Transaction, caller: Caller, access: Access, operation: string,
    data: RecordData, requestId: string): Promise<RecordData> {
    switch (operation) {
      case "updateProfile": {
        fields(data, ["requestId", "phone"]);
        if (access.role !== "customer") fail("permission-denied", "Customer permission is required.");
        const phone = typeof data.phone === "string" ? data.phone.trim() : fail("invalid-argument", "Invalid phone.");
        if (phone && !/^\+?[0-9 ()-]{5,25}$/.test(phone)) fail("invalid-argument", "Invalid phone.");
        const profile = await tx.get(`profiles/${caller.uid}`);
        if (!profile || profile.uid !== caller.uid || profile.deploymentId !== this.deploymentId) fail("permission-denied", "Profile unavailable.");
        tx.set(`profiles/${caller.uid}`, { ...profile, phone, phoneVerified: false, updatedAt: this.now() });
        this.event(tx, caller.uid, access.role, "CUSTOMER_PROFILE_UPDATED", requestId, { affectedUid: caller.uid, changedFields: ["phone"] });
        return { updated: true };
      }
      case "addStaffByQr": {
        fields(data, ["requestId", "customerUid", "shopId"]);
        this.owner(access);
        // QR is exactly a Firebase UID, never a role grant or invitation token.
        const uid = text(data.customerUid, "Customer UID");
        if (uid.includes("/") || uid !== data.customerUid) fail("invalid-argument", "Invalid Customer QR.");
        const shopId = id(data.shopId);
        if (uid === caller.uid) fail("failed-precondition", "Owner cannot become Staff.");
        const target = await this.access(tx, uid);
        const [profile, membership] = await Promise.all([
          tx.get(`profiles/${uid}`), tx.get(`memberships/${uid}`),
        ]);
        await this.validateShops(tx, [shopId]);
        if (!profile || profile.uid !== uid || profile.deploymentId !== this.deploymentId) fail("failed-precondition", "Customer must sign in first.");
        if (target.role === "staff" && target.shopIds.includes(shopId)) return { uid, role: "staff", shopIds: target.shopIds, alreadyAssigned: true };
        if (target.role !== "customer") fail("failed-precondition", "Use Staff management to change existing Staff assignments.");
        tx.set(`access/${uid}`, { ...target, role: "staff", shopIds: [shopId], revision: target.revision + 1 });
        tx.set(`memberships/${uid}`, { uid, deploymentId: this.deploymentId, status: "active", shopIds: [shopId],
          periodId: requestId, addedBy: caller.uid, addedAt: this.now(), previousPeriodId: membership?.periodId ?? null });
        this.event(tx, caller.uid, access.role, "STAFF_ADDED_BY_QR", requestId,
          { affectedUid: uid, shopId, previousRole: "customer", newRole: "staff" });
        this.event(tx, caller.uid, access.role, "STAFF_SHOP_ASSIGNED", requestId, { affectedUid: uid, shopId });
        this.event(tx, caller.uid, access.role, "USER_ROLE_CHANGED", requestId,
          { affectedUid: uid, previousRole: "customer", newRole: "staff" });
        return { uid, role: "staff", shopIds: [shopId] };
      }
      case "setStaffShops": {
        fields(data, ["requestId", "uid", "shopIds"]);
        this.owner(access);
        const uid = text(data.uid, "UID");
        if (uid.includes("/")) fail("invalid-argument", "Invalid UID.");
        const shopIds = shops(data.shopIds);
        const target = await this.access(tx, uid);
        const membership = await tx.get(`memberships/${uid}`);
        if (target.role !== "staff" || !membership) fail("failed-precondition", "Select active Staff.");
        await this.validateShops(tx, shopIds);
        const role: Role = shopIds.length ? "staff" : "customer";
        tx.set(`access/${uid}`, { ...target, shopIds, role, revision: target.revision + 1 });
        tx.set(`memberships/${uid}`, { ...membership, shopIds, status: shopIds.length ? "active" : "removed", updatedAt: this.now(), updatedBy: caller.uid });
        this.event(tx, caller.uid, access.role, shopIds.length ? "STAFF_ASSIGNMENTS_CHANGED" : "STAFF_REMOVED", requestId,
          { affectedUid: uid, previousShopIds: target.shopIds, shopIds, previousRole: target.role, newRole: role });
        if (role !== target.role) this.event(tx, caller.uid, access.role, "USER_ROLE_CHANGED", requestId,
          { affectedUid: uid, previousRole: target.role, newRole: role });
        return { uid, role, shopIds };
      }
      default: return fail("invalid-argument", "Unknown identity operation.");
    }
  }

  async provisionOwner(uid: string, operator: string, reason: string, requestId: string): Promise<RecordData> {
    text(uid, "UID"); text(operator, "operator"); text(reason, "reason", 500); id(requestId);
    if (uid.includes("/")) fail("invalid-argument", "Invalid UID.");
    return this.store.run(async (tx) => {
      const [config, raw] = await Promise.all([tx.get("deployment/current"), tx.get(`access/${uid}`)]);
      if (config?.ownerUid) {
        if (config.ownerUid === uid && config.deploymentId === this.deploymentId && raw?.role === "owner" && raw.status === "active") return { uid, role: "owner" };
        return fail("already-exists", "Owner is already provisioned. Transfer requires an approved recovery procedure.");
      }
      if (config && config.deploymentId !== this.deploymentId) fail("permission-denied", "Deployment mismatch.");
      if (!raw || raw.deploymentId !== this.deploymentId || raw.role !== "customer" || raw.status !== "active") fail("failed-precondition", "Owner must first sign in as an active Customer.");
      await this.access(tx, uid);
      tx.set("deployment/current", { deploymentId: this.deploymentId, ownerUid: uid, provisionedAt: this.now() });
      tx.set(`access/${uid}`, { ...raw, role: "owner", shopIds: [], revision: raw!.revision + 1 });
      this.event(tx, operator, "trusted-operator", "OWNER_ROLE_PROVISIONED", requestId,
        { affectedUid: uid, previousRole: "customer", newRole: "owner", reason });
      this.event(tx, operator, "trusted-operator", "USER_ROLE_CHANGED", requestId,
        { affectedUid: uid, previousRole: "customer", newRole: "owner" });
      return { uid, role: "owner" };
    });
  }
}
