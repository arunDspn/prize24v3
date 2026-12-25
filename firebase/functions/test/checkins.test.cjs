const test = require('node:test');
const assert = require('node:assert/strict');
const { CheckInService } = require('../lib/checkins');
const { MemoryStore } = require('./memory-store.cjs');

const owner = { uid: 'owner', token: {} };
const staff = { uid: 'staff', token: {} };
const customer = { uid: 'customer', token: {} };
const other = { uid: 'other', token: {} };
const user = (role, shopIds = []) => ({ role, shopIds, status: 'active', displayName: role, phone: '', phoneVerified: false });
const shop = (name, milestones = []) => ({ name, status: 'active', milestones, giftLibraryId: 'library' });
const milestone = (id, visits, revision = 1) => ({ id, visits, revision, adjustmentPolicy: 'nextEligibleVisit' });

function setup() {
  const store = new MemoryStore();
  store.data.set('users/owner', user('owner'));
  store.data.set('users/staff', user('staff', ['a']));
  store.data.set('users/customer', user('customer'));
  store.data.set('users/other', user('customer'));
  store.data.set('shops/a', shop('Shop A', [milestone('first', 1), milestone('later', 3)]));
  store.data.set('shops/b', shop('Shop B'));
  store.data.set('libraries/library', { active: true });
  let time = Date.parse('2026-12-21T18:29:59Z');
  const svc = new CheckInService(store, 'dev', () => time);
  const credit = (requestId, data = {}, actor = owner) => svc.execute(actor, 'credit', {
    requestId, shopId: 'a', customerUid: 'customer', billNumber: '001', billAmountMinor: 12345, ...data,
  });
  const records = collection => [...store.data].filter(([p]) => p.startsWith(collection + '/')).map(([id, data]) => ({ id: id.split('/')[1], ...data }));
  return { store, svc, credit, records, nextDay: () => { time += 86400000; }, midnight: () => { time += 1000; } };
}

test('credits once, stores exact monetary value, snapshots entitlement, follows and audits atomically', async () => {
  const { credit, records } = setup();
  const first = await credit('r1', { billNumber: ' 001 ' }, staff);
  assert.equal(first.eligibleVisitCount, 1);
  assert.equal(first.shopLocalDate, '2026-12-21');
  assert.equal(first.earned.length, 1);
  const visit = records('checkIns')[0];
  assert.equal(visit.billNumber, '001');
  assert.equal(visit.billAmountMinor, 12345);
  assert.equal(visit.scannerRoleAtTime, 'staff');
  assert.equal(visit.scannedByUid, 'staff');
  assert.equal(visit.currency, 'INR');
  assert.equal(records('billKeys')[0].checkInId, first.checkInId);
  assert.equal(records('shopProgress')[0].eligibleVisitCount, 1);
  assert.equal(records('follows')[0].status, 'active');
  assert.equal(records('milestoneEntitlements')[0].status, 'PENDING_OWNER_ALLOCATION');
  assert.deepEqual(records('audit').map(a => a.event).sort(), ['CHECKIN_COMPLETED', 'FOLLOW_CREATED', 'MILESTONE_EARNED']);
  assert.deepEqual(await credit('r1', { billNumber: ' 001 ' }, staff), first);
  assert.equal(records('audit').length, 3);
});

test('concurrent daily collision and bill collision reject, audit and leave the second bill unreserved', async () => {
  const { credit, records, midnight } = setup();
  const results = await Promise.allSettled([credit('r1'), credit('r2', { billNumber: '002' })]);
  assert.equal(results[0].status, 'fulfilled');
  assert.equal(results[1].reason.details.reason, 'duplicate_day');
  assert.equal(records('billKeys').length, 1);
  await assert.rejects(credit('r3', { customerUid: 'other' }), e => e.details.reason === 'duplicate_bill');
  await assert.rejects(credit('r2', { billNumber: '002' }), e => e.details.reason === 'duplicate_day');
  assert.equal(records('audit').filter(a => a.event === 'CHECKIN_DUPLICATE_DAY').length, 1);
  midnight();
  assert.equal((await credit('r4', { billNumber: '002' })).eligibleVisitCount, 2);
  assert.equal(records('checkIns')[1].shopLocalDate, '2026-12-22');
  assert.equal((await credit('r5', { shopId: 'b' })).eligibleVisitCount, 1);
  assert.equal(records('shopProgress').length, 2);
  assert.equal(records('follows').length, 2);
});

test('same bill cannot credit simultaneous different customers; same customer can visit two shops on one day', async () => {
  const { credit, records } = setup();
  const results = await Promise.allSettled([credit('r1'), credit('r2', { customerUid: 'other' })]);
  assert.equal(results[1].reason.details.reason, 'duplicate_bill');
  await credit('r3', { shopId: 'b' });
  assert.equal(records('checkIns').length, 2);
});

test('milestone edit behind progress earns on next visit, prior snapshots remain and eligible check-in restores unfollowed shop', async () => {
  const { credit, store, records, nextDay } = setup();
  await credit('r1');
  nextDay();
  assert.equal((await credit('r2', { billNumber: '002' })).earned.length, 0);
  store.data.set('shops/a', shop('Shop A', [milestone('first', 9, 2), milestone('later', 1, 2), milestone('new', 2)]));
  const follow = records('follows')[0];
  store.data.set('follows/' + follow.id, { ...follow, status: 'unfollowed' });
  nextDay();
  const third = await credit('r3', { billNumber: '003' });
  assert.equal(third.earned.length, 2);
  assert.equal(records('milestoneEntitlements').find(e => e.milestoneId === 'first').milestoneSnapshot.visits, 1);
  assert.equal(records('milestoneEntitlements').find(e => e.milestoneId === 'later').milestoneSnapshot.revision, 2);
  assert.equal(records('follows')[0].status, 'active');
  assert.equal(records('audit').filter(a => a.event === 'FOLLOW_REACTIVATED').length, 1);
  nextDay();
  assert.equal((await credit('r4', { billNumber: '004' })).earned.length, 0);
  assert.equal(records('shopProgress')[0].eligibleVisitCount, 4);
});

test('validates role, assignment, recipient, bill and changed replay fingerprint', async () => {
  const { svc, credit, store, records } = setup();
  await assert.rejects(credit('r1', {}, customer), { code: 'permission-denied' });
  await assert.rejects(credit('r2', { shopId: 'b' }, staff), { code: 'permission-denied' });
  await assert.rejects(credit('r3', { customerUid: 'staff' }), e => e.details.reason === 'invalid_customer');
  await assert.rejects(credit('r4', { customerUid: 'unknown' }), e => e.details.reason === 'invalid_customer');
  await assert.rejects(credit('r5', { billAmountMinor: 0 }), e => e.details.reason === 'invalid_bill');
  await assert.rejects(credit('r6', { billNumber: '  ' }), e => e.details.reason === 'invalid_bill');
  await assert.rejects(credit('r7', { billAmountMinor: 1.5 }), e => e.details.reason === 'invalid_bill');
  const lookup = await svc.execute(staff, 'lookup', { shopId: 'a', customerUid: 'customer', requestId: 'lookup' });
  assert.deepEqual(lookup, { displayName: 'customer', shopName: 'Shop A' });
  assert.equal(records('checkIns').length, 0);
  await credit('r8', {}, staff);
  await assert.rejects(credit('r8', { billNumber: 'changed' }, staff), { code: 'already-exists' });
  store.data.set('users/staff', user('staff', ['b']));
  await assert.rejects(credit('r8', {}, staff), { code: 'permission-denied' });
  assert.equal(records('checkIns').length, 1);
});

test('audit failure rolls back every visit write and permits safe retry', async () => {
  const { credit, store, records } = setup();
  store.failAudit = true;
  await assert.rejects(credit('r1'), /audit unavailable/);
  for (const collection of ['checkIns', 'billKeys', 'shopProgress', 'milestoneEntitlements', 'follows', 'requests', 'audit']) {
    assert.equal(records(collection).length, 0);
  }
  store.failAudit = false;
  await credit('r1');
  assert.equal(records('checkIns').length, 1);
});

test('progress only returns own records/current targets and buckets require an earned entitlement and current assignment', async () => {
  const { credit, svc, store } = setup();
  const result = await credit('r1');
  await credit('r2', { customerUid: 'other', billNumber: 'other' });
  const page = await svc.page(customer, { section: 'progress' });
  assert.equal(page.items.length, 1);
  assert.equal(page.items[0].eligibleVisitCount, 1);
  assert.equal(page.items[0].nextMilestoneVisit, 3);
  assert.equal(page.items[0].earned.length, 1);
  await assert.rejects(svc.page(owner, { section: 'progress' }), { code: 'permission-denied' });
  await assert.rejects(svc.page(customer, { section: 'progress', customerUid: 'other' }), { code: 'invalid-argument' });
  store.data.set('buckets/active', { libraryId: 'library', active: true, name: 'Active', independentAllocationEnabled: false });
  store.data.set('buckets/inactive', { libraryId: 'library', active: false, name: 'Inactive' });
  store.data.set('buckets/foreign', { libraryId: 'foreign', active: true, name: 'Foreign' });
  const query = { section: 'buckets', shopId: 'a', entitlementId: result.earned[0].id };
  assert.deepEqual((await svc.page(staff, query)).items, [{ id: 'active', name: 'Active' }]);
  await assert.rejects(svc.page(staff, { ...query, entitlementId: 'missing' }), { code: 'failed-precondition' });
  store.afterList = () => { store.data.set('users/staff', user('staff', ['b'])); };
  await assert.rejects(svc.page(staff, query), { code: 'permission-denied' });
  store.afterList = () => { store.data.set('users/customer', user('staff', ['a'])); };
  await assert.rejects(svc.page(customer, { section: 'progress' }), { code: 'permission-denied' });
});
