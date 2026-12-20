const { test } = require('node:test');
const assert = require('node:assert/strict');
const { createHash } = require('node:crypto');
const { Timestamp } = require('firebase-admin/firestore');
const { planMigration, encode, decode } = require('../scripts/migrate-firestore.cjs');
const { IdentityService } = require('../lib/identity');
const { CatalogService } = require('../lib/catalog');
const { MemoryStore } = require('./memory-store.cjs');

const deploymentId = 'p24-development';
const legacy = value => ({ deploymentId, ...value });
const hash = value => createHash('sha256').update(value).digest('hex');
const fingerprint = (operation, data) => hash(JSON.stringify({ operation, fields: Object.keys(data).sort().map(key => [key, data[key]]) }));
const caller = uid => ({ uid, token: { firebase: { sign_in_provider: 'google.com' } } });

function fixture() {
  const milestone = legacy({ shopId: 'shop', visits: 7, revision: 1, effectiveAt: 20, createdAt: 20 });
  const scan = { requestId: 'scan', customerUid: 'staff', shopId: 'shop' };
  const create = { requestId: 'scan', name: 'Shop' };
  return new Map([
    ['deployment/current', legacy({ ownerUid: 'owner' })],
    ['access/owner', legacy({ uid: 'owner', role: 'owner', status: 'active', revision: 2, shopIds: [] })],
    ['profiles/owner', legacy({ uid: 'owner', displayName: 'Owner', phone: '', phoneVerified: false, createdAt: 1 })],
    ['access/staff', legacy({ uid: 'staff', role: 'staff', status: 'active', revision: 2, shopIds: ['shop'] })],
    ['profiles/staff', legacy({ uid: 'staff', displayName: 'Staff', phone: '12345', phoneVerified: false, createdAt: 2 })],
    ['memberships/staff', legacy({ uid: 'staff', status: 'active', shopIds: ['shop'], periodId: 'scan', addedAt: 10 })],
    ['shops/shop', legacy({ name: 'Shop', status: 'active', giftLibraryId: 'library', revision: 1 })],
    ['shops/shop/milestones/m', milestone],
    ['shops/shop/milestones/m/versions/1', milestone],
    ['shops/shop/milestoneThresholds/visits-7', legacy({ milestoneId: 'm', active: true })],
    ['libraries/library', legacy({ name: 'Library', active: true })],
    ['libraries/library/buckets/bucket', legacy({ libraryId: 'library', name: 'Bucket', active: true, independentAllocationEnabled: true })],
    ['libraries/library/buckets/bucket/items/item', legacy({ libraryId: 'library', bucketId: 'bucket', name: 'Item', active: true })],
    ['audit/old', legacy({ event: 'STAFF_ADDED_BY_QR', timestamp: 10 })],
    [`requests/${hash('owner:scan')}`, legacy({ uid: 'owner', fingerprint: fingerprint('addStaffByQr', scan), result: { value: { uid: 'staff', role: 'staff', shopIds: ['shop'] } }, timestamp: 10 })],
    [`catalogRequests/${hash('owner:scan')}`, legacy({ uid: 'owner', fingerprint: fingerprint('createShop', create), result: { id: 'shop', name: 'Shop' }, timestamp: 10 })],
  ]);
}

test('migration preserves identity, flat catalog, milestone versions and both request replay formats', async () => {
  const source = fixture();
  const { problems, writes } = planMigration(source);
  assert.deepEqual(problems, []);
  assert.deepEqual(writes.get('users/staff'), { role: 'staff', status: 'active', shopIds: ['shop'], displayName: 'Staff', phone: '12345', phoneVerified: false, createdAt: 2, lastStaffPeriodId: 'scan' });
  assert.equal(writes.get('shops/shop').milestones[0].id, 'm');
  assert.equal(writes.get('items/item').bucketId, 'bucket');
  assert.equal(writes.get('buckets/bucket').independentAllocationEnabled, true);
  assert([...writes.values()].some(record => record.event === 'MILESTONE_VERSION_IMPORTED' && record.snapshot.visits === 7));
  assert.equal(writes.has('audit/old'), false);
  const store = new MemoryStore();
  store.data = new Map([...source, ...writes]);
  assert.deepEqual(planMigration(store.data), { writes: new Map(), problems: [] });
  const identity = new IdentityService(store, deploymentId);
  assert.equal((await identity.session(caller('owner'))).role, 'owner');
  const original = await identity.execute(caller('owner'), 'addStaffByQr', { requestId: 'scan', customerUid: 'staff', shopId: 'shop' });
  assert.deepEqual(original, { uid: 'staff', role: 'staff', shopIds: ['shop'] });
  const catalog = new CatalogService(store, deploymentId);
  const replay = await catalog.execute(caller('owner'), 'createShop', { requestId: 'scan', name: 'Shop' });
  assert.deepEqual(replay, { id: 'shop', name: 'Shop' });
  assert.equal((await catalog.page(caller('staff'), { section: 'items', shopId: 'shop', libraryId: 'library', bucketId: 'bucket' })).items[0].id, 'item');
  await identity.execute(caller('owner'), 'setStaffShops', { requestId: 'remove', uid: 'staff', shopIds: [] });
  assert.equal((await identity.session(caller('staff'))).profile.phone, '12345');
});

test('migration rejects missing profiles, mismatched Owners, assignments, parents and destination conflicts', () => {
  for (const corrupt of [
    source => source.delete('profiles/staff'),
    source => { source.get('deployment/current').ownerUid = 'staff'; },
    source => { source.get('memberships/staff').shopIds = ['missing']; },
    source => { source.get('libraries/library/buckets/bucket/items/item').bucketId = 'other'; },
    source => source.set('users/owner', { role: 'customer' }),
    source => source.delete('shops/shop/milestones/m/versions/1'),
  ]) {
    const source = fixture();
    corrupt(source);
    assert(planMigration(source).problems.length > 0);
  }
});

test('legacy console deployment formatting is tolerated only for the configured deployment', () => {
  const source = fixture();
  source.get('deployment/current').deploymentId = ' p24-development ';
  assert.deepEqual(planMigration(source).problems, []);
  source.get('deployment/current').deploymentId = ' other-deployment ';
  assert(planMigration(source).problems.length > 0);
});

test('partially applied records can be resumed, and backup keeps Firestore timestamps and bytes', () => {
  const source = fixture();
  const full = planMigration(source);
  const partial = new Map([...source, ...[...full.writes].slice(0, 3)]);
  assert.deepEqual(planMigration(partial).problems, []);
  const original = { date: new Timestamp(1800000000, 123456789), bytes: Buffer.from('data'), values: [null, 1, 'text'] };
  assert.deepEqual(decode(JSON.parse(JSON.stringify(encode(original)))), original);
});
