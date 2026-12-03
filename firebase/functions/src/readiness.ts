import { HttpsError } from "firebase-functions/v2/https";

/** Identity-only smoke check, never a source of business authorization. */
export function readinessFor(auth: { uid: string } | undefined): {
  status: "ok";
  apiVersion: 1;
} {
  if (!auth?.uid) {
    throw new HttpsError("unauthenticated", "Sign in to check the connection.");
  }
  return { status: "ok", apiVersion: 1 };
}
