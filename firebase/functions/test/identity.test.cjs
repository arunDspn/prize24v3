const { test } = require('node:test');
const assert = require('node:assert/strict');
const { IdentityService } = require('../lib/identity');

// Serialized, rollback-capable transaction test double; no Firebase emulator.
class MemoryStore {
  data = new Map();
  queue = Promise.resolve();
  failAudit = false;
  run(work) {
    const result = this.queue.then(async () => {
      const draft = structuredClone(this.data);
      let writing = false;
      const result = await work({
        get: async path => {
          assert.equal(writing, false, 'Firestore reads must precede writes');
          return structuredClone(draft.get(path));
        },
        set: (path, value) => { writing = true; draft.set(path, structuredClone(value)); },
        create: (path, value) => {
          writing = true;
          if (this.failAudit && path.startsWith('audit/')) throw new Error('audit unavailable');
          assert.equal(draft.has(path), false, `duplicate creation ${path}`);
          draft.set(path, structuredClone(value));
        },
      });
      this.data = draft;
      return result;
    });
    this.queue = result.catch(() => {});
    return result;
  }
}
const caller = uid => ({ uid, token: { firebase: { sign_in_provider: 'google.com' }, name: uid } });
async function setup() {
  const store = new MemoryStore();
  const service = new IdentityService(store, 'p24-development', () => 1800000000000);
  await service.session(caller('owner'));
  await service.session(caller('customer'));
  await service.provisionOwner('owner', 'operator', 'Verified development Owner', 'provision-1');
  for (const shop of ['shop-a', 'shop-b']) store.data.set(`shops/${shop}`, { deploymentId: 'p24-development', status: 'active', name: shop });
  return { store, service };
}
const add = (service, requestId = 'scan-1', customerUid = 'customer', shopId = 'shop-a', actor = 'owner') =>
  service.execute(caller(actor), 'addStaffByQr', { requestId, customerUid, shopId });
const audits = store => [...store.data].filter(([key]) => key.startsWith('audit/')).map(([, value]) => value);

test('Google/Apple registration is Customer, never public Owner; returning profile is preserved', async () => {
  const store = new MemoryStore();
  const service = new IdentityService(store, 'p24-development');
  const first = await service.session(caller('new'));
  assert.equal(first.role, 'customer');
  const profile = structuredClone(store.data.get('profiles/new'));
  assert.deepEqual((await service.session(caller('new'))).profile, profile);
  assert.equal(audits(store).length, 1);
  await assert.rejects(service.session({ uid: 'password-user', token: { firebase: { sign_in_provider: 'password' } } }), { code: 'permission-denied' });
  const apple = await service.session({ uid: 'apple', token: { firebase: { sign_in_provider: 'apple.com' } } });
  assert.equal(apple.role, 'customer');
});

test('Owner QR scan atomically adds Staff to selected shop, preserves all Customer data, and hides profile', async () => {
  const { service, store } = await setup();
  const profile = structuredClone(store.data.get('profiles/customer'));
  store.data.set('visits/customer', { count: 7 });
  await add(service);
  const session = await service.session(caller('customer'));
  assert.equal(session.role, 'staff');
  assert.equal(session.profile, null);
  assert.deepEqual(session.shopIds, ['shop-a']);
  assert.deepEqual(store.data.get('profiles/customer'), profile);
  assert.deepEqual(store.data.get('visits/customer'), { count: 7 });
  const events = audits(store).filter(e => e.requestId === 'scan-1');
  assert.deepEqual(events.map(e => e.event).sort(), ['STAFF_ADDED_BY_QR', 'STAFF_SHOP_ASSIGNED', 'USER_ROLE_CHANGED']);
  assert(events.every(e => e.actorUid === 'owner' && e.actorRole === 'owner' && e.timestamp === 1800000000000));
});

test('same request retry and repeated camera frames do not duplicate Staff or success audit', async () => {
  const { service, store } = await setup();
  const results = await Promise.all([add(service), add(service)]);
  assert.deepEqual(results[0], results[1]);
  await add(service, 'frame-2');
  assert.equal(audits(store).filter(e => e.event === 'STAFF_ADDED_BY_QR').length, 1);
  assert.equal(store.data.get('access/customer').revision, 2);
  await assert.rejects(add(service, 'scan-1', 'customer', 'shop-b'), { code: 'already-exists' });
});

test('rejects unregistered UID, foreign shop/deployment, inactive target, Owner and forged fields', async () => {
  const { service, store } = await setup();
  await assert.rejects(add(service, 'unknown', 'unknown'), { code: 'permission-denied' });
  await assert.rejects(add(service, 'owner-scan', 'owner'), { code: 'failed-precondition' });
  store.data.set('shops/foreign', { deploymentId: 'other' });
  await assert.rejects(add(service, 'foreign-shop', 'customer', 'foreign'), { code: 'failed-precondition' });
  store.data.get('access/customer').status = 'suspended';
  await assert.rejects(add(service, 'suspended'), { code: 'permission-denied' });
  store.data.get('access/customer').status = 'active';
  store.data.get('access/customer').deploymentId = 'other';
  await assert.rejects(add(service, 'foreign-user'), { code: 'permission-denied' });
  await assert.rejects(service.execute(caller('owner'), 'addStaffByQr', { requestId: 'forged', customerUid: 'customer', shopId: 'shop-a', role: 'owner' }), { code: 'invalid-argument' });
  assert.equal(store.data.get('access/customer').role, 'customer');
});

test('Customers and Staff cannot promote users; stale Owner authority is rejected', async () => {
  const { service, store } = await setup();
  await assert.rejects(add(service, 'self', 'customer', 'shop-a', 'customer'), { code: 'permission-denied' });
  await add(service);
  await service.session(caller('second'));
  await assert.rejects(add(service, 'staff-promote', 'second', 'shop-a', 'customer'), { code: 'permission-denied' });
  store.data.get('deployment/current').ownerUid = 'replacement';
  await assert.rejects(add(service, 'stale-owner', 'second'), { code: 'permission-denied' });
});

test('partial unassignment keeps Staff; final removal restores same Customer and history; retry cannot re-promote', async () => {
  const { service, store } = await setup();
  const profile = structuredClone(store.data.get('profiles/customer'));
  await add(service);
  const change = (requestId, shopIds) => service.execute(caller('owner'), 'setStaffShops', { requestId, uid: 'customer', shopIds });
  await change('assign', ['shop-a', 'shop-b']);
  await change('partial-remove', ['shop-b']);
  assert.deepEqual((await service.session(caller('customer'))).shopIds, ['shop-b']);
  await change('remove', []);
  assert.deepEqual((await service.session(caller('customer'))).profile, profile);
  assert.equal((await service.session(caller('customer'))).role, 'customer');
  await add(service); // reconciliation of original scan has no new effect
  assert.equal(store.data.get('access/customer').role, 'customer');
  await add(service, 'rehire');
  assert.equal(store.data.get('memberships/customer').previousPeriodId, 'scan-1');
});

test('audit storage failure rolls back Staff mutation and idempotency record', async () => {
  const { service, store } = await setup();
  store.failAudit = true;
  await assert.rejects(add(service), /audit unavailable/);
  assert.equal(store.data.get('access/customer').role, 'customer');
  assert.equal(store.data.has('memberships/customer'), false);
  assert.equal([...store.data.keys()].some(k => k.startsWith('requests/')), false);
});

test('concurrent trusted provisioning produces exactly one Owner and refuses public/second replacement', async () => {
  const store = new MemoryStore();
  const service = new IdentityService(store, 'p24-development');
  await service.session(caller('a')); await service.session(caller('b'));
  const results = await Promise.allSettled(['a', 'b'].map(uid => service.provisionOwner(uid, 'operator', 'Verified', `provision-${uid}`)));
  assert.equal(results.filter(r => r.status === 'fulfilled').length, 1);
  assert.equal([...store.data.values()].filter(v => v.role === 'owner').length, 1);
});

test('Customer profile mutation cannot change role, subject, or history; Staff is denied', async () => {
  const { service, store } = await setup();
  await service.execute(caller('customer'), 'updateProfile', { requestId: 'phone', phone: '+91 9876543210' });
  assert.equal(store.data.get('profiles/customer').phoneVerified, false);
  await assert.rejects(service.execute(caller('customer'), 'updateProfile', { requestId: 'escalate', phone: '', role: 'owner' }), { code: 'invalid-argument' });
  await add(service);
  await assert.rejects(service.execute(caller('customer'), 'updateProfile', { requestId: 'staff-phone', phone: '' }), { code: 'permission-denied' });
});

test('inconsistent Customer profile fails closed on session and QR promotion', async () => {
  const { service, store } = await setup();
  store.data.get('profiles/customer').uid = 'other';
  await assert.rejects(service.session(caller('customer')), { code: 'permission-denied' });
  await assert.rejects(add(service), { code: 'failed-precondition' });
  assert.equal(store.data.get('access/customer').role, 'customer');
});

test('request reconciliation is stable across JSON object field order', async () => {
  const { service, store } = await setup();
  await add(service);
  await service.execute(caller('owner'), 'addStaffByQr', { shopId: 'shop-a', customerUid: 'customer', requestId: 'scan-1' });
  assert.equal(audits(store).filter(e => e.event === 'STAFF_ADDED_BY_QR').length, 1);
});

test('replaying a completed Owner request still checks the caller current role', async () => {
  const { service, store } = await setup();
  await add(service);
  store.data.get('deployment/current').ownerUid = 'replacement';
  store.data.get('access/owner').role = 'customer';
  await assert.rejects(add(service), { code: 'permission-denied' });
  assert.equal(audits(store).filter(e => e.event === 'STAFF_ADDED_BY_QR').length, 1);
});
