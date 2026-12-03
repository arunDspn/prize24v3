const { test } = require("node:test");
const assert = require("node:assert/strict");
const { readinessFor } = require("../lib/readiness");

test("rejects unauthenticated callers", () => {
  assert.throws(() => readinessFor(undefined), { code: "unauthenticated" });
});

test("returns a versioned response without identity or project data", () => {
  assert.deepEqual(readinessFor({ uid: "synthetic-customer" }), {
    status: "ok", apiVersion: 1,
  });
});
