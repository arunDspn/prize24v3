const { test } = require('node:test');
const assert = require('node:assert/strict');
const { readFileSync } = require('node:fs');
const { join } = require('node:path');

// Source-contract regression only; hosted rule evaluation remains an acceptance gate.
test('rules retain exactly one client grant: own authorization get; all catalog trees deny client access', () => {
  const rules = readFileSync(join(__dirname, '../../firestore.rules'), 'utf8').replace(/\/\/[^\n]*/g, '');
  const grants = [...rules.matchAll(/allow\s+([^:]+):\s*if\s+([^;]+);/g)];
  const conditional = grants.filter(([, , condition]) => condition.trim() !== 'false');
  assert.equal(conditional.length, 1);
  assert.equal(conditional[0][1].trim(), 'get');
  assert.equal(conditional[0][2].trim(), 'request.auth != null && request.auth.uid == uid');
  assert.match(rules, /match \/access\/\{uid\}/);
  for (const collection of ['shops', 'libraries']) {
    assert(rules.includes(`match /${collection}/{document=**} {\n      allow read, write: if false;`));
  }
  assert.match(rules, /match \/catalogRequests\/\{requestId\}\s*\{\s*allow read, write: if false;/);
  assert.match(rules, /match \/\{document=\*\*\}\s*\{\s*allow read, write: if false;/);
});
