import { initializeApp } from "firebase-admin/app";
import { defineBoolean, defineString } from "firebase-functions/params";
import { HttpsError, onCall } from "firebase-functions/v2/https";
import { IdentityService, Caller } from "./identity";
import { FirestoreStore, RecordData } from "./store";
import { CheckInService } from "./checkins";
import { CatalogService } from "./catalog";
import { RewardService } from "./rewards";
import { FollowerService } from "./followers";
import { AuditService } from "./audit";
import { FirebaseMessagingProvider, TopicSyncService } from "./topic-sync";
import { onSchedule } from "firebase-functions/v2/scheduler";
import { readinessFor } from "./readiness";

initializeApp();
const region = defineString("P24_FUNCTIONS_REGION");
const deploymentId = defineString("P24_DEPLOYMENT_ID");
const maintenance = defineBoolean("P24_MAINTENANCE", { default: false });
const options = { region, maxInstances: 2 };
const service = (): IdentityService => new IdentityService(new FirestoreStore(), deploymentId.value());
function caller(auth: Caller | undefined): Caller {
  if (!auth?.uid) throw new HttpsError("unauthenticated", "Sign in first.");
  if (maintenance.value()) throw new HttpsError("unavailable", "Development maintenance in progress.");
  return auth;
}
function object(data: unknown): RecordData {
  if (!data || typeof data !== "object" || Array.isArray(data)) throw new HttpsError("invalid-argument", "Invalid request.");
  return data;
}
export const readiness = onCall(options, (request) => readinessFor(request.auth));
export const identitySession = onCall(options, (request) => service().session(caller(request.auth)));
export const identityAction = onCall(options, (request) => {
  const user = caller(request.auth);
  const data = object(request.data);
  if (typeof data.operation !== "string") throw new HttpsError("invalid-argument", "Invalid operation.");
  return service().execute(user, data.operation, object(data.data));
});
export const identityDirectory = onCall(options, async (request) => {
  const user = caller(request.auth);
  const identity = service();
  const data = object(request.data ?? {});
  const cursor = data.cursor;
  const section = data.section ?? "shops";
  if (!["shops", "members"].includes(section) ||
      (cursor !== undefined && (typeof cursor !== "string" || !/^[A-Za-z0-9_-]{1,128}$/.test(cursor)))) {
    throw new HttpsError("invalid-argument", "Invalid page request.");
  }
  const access = await identity.store.run((tx) => identity.access(tx, user.uid));
  if (access.role === "customer") throw new HttpsError("permission-denied", "Staff permission required.");
  if (access.role === "staff") {
    if (section !== "shops") throw new HttpsError("permission-denied", "Owner permission required.");
    return identity.store.run(async (tx) => {
      const current = await identity.access(tx, user.uid);
      if (current.role !== "staff") throw new HttpsError("permission-denied", "Staff access changed.");
      const records = await Promise.all(current.shopIds.map(async (id: string) => {
        const shop = await tx.get(`shops/${id}`);
        return shop ? { id, name: shop.name ?? id, status: shop.status } : null;
      }));
      return { items: records.filter(s => s !== null), nextCursor: null };
    });
  }
  const records = section === "shops" ? await identity.store.list("shops", 50, cursor) :
    await identity.store.list("users", 50, cursor, { role: "staff", status: "active" });
  await identity.store.run(async (tx) => {
    if ((await identity.access(tx, user.uid)).role !== "owner") throw new HttpsError("permission-denied", "Owner access changed.");
  });
  return { items: section === "shops" ? records : records.map(r => ({ uid: r.id, status: r.status, shopIds: r.shopIds })),
    nextCursor: records.length === 50 ? records.at(-1)!.id : null };
});

const catalog = (): CatalogService => new CatalogService(new FirestoreStore(), deploymentId.value());
export const catalogAction = onCall(options, (request) => {
  const user = caller(request.auth);
  const data = object(request.data);
  if (typeof data.operation !== "string") throw new HttpsError("invalid-argument", "Invalid operation.");
  return catalog().execute(user, data.operation, object(data.data));
});
export const catalogDirectory = onCall(options, (request) => catalog().page(caller(request.auth), object(request.data)));

const checkIns = (): CheckInService => new CheckInService(new FirestoreStore(), deploymentId.value());
export const checkInAction = onCall(options, (request) => {
  const user = caller(request.auth);
  const data = object(request.data);
  if (typeof data.operation !== "string") throw new HttpsError("invalid-argument", "Invalid operation.");
  return checkIns().execute(user, data.operation, object(data.data));
});
export const loyaltyDirectory = onCall(options, (request) => checkIns().page(caller(request.auth), object(request.data)));

const rewards = (): RewardService => new RewardService(new FirestoreStore(), deploymentId.value());
export const giftAction = onCall(options, (request) => {
  const user = caller(request.auth);
  const data = object(request.data);
  if (typeof data.operation !== "string") throw new HttpsError("invalid-argument", "Invalid operation.");
  return rewards().execute(user, data.operation, object(data.data));
});
export const giftDirectory = onCall(options, (request) => rewards().page(caller(request.auth), object(request.data)));

const followers = () => new FollowerService(new FirestoreStore(), deploymentId.value(), new FirebaseMessagingProvider());
export const followerAction = onCall(options, (request) => {
  const user = caller(request.auth);
  const data = object(request.data);
  if (typeof data.operation !== "string") throw new HttpsError("invalid-argument", "Invalid operation.");
  return followers().execute(user, data.operation, object(data.data));
});
export const followerDirectory = onCall(options, (request) => followers().page(caller(request.auth), object(request.data)));
const audits = () => new AuditService(new FirestoreStore(), deploymentId.value());
export const auditDirectory = onCall(options, (request) => audits().page(caller(request.auth), object(request.data)));
export const auditExport = onCall(options, (request) => audits().export(caller(request.auth), object(request.data)));
export const reconcileTopics = onSchedule({ region, schedule: "every 1 minutes", maxInstances: 1, concurrency: 1, timeoutSeconds: 540 }, async () => {
  if (maintenance.value()) return;
  await followers().expireInterruptedBroadcasts();
  await new TopicSyncService(new FirestoreStore(), new FirebaseMessagingProvider()).sweep();
});
