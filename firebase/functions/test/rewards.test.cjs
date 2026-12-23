const test = require('node:test');
const assert = require('node:assert/strict');
const { RewardService } = require('../lib/rewards');
const { CheckInService } = require('../lib/checkins');
const { MemoryStore } = require('./memory-store.cjs');

const owner = { uid: 'owner', token: {} };
const staff = { uid: 'staff', token: {} };
const customer = { uid: 'customer', token: {} };
const other = { uid: 'other', token: {} };
const user = (role, shopIds = []) => ({ role, shopIds, status: 'active', displayName: role, phone: '', phoneVerified: false });

function setup() {
  const store = new MemoryStore();
  for (const actor of [owner, staff, customer, other]) {
    store.data.set(`users/${actor.uid}`, user(actor === other ? 'customer' : actor.uid, actor === staff ? ['a'] : []));
  }
  for (const shopId of ['a', 'b']) store.data.set(`shops/${shopId}`, { name: shopId, status: 'active', giftLibraryId: 'lib', milestones: [{ id: 'first', visits: 1, revision: 1 }] });
  store.data.set('libraries/lib', { name: 'Gifts', active: true });
  store.data.set('buckets/bucket', { name: 'Bucket', libraryId: 'lib', active: true, independentAllocationEnabled: true });
  store.data.set('buckets/disabled', { name: 'Disabled', libraryId: 'lib', active: true, independentAllocationEnabled: false });
  store.data.set('items/item', { name: 'Gift', libraryId: 'lib', bucketId: 'bucket', active: true, revision: 1 });
  store.data.set('items/otherItem', { name: 'Other gift', libraryId: 'lib', bucketId: 'disabled', active: true, revision: 1 });
  let now = Date.parse('2026-12-21T18:29:59Z');
  const svc = new RewardService(store, 'dev', () => now);
  const check = new CheckInService(store, 'dev', () => now);
  const earn = async () => (await check.execute(staff, 'credit', { requestId: 'visit', shopId: 'a', customerUid: 'customer', billNumber: '001', billAmountMinor: 100 })).earned[0].id;
  const allocate = (requestId, changes = {}, actor = staff) => svc.execute(actor, 'allocateIndependent', { requestId, shopId: 'a', bucketId: 'bucket', itemId: 'item', customerUid: 'customer', ...changes });
  const milestone = (requestId, entitlementId, changes = {}, actor = owner, operation = 'allocateMilestone') => svc.execute(actor, operation, { requestId, shopId: 'a', entitlementId, bucketId: 'disabled', itemId: 'otherItem', ...changes });
  const redeem = (requestId, allocationId, actor = owner, shopId = 'a') => svc.execute(actor, 'redeemGift', { requestId, shopId, allocationId });
  const records = collection => [...store.data].filter(([path]) => path.startsWith(`${collection}/`)).map(([, value]) => value);
  return { store, svc, earn, allocate, milestone, redeem, records, midnight: () => { now += 1000; } };
}

test('independent allocation is direct, one unit, and never credits visits; same-day concurrency and retry are safe', async () => {
  const { allocate, records, midnight } = setup();
  const [a, b] = await Promise.allSettled([allocate('a'), allocate('b', {}, owner)]);
  assert.equal(a.status, 'fulfilled');
  assert.equal(b.reason.details.reason, 'duplicate_gift_day');
  assert.deepEqual(await allocate('a'), a.value);
  assert.equal(records('allocations').length, 1);
  const allocation = records('allocations')[0];
  assert.equal(allocation.origin, 'independent_bucket_scan');
  assert.equal(allocation.quantity, 1);
  assert.equal(allocation.allocatedByUid, 'staff');
  assert.equal(allocation.approvedByUid, null);
  assert.equal(allocation.status, 'ALLOCATED');
  assert.equal(allocation.shopLocalDate, '2026-12-21');
  await allocate('other-shop', { shopId: 'b' }, owner);
  await allocate('other-customer', { customerUid: 'other' });
  midnight();
  await allocate('next-day');
  assert.equal(records('allocations').length, 4);
  assert.equal(records('allocations').at(-1).shopLocalDate, '2026-12-22');
  for (const collection of ['checkIns', 'shopProgress', 'milestoneEntitlements', 'follows', 'inventory']) assert.equal(records(collection).length, 0);
  assert.equal(records('audit').filter(a => a.event === 'BUCKET_GIFT_ALLOCATED').length, 4);
  assert.equal(records('audit').filter(a => a.event === 'GIFT_ALLOCATION_FAILED').length, 1);
});

test('milestone preparation, Owner-only allocation, concurrent duplicate and Owner-only handover preserve separate history', async () => {
  const { earn, milestone, redeem, store, records, svc } = setup();
  const entitlementId = await earn();
  const original = structuredClone(store.data.get(`milestoneEntitlements/${entitlementId}`));
  const prepared = await milestone('prepare', entitlementId, {}, staff, 'prepareMilestone');
  assert.equal(prepared.status, 'PENDING_OWNER_ALLOCATION');
  assert.equal(records('allocations').length, 0);
  assert.equal((await svc.page(owner, { section: 'giftPending', shopId: 'a' })).items[0].selection.itemId, 'otherItem');
  await assert.rejects(milestone('staff-allocate', entitlementId, {}, staff), { code: 'permission-denied' });
  const [a, b] = await Promise.allSettled([milestone('owner-allocate', entitlementId), milestone('duplicate', entitlementId)]);
  assert.equal(a.status, 'fulfilled');
  assert.equal(b.reason.details.reason, 'milestone_unavailable');
  assert.deepEqual(await milestone('owner-allocate', entitlementId), a.value);
  assert.equal(records('allocations').length, 1);
  const allocation = records('allocations')[0];
  assert.equal(allocation.origin, 'milestone');
  assert.equal(allocation.initiatedByUid, 'staff');
  assert.equal(allocation.approvedByUid, 'owner');
  assert.equal(allocation.triggerCheckInId, original.triggerCheckInId);
  assert.deepEqual(allocation.milestoneSnapshot, original.milestoneSnapshot);
  assert.equal(records('milestoneEntitlements')[0].allocationId, a.value.allocationId);
  assert.equal(records('milestoneEntitlements')[0].status, 'ALLOCATED');
  assert.equal(records('shopProgress')[0].eligibleVisitCount, 1);
  await assert.rejects(redeem('staff-redeem', a.value.allocationId, staff), { code: 'permission-denied' });
  await assert.rejects(redeem('wrong-shop', a.value.allocationId, owner, 'b'), { code: 'failed-precondition' });
  const [r1, r2] = await Promise.allSettled([redeem('redeem', a.value.allocationId), redeem('repeat', a.value.allocationId)]);
  assert.equal(r1.value.status, 'REDEEMED');
  assert.equal(r2.reason.details.reason, 'handover_unavailable');
  assert.deepEqual(await redeem('redeem', a.value.allocationId), r1.value);
  assert.equal(records('allocations')[0].redeemedByUid, 'owner');
  assert.equal(records('audit').filter(a => a.event === 'MILESTONE_GIFT_ALLOCATED').length, 1);
  assert.equal(records('audit').filter(a => a.event === 'GIFT_REDEEMED').length, 1);
});

test('current assignment, bucket switch, parent and customer role are enforced at commit', async () => {
  const { svc, allocate, store, records, redeem } = setup();
  await svc.execute(staff, 'lookupGift', { requestId: 'scan', shopId: 'a', bucketId: 'bucket', customerUid: 'customer' });
  store.data.set('buckets/bucket', { ...store.data.get('buckets/bucket'), independentAllocationEnabled: false });
  await assert.rejects(allocate('disabled'), e => e.details.reason === 'bucket_disabled');
  await assert.rejects(allocate('disabled-owner', {}, owner), e => e.details.reason === 'bucket_disabled');
  store.data.set('buckets/bucket', { ...store.data.get('buckets/bucket'), independentAllocationEnabled: true });
  await assert.rejects(allocate('wrong-item', { itemId: 'otherItem' }), e => e.details.reason === 'item_unavailable');
  await assert.rejects(allocate('wrong-shop', { shopId: 'b' }), { code: 'permission-denied' });
  await assert.rejects(allocate('wrong-role', {}, customer), { code: 'permission-denied' });
  await assert.rejects(allocate('staff-recipient', { customerUid: 'staff' }), e => e.details.reason === 'invalid_customer');
  const result = await allocate('good');
  store.data.set('users/staff', user('staff', ['b']));
  await assert.rejects(allocate('good'), { code: 'permission-denied' });
  await assert.rejects(allocate('revoked', { customerUid: 'other' }), { code: 'permission-denied' });
  store.data.set('buckets/bucket', { ...store.data.get('buckets/bucket'), independentAllocationEnabled: false });
  store.data.set('items/item', { ...store.data.get('items/item'), active: false, name: 'Renamed' });
  await redeem('existing-handover', result.allocationId);
  assert.equal(records('allocations').length, 1);
  assert.equal(records('allocations')[0].itemSnapshot.name, 'Gift');
  assert.equal(records('allocations')[0].status, 'REDEEMED');
});

test('earned milestone survives library replacement; only current active library can fulfill it', async () => {
  const { earn, milestone, store, records } = setup();
  const entitlementId = await earn();
  store.data.set('libraries/replacement', { name: 'Replacement', active: true });
  store.data.set('buckets/new', { name: 'New', active: true, libraryId: 'replacement' });
  store.data.set('items/new', { name: 'New gift', active: true, libraryId: 'replacement', bucketId: 'new' });
  store.data.set('shops/a', { ...store.data.get('shops/a'), giftLibraryId: 'replacement' });
  await assert.rejects(milestone('old', entitlementId), e => e.details.reason === 'bucket_unavailable');
  await milestone('new', entitlementId, { bucketId: 'new', itemId: 'new' });
  assert.equal(records('allocations')[0].libraryId, 'replacement');
  assert.equal(records('milestoneEntitlements')[0].giftLibraryIdAtEarn, 'lib');
});

test('allocation and handover roll back on mandatory audit failure, retries remain recoverable', async () => {
  const { allocate, redeem, earn, milestone, store, records } = setup();
  const entitlementId = await earn();
  store.failAudit = true;
  await assert.rejects(allocate('a'), /audit unavailable/);
  await assert.rejects(milestone('m', entitlementId), /audit unavailable/);
  assert.equal(records('allocations').length, 0);
  assert.equal(records('milestoneEntitlements')[0].status, 'PENDING_OWNER_ALLOCATION');
  store.failAudit = false;
  const allocation = await allocate('a');
  await milestone('m', entitlementId);
  store.failAudit = true;
  await assert.rejects(redeem('r', allocation.allocationId), /audit unavailable/);
  assert.equal(records('allocations')[0].status, 'ALLOCATED');
  store.failAudit = false;
  assert.equal((await redeem('r', allocation.allocationId)).status, 'REDEEMED');
});

test('protected pages expose only own rewards, current enabled items and Owner queues; post-query revocation denies', async () => {
  const { svc, allocate, earn, store, redeem } = setup();
  await earn();
  const allocation = await allocate('one');
  await allocate('other', { customerUid: 'other' });
  const mine = await svc.page(customer, { section: 'myAvailableGifts' });
  assert.equal(mine.items.length, 1);
  assert.equal(mine.items[0].id, allocation.allocationId);
  assert.equal(mine.items[0].customerUid, undefined);
  assert.equal((await svc.page(customer, { section: 'myPendingGifts' })).items.length, 1);
  assert.equal((await svc.page(owner, { section: 'giftHandovers', shopId: 'a' })).items.length, 2);
  await redeem('redeem', allocation.allocationId);
  assert.equal((await svc.page(customer, { section: 'myRedeemedGifts' })).items.length, 1);
  assert.equal((await svc.page(customer, { section: 'myAvailableGifts' })).items.length, 0);
  await assert.rejects(svc.page(staff, { section: 'giftHandovers', shopId: 'a' }), { code: 'permission-denied' });
  await assert.rejects(svc.page(customer, { section: 'myRedeemedGifts', customerUid: 'other' }), { code: 'invalid-argument' });
  const items = { section: 'giftItems', shopId: 'a', customerUid: 'customer', bucketId: 'bucket' };
  assert.equal((await svc.page(staff, items)).items[0].alreadyAllocated, true);
  assert.equal((await svc.page(owner, { section: 'giftShops', libraryId: 'lib', bucketId: 'bucket' })).items.length, 2);
  store.afterList = () => { store.data.set('users/staff', user('staff', ['b'])); };
  await assert.rejects(svc.page(staff, items), { code: 'permission-denied' });
  store.afterList = () => { store.data.set('users/customer', user('staff', ['a'])); };
  await assert.rejects(svc.page(customer, { section: 'myRedeemedGifts' }), { code: 'permission-denied' });
});
