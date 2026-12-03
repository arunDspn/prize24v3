import { defineString } from "firebase-functions/params";
import { onCall } from "firebase-functions/v2/https";
import { readinessFor } from "./readiness";

// No default region: deployment must explicitly select the project's location.
const region = defineString("P24_FUNCTIONS_REGION");

export const readiness = onCall(
  { region, maxInstances: 2 },
  (request) => readinessFor(request.auth),
);
