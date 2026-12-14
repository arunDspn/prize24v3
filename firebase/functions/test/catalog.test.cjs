const { test } = require('node:test');
const assert = require('node:assert/strict');
const { CatalogService } = require('../lib/catalog');
const { IdentityService } = require('../lib/identity');

class MemoryStore {
  data = new Map();
  queue = Promise.resolve();
  failAudit = false;
  afterList;
  run(work) {
    const result = this.queue.then(async () => {
      const draft = structuredClone(this.data);
      let writing = false;
      const result = await work({
        get: async path => {
          assert.equal(writing, false, 'reads must precede writes');
          return structuredClone(draft.get(path));
        },
        set: (path, value) => { writing = true; draft.set(path, structuredClone(value)); },
        create: (path, value) => {
          writing = true;
          if (this.failAudit && path.startsWith('audit/')) throw new Error('audit unavailable');
          assert.equal(draft.has(path), false);
          draft.set(path, structuredClone(value));
        },
      });
      this.data = draft;
      return result;
    });
    this.queue = result.catch(() => {});
    return result;
  }
  async list(collection, limit, after) {
    const items = [...this.data].filter(([path]) => path.startsWith(`${collection}/`) && !path.slice(collection.length + 1).includes('/'))
      .map(([path, value]) => ({ ...value, id: path.slice(collection.length + 1) }))
      .sort((a, b) => a.id.localeCompare(b.id)).filter(r => !after || r.id > after).slice(0, limit);
    this.afterList?.();
    return structuredClone(items);
  }
}
const caller = uid => ({ uid, token: { firebase: { sign_in_provider: 'google.com' } } });
const deployment = 'p24-development';
async function setup() {
  const store = new MemoryStore();
  const identity = new IdentityService(store, deployment);
  for (const uid of ['owner', 'customer', 'staff']) await identity.session(caller(uid));
  await identity.provisionOwner('owner', 'operator', 'test', 'provision');
  const catalog = new CatalogService(store, deployment, () => 1800000000000);
  let request = 0;
  const action = (operation, data = {}, uid = 'owner') => catalog.execute(caller(uid), operation, { requestId: `request-${++request}`, ...data });
  const shop = await action('createShop', { name: 'Shop A' });
  const library = await action('createLibrary', { name: 'Library', active: true });
  const bucket = await action('createBucket', { libraryId: library.id, name: 'Bucket', active: true });
  await identity.execute(caller('owner'), 'addStaffByQr', { requestId: 'staff-qr', shopId: shop.id, customerUid: 'staff' });
  return { store, identity, catalog, action, shop, library, bucket };
}
const successes = store => [...store.data].filter(([key, value]) => key.startsWith('audit/') && value.outcome === 'success');

test('Owner creates and renames a shop without touching histories; whole-library linking is revision checked', async () => {
  const { store, action, shop, library } = await setup();
  store.data.set('visits/history', { shopId: shop.id, count: 8 });
  const updated = await action('updateShop', { shopId: shop.id, revision: 1, name: 'New name' });
  assert.equal(updated.id, shop.id);
  assert.equal(updated.createdBy, 'owner');
  assert.equal(updated.timezone, 'Asia/Kolkata');
  assert.equal(updated.currency, 'INR');
  assert.equal(updated.createdAt, 1800000000000);
  await assert.rejects(action('setShopLibrary', { shopId: shop.id, revision: 1, libraryId: library.id }), { code: 'failed-precondition' });
  const linked = await action('setShopLibrary', { shopId: shop.id, revision: 2, libraryId: library.id });
  assert.equal(linked.giftLibraryId, library.id);
  await action('setShopLibrary', { shopId: shop.id, revision: 3, libraryId: null });
  assert.deepEqual(store.data.get('visits/history'), { shopId: shop.id, count: 8 });
});

test('bucket opt-in defaults false, Owner edits permission, and before/after values are audited', async () => {
  const { store, action, library, bucket } = await setup();
  assert.equal(bucket.independentAllocationEnabled, false);
  const updated = await action('updateBucket', { id: bucket.id, libraryId: library.id, revision: 1,
    name: 'Enabled', active: true, independentAllocationEnabled: true });
  assert.equal(updated.independentAllocationEnabled, true);
  assert.equal(updated.permissionUpdatedBy, 'owner');
  assert.equal(updated.permissionUpdatedAt, 1800000000000);
  const event = successes(store).map(([, e]) => e).find(e => e.event === 'GIFT_BUCKET_UPDATED');
  assert.equal(event.before.independentAllocationEnabled, false);
  assert.equal(event.after.independentAllocationEnabled, true);
  await action('updateBucket', { id: bucket.id, libraryId: library.id, revision: 2,
    name: 'Disabled', active: true, independentAllocationEnabled: false });
  assert.equal(store.data.get(`libraries/${library.id}/buckets/${bucket.id}`).independentAllocationEnabled, false);
});

test('strict fields prevent forged authority, permissions, stock, parent moves, and milestone restrictions', async () => {
  const { action, shop, library, bucket } = await setup();
  for (const bad of [{ role: 'owner' }, { deploymentId: 'foreign' }, { status: 'archived' }, { createdBy: 'forged' }, { timezone: 'UTC' }, { currency: 'USD' }]) {
    await assert.rejects(action('createShop', { name: 'forged', ...bad }), { code: 'invalid-argument' });
  }
  await assert.rejects(action('createItem', { name: 'Gift', active: true, libraryId: library.id, bucketId: bucket.id, stock: 99 }), { code: 'invalid-argument' });
  await assert.rejects(action('createMilestone', { shopId: shop.id, visits: 3, bucketIds: [bucket.id] }), { code: 'invalid-argument' });
  await assert.rejects(action('createBucket', { name: 'Invalid', active: true, libraryId: library.id, independentAllocationEnabled: 'true' }), { code: 'invalid-argument' });
  await assert.rejects(action('createShop', { name: '  ' }), { code: 'invalid-argument' });
});

test('Staff and Customer cannot mutate any configuration, even via direct backend calls', async () => {
  const { action, library, bucket } = await setup();
  for (const uid of ['staff', 'customer']) {
    for (const operation of ['createShop', 'updateShop', 'setShopLibrary', 'createLibrary', 'updateLibrary', 'createBucket', 'updateBucket', 'createItem', 'updateItem', 'createMilestone', 'updateMilestone']) {
      await assert.rejects(action(operation, { name: 'forged', id: bucket.id, libraryId: library.id }, uid), { code: 'permission-denied' });
    }
  }
});

test('hierarchy, deployment and active-library validation reject invalid links and item parents', async () => {
  const { store, action, shop, library, bucket } = await setup();
  const other = await action('createLibrary', { name: 'Other', active: true });
  await assert.rejects(action('createItem', { libraryId: other.id, bucketId: bucket.id, name: 'Bad', active: true }), { code: 'not-found' });
  store.data.get(`libraries/${other.id}`).deploymentId = 'foreign';
  await assert.rejects(action('setShopLibrary', { shopId: shop.id, revision: 1, libraryId: other.id }), { code: 'not-found' });
  await action('updateLibrary', { id: library.id, revision: 1, name: 'Inactive', active: false });
  await assert.rejects(action('setShopLibrary', { shopId: shop.id, revision: 1, libraryId: library.id }), { code: 'failed-precondition' });
  await assert.rejects(action('createBucket', { libraryId: '../escape', name: 'Bad', active: true }), { code: 'invalid-argument' });
});

test('configured milestones have stable identities, positive thresholds and no retroactive writes', async () => {
  const { store, action, shop } = await setup();
  const milestone = await action('createMilestone', { shopId: shop.id, visits: 7 });
  assert.match(milestone.id, /^[A-Za-z0-9_-]+$/);
  await assert.rejects(action('createMilestone', { shopId: shop.id, visits: 7 }), { code: 'already-exists' });
  for (const visits of [0, -1, 1.5, '5', Number.MAX_SAFE_INTEGER + 1]) {
    await assert.rejects(action('createMilestone', { shopId: shop.id, visits }), { code: 'invalid-argument' });
  }
  assert.equal([...store.data.keys()].some(k => /^(visits|entitlements|giftAllocations)\//.test(k)), false);
  await assert.rejects(action('updateMilestone', { shopId: shop.id, visits: 8 }), { code: 'invalid-argument' });
});

test('concurrent retries have one effect; payload reuse and replay after Owner revocation are denied', async () => {
  const { store, catalog } = await setup();
  const data = { requestId: 'retry-create', name: 'One shop' };
  const before = successes(store).length;
  const [a, b] = await Promise.all([catalog.execute(caller('owner'), 'createShop', data), catalog.execute(caller('owner'), 'createShop', data)]);
  assert.equal(a.id, b.id);
  assert.equal(successes(store).length, before + 1);
  await assert.rejects(catalog.execute(caller('owner'), 'createShop', { ...data, name: 'Changed' }), { code: 'already-exists' });
  store.data.get('deployment/current').ownerUid = 'replacement';
  await assert.rejects(catalog.execute(caller('owner'), 'createShop', data), { code: 'permission-denied' });
});

test('mandatory audit failure rolls back record and request; a retry can complete', async () => {
  const { store, catalog } = await setup();
  const before = structuredClone(store.data);
  store.failAudit = true;
  const data = { requestId: 'audit-retry', name: 'Atomic shop' };
  await assert.rejects(catalog.execute(caller('owner'), 'createShop', data), /audit unavailable/);
  assert.deepEqual(store.data, before);
  store.failAudit = false;
  assert.equal((await catalog.execute(caller('owner'), 'createShop', data)).name, 'Atomic shop');
});

test('Staff sees only assigned shop and connected hierarchy with operational fields; Customer denied', async () => {
  const { catalog, action, shop, library, bucket } = await setup();
  const other = await action('createShop', { name: 'Unassigned' });
  await action('setShopLibrary', { shopId: shop.id, libraryId: library.id, revision: 1 });
  await action('createItem', { libraryId: library.id, bucketId: bucket.id, name: 'Gift', active: true });
  const page = data => catalog.page(caller('staff'), data);
  const shops = await page({ section: 'shops', shopId: shop.id });
  assert.equal(shops.items[0].giftLibraryId, library.id);
  const buckets = await page({ section: 'buckets', shopId: shop.id, libraryId: library.id });
  assert.equal(buckets.items[0].independentAllocationEnabled, false);
  assert.equal(buckets.items[0].createdBy, undefined);
  const items = await page({ section: 'items', shopId: shop.id, libraryId: library.id, bucketId: bucket.id });
  assert.equal(items.items[0].name, 'Gift');
  await assert.rejects(page({ section: 'shops', shopId: other.id }), { code: 'permission-denied' });
  await assert.rejects(page({ section: 'buckets', libraryId: library.id }), { code: 'permission-denied' });
  await assert.rejects(catalog.page(caller('customer'), { section: 'libraries' }), { code: 'permission-denied' });
});

test('page revalidates authority after query: assignment revocation, role removal and library disconnection deny stale read', async () => {
  for (const change of ['assignment', 'role', 'library']) {
    const { store, catalog, action, shop, library } = await setup();
    await action('setShopLibrary', { shopId: shop.id, revision: 1, libraryId: library.id });
    store.afterList = () => {
      if (change === 'assignment') {
        store.data.get('access/staff').shopIds = ['different'];
        store.data.get('memberships/staff').shopIds = ['different'];
      } else if (change === 'role') {
        store.data.get('access/staff').role = 'customer';
        store.data.get('access/staff').shopIds = [];
      } else store.data.get(`shops/${shop.id}`).giftLibraryId = null;
    };
    await assert.rejects(catalog.page(caller('staff'), { section: 'buckets', shopId: shop.id, libraryId: library.id }), { code: 'permission-denied' });
  }
});

test('Owner pagination is bounded, parent-scoped and filters foreign deployment records', async () => {
  const { store, catalog } = await setup();
  for (let i = 0; i < 55; i++) store.data.set(`libraries/page-${String(i).padStart(3, '0')}`, { deploymentId: deployment, name: `${i}` });
  store.data.set('libraries/foreign', { deploymentId: 'other', name: 'secret' });
  const first = await catalog.page(caller('owner'), { section: 'libraries' });
  assert(first.items.length <= 50);
  assert(first.nextCursor);
  const second = await catalog.page(caller('owner'), { section: 'libraries', cursor: first.nextCursor });
  assert.equal(new Set([...first.items, ...second.items].map(r => r.id)).size, 56);
  assert.equal([...first.items, ...second.items].some(r => r.name === 'secret'), false);
});

test('one whole library serves two shops and includes new gifts; disabled bucket still appears for milestone selection', async () => {
  const { catalog, action, shop, library, bucket } = await setup();
  const second = await action('createShop', { name: 'Second shop' });
  for (const s of [shop, second]) await action('setShopLibrary', { shopId: s.id, revision: 1, libraryId: library.id });
  const gift = await action('createItem', { name: 'New gift', active: true, libraryId: library.id, bucketId: bucket.id });
  const renamed = await action('updateItem', { id: gift.id, revision: 1, name: 'Renamed gift', active: true, libraryId: library.id, bucketId: bucket.id });
  assert.equal(renamed.createdAt, gift.createdAt);
  for (const s of [shop, second]) {
    const buckets = await catalog.page(caller('owner'), { section: 'buckets', libraryId: library.id, shopId: s.id });
    assert.equal(buckets.items[0].independentAllocationEnabled, false);
    const items = await catalog.page(caller('owner'), { section: 'items', libraryId: library.id, bucketId: bucket.id, shopId: s.id });
    assert.equal(items.items[0].name, 'Renamed gift');
  }
  const enabled = await action('createBucket', { name: 'Enabled at creation', libraryId: library.id, active: true, independentAllocationEnabled: true });
  assert.equal(enabled.independentAllocationEnabled, true);
});

test('simultaneous Owner edits commit one revision and reject the stale editor', async () => {
  const { action, shop, store } = await setup();
  const results = await Promise.allSettled([
    action('updateShop', { shopId: shop.id, revision: 1, name: 'First editor' }),
    action('updateShop', { shopId: shop.id, revision: 1, name: 'Second editor' }),
  ]);
  assert.equal(results.filter(r => r.status === 'fulfilled').length, 1);
  assert.equal(results.find(r => r.status === 'rejected').reason.code, 'failed-precondition');
  assert.equal(store.data.get(`shops/${shop.id}`).revision, 2);
  const rejected = [...store.data].filter(([key, value]) => key.startsWith('audit/') && value.event === 'CATALOG_ACTION_REJECTED');
  assert.equal(rejected.length, 1);
});


test('Owner edits milestones at any time with stable IDs and version snapshots; Customer progress and earned rewards survive', async () => {
  const { action, shop, store } = await setup();
  const milestone = await action('createMilestone', { shopId: shop.id, visits: 7 });
  store.data.set('visits/customer-a', { shopId: shop.id, count: 5 });
  store.data.set('visits/customer-b', { shopId: shop.id, count: 4 });
  store.data.set('entitlements/earned', { shopId: shop.id, milestoneId: milestone.id, visits: 7, state: 'PENDING_OWNER_ALLOCATION' });
  const history = [...store.data].filter(([key]) => /^(visits|entitlements)\//.test(key));
  const edited = await action('updateMilestone', { shopId: shop.id, id: milestone.id, revision: 1, visits: 2 });
  assert.equal(edited.id, milestone.id);
  assert.equal(edited.visits, 2);
  assert.equal(edited.revision, 2);
  assert.equal(edited.adjustmentPolicy, 'nextEligibleVisit');
  assert.equal(store.data.get(`shops/${shop.id}/milestones/${milestone.id}/versions/1`).visits, 7);
  assert.equal(store.data.get(`shops/${shop.id}/milestones/${milestone.id}/versions/2`).visits, 2);
  assert.deepEqual([...store.data].filter(([key]) => /^(visits|entitlements)\//.test(key)), history);
  const event = successes(store).map(([, e]) => e).find(e => e.event === 'SHOP_MILESTONE_UPDATED');
  assert.equal(event.previousVisits, 7);
  assert.equal(event.visits, 2);
  assert.equal(event.milestoneId, milestone.id);
  await assert.rejects(action('updateMilestone', { shopId: shop.id, id: milestone.id, revision: 1, visits: 3 }), { code: 'failed-precondition' });
});

test('milestone edits cannot collide with another threshold or move to another shop', async () => {
  const { action, shop, store } = await setup();
  const milestone = await action('createMilestone', { shopId: shop.id, visits: 7 });
  await action('createMilestone', { shopId: shop.id, visits: 2 });
  await assert.rejects(action('updateMilestone', { shopId: shop.id, id: milestone.id, revision: 1, visits: 2 }), { code: 'already-exists' });
  assert.equal(store.data.get(`shops/${shop.id}/milestones/${milestone.id}`).visits, 7);
  const other = await action('createShop', { name: 'Other' });
  await assert.rejects(action('updateMilestone', { shopId: other.id, id: milestone.id, revision: 1, visits: 2 }), { code: 'not-found' });
});
