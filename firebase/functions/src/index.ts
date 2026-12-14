import { initializeApp } from "firebase-admin/app";
import { defineString } from "firebase-functions/params";
import { HttpsError, onCall } from "firebase-functions/v2/https";
import { IdentityService, Caller } from "./identity";
import { FirestoreStore, RecordData } from "./store";
import { CatalogService } from "./catalog";
import { readinessFor } from "./readiness";

initializeApp();
const region = defineString("P24_FUNCTIONS_REGION");
const deploymentId = defineString("P24_DEPLOYMENT_ID");
const options = { region, maxInstances: 2 };
const service = (): IdentityService => new IdentityService(new FirestoreStore(), deploymentId.value());
function caller(auth: Caller | undefined): Caller {
  if (!auth?.uid) throw new HttpsError("unauthenticated", "Sign in first.");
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
      const records: RecordData[] = await Promise.all(current.shopIds.map(async (id: string) => ({ ...(await tx.get(`shops/${id}`)), id })));
      return { items: records.filter((s) => s.deploymentId === identity.deploymentId).map((s) => ({ id: s.id, name: s.name ?? s.id, status: s.status })), nextCursor: null };
    });
  }
  const records = await identity.store.list(section === "shops" ? "shops" : "memberships", 50, cursor);
  await identity.store.run(async (tx) => {
    if ((await identity.access(tx, user.uid)).role !== "owner") throw new HttpsError("permission-denied", "Owner access changed.");
  });
  return { items: records.filter((r) => r.deploymentId === identity.deploymentId),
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
