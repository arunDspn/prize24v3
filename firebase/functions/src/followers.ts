import { randomUUID } from "node:crypto";
import { HttpsError } from "firebase-functions/v2/https";
import { authorizedShop, fail, fields, id, key, localDate } from "./checkins";
import { Caller, IdentityService } from "./identity";
import { Filters, RecordData, Store, Transaction } from "./store";

export const shopTopic = (shopId: string) => `shop_${id(shopId)}`;
const pageSize = 50;
const dailyLimit = 10;
const graphemes = new Intl.Segmenter(undefined, { granularity: "grapheme" });
const installationId = (value: unknown): string => {
  if (typeof value !== "string" || !/^[a-f0-9]{32}$/.test(value)) fail("invalid-argument", "Invalid installation identifier.");
  return value;
};
function registration(value: unknown): string {
  if (typeof value !== "string" || value.length < 10 || value.length > 4096 || /\s/.test(value)) fail("invalid-argument", "Invalid registration.");
  return value;
}
function message(value: unknown, max: number): string {
  if (typeof value !== "string" || value.length > 12000 || !value.trim()) fail("invalid-argument", "Invalid broadcast text.");
  const text = value.trim();
  if (Array.from(graphemes.segment(text)).length > max) fail("invalid-argument", "Invalid broadcast text.");
  return text;
}

function preview(text: string, byteLimit: number): string {
  if (Buffer.byteLength(text) <= byteLimit) return text;
  let result = "";
  let bytes = Buffer.byteLength("…");
  for (const { segment } of graphemes.segment(text)) {
    const size = Buffer.byteLength(segment);
    if (bytes + size > byteLimit) break;
    result += segment;
    bytes += size;
  }
  return `${result}…`;
}

export interface MessagingProvider {
  send(topic: string, title: string, body: string, data: Record<string, string>): Promise<string>;
  changeTopic(token: string, topic: string, subscribe: boolean): Promise<"success" | "invalid">;
}

export class FollowerService {
  private readonly identity: IdentityService;
  constructor(readonly store: Store, readonly deploymentId: string, readonly messaging: MessagingProvider, readonly now = () => Date.now()) {
    this.identity = new IdentityService(store, deploymentId, now);
  }

  private event(tx: Transaction, actorUid: string, actorRole: string, event: string, requestId: string, context: RecordData, outcome = "success") {
    tx.create(`audit/${randomUUID()}`, { schemaVersion: 1, deploymentId: this.deploymentId, actorUid, actorRole,
      event, requestId, timestamp: this.now(), outcome, ...context });
  }

  async execute(caller: Caller, operation: string, data: RecordData): Promise<RecordData> {
    if (operation === "registerInstallation" || operation === "deactivateInstallation") return this.installation(caller, operation, data);
    if (operation === "sendBroadcast") return this.broadcast(caller, data);
    if (!["unfollow", "setMarketingPreference"].includes(operation)) fail("invalid-argument", "Unknown follower operation.");
    const requestId = id(data.requestId);
    const requestPath = `requests/follower-${key(caller.uid, requestId)}`;
    const fingerprint = key(JSON.stringify({ operation, fields: Object.keys(data).sort().map(field => [field, data[field]]) }));
    const timestamp = this.now();
    return this.store.run(async tx => {
      const access = await this.identity.access(tx, caller.uid);
      if (access.role !== "customer") fail("permission-denied", "Customer permission required.");
      fields(data, ["requestId", operation === "unfollow" ? "shopId" : "enabled"]);
      const previous = await tx.get(requestPath);
      if (previous) {
        if (previous.fingerprint !== fingerprint) fail("already-exists", "Request identifier already used.");
        return previous.result;
      }
      let result: RecordData;
      if (operation === "unfollow") {
        const shopId = id(data.shopId);
        const path = `follows/${key(shopId, caller.uid)}`;
        const follow = await tx.get(path);
        if (!follow || follow.customerUid !== caller.uid || follow.shopId !== shopId) fail("not-found", "Follower relationship unavailable.");
        if (follow.status === "active") {
          tx.set(path, { ...follow, status: "unfollowed", unfollowedAt: timestamp, updatedAt: timestamp });
          this.event(tx, caller.uid, access.role, "FOLLOW_REMOVED", requestId, { shopId, customerUid: caller.uid });
        }
        result = { status: "unfollowed" };
      } else {
        if (typeof data.enabled !== "boolean") fail("invalid-argument", "Invalid preference.");
        if ((access.marketingEnabled === true) !== data.enabled) {
          tx.set(`users/${caller.uid}`, { ...access, marketingEnabled: data.enabled });
          this.event(tx, caller.uid, access.role, "MARKETING_PREFERENCE_CHANGED", requestId, { affectedUid: caller.uid, enabled: data.enabled });
        }
        result = { enabled: data.enabled };
      }
      tx.create(requestPath, { uid: caller.uid, scope: "follower", fingerprint, result, timestamp });
      return result;
    });
  }

  // The installation ID is a random local secret. A token can be bound to only
  // one installation; rotation leaves the preceding token's sync record for cleanup.
  private async installation(caller: Caller, operation: string, data: RecordData) {
    const registering = operation === "registerInstallation";
    fields(data, ["installationId", ...(registering ? ["registrationId", "platform"] : ["accountSwitchOnly"])]);
    if (data.accountSwitchOnly !== undefined && typeof data.accountSwitchOnly !== "boolean") fail("invalid-argument", "Invalid installation operation.");
    const installId = installationId(data.installationId);
    const path = `installations/${installId}`;
    const token = registering ? registration(data.registrationId) : null;
    if (registering && !["ios", "android"].includes(data.platform)) fail("invalid-argument", "Invalid platform.");
    return this.store.run(async tx => {
      const access = await this.identity.access(tx, caller.uid);
      const previous = await tx.get(path);
      if (!registering) {
        // A new authenticated account on this device may detach its former binding.
        if (previous?.active === true && (data.accountSwitchOnly !== true || previous.uid !== caller.uid)) {
          tx.set(path, { ...previous, active: false, registrationId: null, updatedAt: this.now() });
        }
        return { active: false };
      }
      if (access.role !== "customer" || access.marketingEnabled !== true) fail("permission-denied", "Marketing delivery is disabled.");
      const syncPath = `topicSync/${key(token!)}`;
      const sync = await tx.get(syncPath);
      const previousBinding = sync?.installationId && sync.installationId !== installId
        ? await tx.get(`installations/${sync.installationId}`) : undefined;
      if (previousBinding?.registrationId === token && previousBinding.active === true) {
        tx.set(`installations/${sync!.installationId}`, { ...previousBinding, active: false, registrationId: null, updatedAt: this.now() });
      }
      tx.set(path, { uid: caller.uid, registrationId: token, platform: data.platform,
        active: true, createdAt: previous?.createdAt ?? this.now(), updatedAt: this.now(), lastSeenAt: this.now() });
      tx.set(syncPath, { ...sync, installationId: installId, registrationId: token, activeToken: true, topics: sync?.topics ?? [], pending: sync?.pending ?? null, updatedAt: this.now() });
      return { active: true };
    });
  }

  private async broadcast(caller: Caller, data: RecordData): Promise<RecordData> {
    fields(data, ["requestId", "shopId", "title", "body"]);
    const requestId = id(data.requestId);
    const shopId = id(data.shopId);
    const title = message(data.title, 100);
    const body = message(data.body, 1000);
    const fingerprint = key(shopId, title, body);
    const broadcastId = key(caller.uid, requestId);
    const path = `broadcasts/${broadcastId}`;
    const requestPath = `requests/broadcast-${broadcastId}`;
    const timestamp = this.now();
    const date = localDate(timestamp);
    const prepared = await this.store.run(async tx => {
      const access = await this.identity.access(tx, caller.uid);
      if (access.role !== "owner") fail("permission-denied", "Owner permission required.");
      const shop = await authorizedShop(tx, access, shopId);
      const previous = await tx.get(requestPath);
      if (previous) {
        if (previous.fingerprint !== fingerprint) fail("already-exists", "Request identifier already used.");
        if (previous.rejection === "daily_broadcast_limit") return { send: false, record: null };
        const existing = await tx.get(path);
        if (!existing) fail("failed-precondition", "Broadcast request unavailable.");
        return { send: false, record: existing };
      }
      const quotaPath = `broadcastDaily/${key(shopId, date)}`;
      const quota = await tx.get(quotaPath);
      if ((quota?.count ?? 0) >= dailyLimit) {
        tx.create(requestPath, { uid: caller.uid, scope: "broadcast", fingerprint, rejection: "daily_broadcast_limit", timestamp });
        this.event(tx, caller.uid, access.role, "BROADCAST_REJECTED", requestId, { shopId, reason: "daily_broadcast_limit" }, "rejected");
        return { send: false, record: null };
      }
      const record = { broadcastId, shopId, shopName: shop.name, senderUid: caller.uid, requestId, title, body,
        topic: shopTopic(shopId), status: "processing", createdAt: timestamp, updatedAt: timestamp, shopLocalDate: date, providerMessageId: null };
      tx.create(path, record);
      tx.set(quotaPath, { shopId, shopLocalDate: date, count: (quota?.count ?? 0) + 1 });
      tx.create(requestPath, { uid: caller.uid, scope: "broadcast", broadcastId, fingerprint, timestamp });
      this.event(tx, caller.uid, access.role, "BROADCAST_SUBMITTED", requestId, { shopId, broadcastId, topic: record.topic });
      return { send: true, record };
    });
    if (!prepared.record) fail("failed-precondition", "Daily broadcast limit reached.", "daily_broadcast_limit");
    if (!prepared.send) return this.broadcastResult(prepared.record);
    let status = "unknown";
    let providerMessageId: string | null = null;
    let reason: string | null = null;
    try {
      await this.store.run(async tx => {
        const access = await this.identity.access(tx, caller.uid);
        if (access.role !== "owner") fail("permission-denied", "Owner permission required.");
        await authorizedShop(tx, access, shopId);
      });
    } catch (error) {
      // No provider call has started, so a definite authorization rejection is safe.
      status = error instanceof HttpsError ? "failed" : "unknown";
      reason = error instanceof HttpsError ? error.code : "authorization_unavailable";
    }
    if (reason === null) {
      try {
        providerMessageId = await this.messaging.send(shopTopic(shopId), preview(title, 500), preview(body, 1000), { notificationType: "shop_announcement", shopId, broadcastId, createdAt: String(timestamp) });
        status = "accepted_by_fcm";
      } catch (error) {
        const code = (error as { code?: unknown })?.code;
        // Never retry an ambiguous provider outcome. Only known rejections are definite failures.
        status = ["messaging/invalid-argument", "messaging/invalid-payload", "messaging/payload-size-limit-exceeded", "messaging/authentication-error",
          "messaging/mismatched-credential", "messaging/message-rate-exceeded", "messaging/topics-message-rate-exceeded"].includes(String(code)) ? "failed" : "unknown";
        reason = status === "failed" ? String(code) : "provider_outcome_unknown";
      }
    }
    return this.finishBroadcast(broadcastId, status, providerMessageId, reason);
  }

  private broadcastResult(record: RecordData) {
    return { broadcastId: record.broadcastId, status: record.status, reason: record.reason ?? null, providerMessageId: record.providerMessageId ?? null };
  }

  private async finishBroadcast(broadcastId: string, status: string, providerMessageId: string | null, reason: string | null) {
    return this.store.run(async tx => {
      const path = `broadcasts/${broadcastId}`;
      const record = await tx.get(path);
      if (!record) fail("not-found", "Broadcast unavailable.");
      if (record.status !== "processing") return this.broadcastResult(record);
      const updated = { ...record, status, providerMessageId, reason, updatedAt: this.now() };
      tx.set(path, updated);
      this.event(tx, record.senderUid, "owner", "BROADCAST_OUTCOME", record.requestId,
        { shopId: record.shopId, broadcastId, topic: record.topic, deliveryStatus: status, providerMessageId, reason }, status === "accepted_by_fcm" ? "success" : status);
      return this.broadcastResult(updated);
    });
  }

  async expireInterruptedBroadcasts() {
    const records = await this.store.list("broadcasts", 50, undefined, { status: "processing" });
    for (const record of records) {
      if (record.createdAt <= this.now() - 5 * 60_000) await this.finishBroadcast(record.id, "unknown", null, "interrupted_provider_outcome");
    }
  }

  async page(caller: Caller, data: RecordData): Promise<RecordData> {
    const section = data.section;
    if (section === "announcementEligibility") {
      fields(data, ["section", "shopId", "broadcastId"]);
      const shopId = id(data.shopId);
      const broadcastId = id(data.broadcastId);
      return this.store.run(async tx => {
        const access = await this.identity.access(tx, caller.uid);
        if (access.role !== "customer" || access.marketingEnabled !== true) return { allowed: false };
        const [follow, shop, broadcast] = await Promise.all([
          tx.get(`follows/${key(shopId, caller.uid)}`), tx.get(`shops/${shopId}`), tx.get(`broadcasts/${broadcastId}`),
        ]);
        if (follow?.status !== "active" || shop?.status !== "active" || broadcast?.shopId !== shopId) return { allowed: false };
        return { allowed: true, title: broadcast.title, body: broadcast.body, shopName: shop.name };
      });
    }
    if (!["following", "followers", "broadcasts"].includes(section)) fail("invalid-argument", "Unknown follower section.");
    const own = section === "following";
    fields(data, ["section", "cursor", ...(own ? [] : ["shopId"])]);
    const shopId = own ? undefined : id(data.shopId);
    const cursor = data.cursor === undefined ? undefined : id(data.cursor);
    const authorize = async (tx: Transaction) => {
      const access = await this.identity.access(tx, caller.uid);
      if (access.role !== (own ? "customer" : "owner")) fail("permission-denied", "Follower permission required.");
      if (shopId) await authorizedShop(tx, access, shopId);
    };
    await this.store.run(authorize);
    const collection = section === "broadcasts" ? "broadcasts" : "follows";
    const filters: Filters = own ? { customerUid: caller.uid, status: "active" } : { shopId: shopId! };
    if (section === "followers") filters.status = "active";
    const records = await this.store.list(collection, pageSize, cursor, filters);
    const count = section === "followers" ? await this.store.count(collection, filters) : null;
    const items = await this.store.run(async tx => {
      await authorize(tx);
      return (await Promise.all(records.map(async record => {
        const current = await tx.get(`${collection}/${record.id}`);
        if (!current || Object.entries(filters).some(([field, value]) => current[field] !== value)) return null;
        if (section === "broadcasts") return { id: record.id, title: current.title, body: current.body, status: current.status, createdAt: current.createdAt };
        if (own) {
          const shop = await tx.get(`shops/${current.shopId}`);
          return { id: record.id, shopId: current.shopId, shopName: shop?.name ?? current.shopId, firstFollowedAt: current.firstFollowedAt };
        }
        const user = await tx.get(`users/${current.customerUid}`);
        return { id: record.id, customerUid: current.customerUid, displayName: user?.displayName ?? "", firstFollowedAt: current.firstFollowedAt };
      }))).filter(item => item !== null);
    });
    return { items, nextCursor: records.length === pageSize ? records.at(-1)!.id : null, count };
  }
}
