const test = require('node:test');
const assert = require('node:assert/strict');
const { FollowerService } = require('../lib/followers');
const { TopicSyncService } = require('../lib/topic-sync');
const { CheckInService, key } = require('../lib/checkins');
const { AuditService } = require('../lib/audit');
const { MemoryStore } = require('./memory-store.cjs');

const owner = { uid: 'owner', token: {} };
const staff = { uid: 'staff', token: {} };
const customer = { uid: 'customer', token: {} };
const other = { uid: 'other', token: {} };
const user = (role, shopIds = [], marketingEnabled = false) => ({ role, shopIds, status: 'active', displayName: role, phone: '', phoneVerified: false, marketingEnabled });
const installId = 'a'.repeat(32);
const secondId = 'b'.repeat(32);
const token = 'test-fcm-registration-token-1';
const token2 = 'test-fcm-registration-token-2';
const topicId = key(token);

function setup() {
  const store = new MemoryStore();
  store.data.set('users/owner', user('owner'));
  store.data.set('users/staff', user('staff', ['a']));
  store.data.set('users/customer', user('customer'));
  store.data.set('users/other', user('customer', [], true));
  for (const id of ['a','b']) store.data.set(`shops/${id}`, { name: id, status: 'active', milestones: [] });
  let time = Date.parse('2026-12-23T18:29:59Z');
  const sends = [], topicCalls = [], subscriptions = new Set();
  const provider = {
    send: async (...args) => { sends.push(args); return 'provider-id'; },
    changeTopic: async (registration, topic, subscribe) => {
      topicCalls.push([registration, topic, subscribe]);
      if (subscribe) subscriptions.add(`${registration}:${topic}`); else subscriptions.delete(`${registration}:${topic}`);
      return 'success';
    },
  };
  const svc = new FollowerService(store, 'dev', provider, () => time);
  const sync = new TopicSyncService(store, provider, () => time);
  const check = new CheckInService(store, 'dev', () => time);
  const actions = (actor, operation, data) => svc.execute(actor, operation, data);
  const credit = (requestId, customerUid = 'customer', shopId = 'a') => check.execute(staff, 'credit', {requestId, shopId, customerUid, billNumber: requestId, billAmountMinor: 100});
  const enable = () => actions(customer, 'setMarketingPreference', {requestId:'enable', enabled: true});
  const register = (actor = customer, registrationId = token, id = installId) => actions(actor, 'registerInstallation', {installationId: id, registrationId, platform:'ios'});
  const broadcast = (requestId, changes = {}, actor = owner) => actions(actor, 'sendBroadcast', {requestId, shopId:'a', title:'Sale', body:'Today', ...changes});
  const records = collection => [...store.data].filter(([path]) => path.startsWith(collection + '/')).map(([path, record]) => ({...record, id: path.split('/')[1]}));
  return {store, svc, sync, provider, sends, topicCalls, subscriptions, actions, credit, enable, register, broadcast, records, advance: ms => {time += ms;}, audit: new AuditService(store, 'dev', () => time)};
}

test('first follow, idempotent unfollow, reactivation on next eligible visit and unique Owner follower count', async () => {
  const {credit, actions, svc, records, advance} = setup();
  await credit('first');
  assert.equal((await svc.page(customer, {section:'following'})).items.length, 1);
  assert.equal((await svc.page(owner, {section:'followers', shopId:'a'})).count, 1);
  await actions(customer, 'unfollow', {requestId:'unfollow', shopId:'a'});
  await actions(customer, 'unfollow', {requestId:'unfollow2', shopId:'a'});
  assert.equal((await svc.page(customer, {section:'following'})).items.length, 0);
  assert.equal((await svc.page(owner, {section:'followers', shopId:'a'})).count, 0);
  await assert.rejects(credit('duplicate-day'), e => e.details.reason === 'duplicate_day');
  advance(1000);
  await credit('next');
  assert.equal(records('follows').length, 1);
  assert.equal(records('follows')[0].status, 'active');
  assert.equal(records('shopProgress')[0].eligibleVisitCount, 2);
  assert.equal(records('audit').filter(a => a.event === 'FOLLOW_REMOVED').length, 1);
  assert.equal(records('audit').filter(a => a.event === 'FOLLOW_REACTIVATED').length, 1);
  await assert.rejects(svc.page(staff, {section:'followers', shopId:'a'}), {code:'permission-denied'});
  await assert.rejects(actions(staff, 'unfollow', {requestId:'x', shopId:'a'}), {code:'permission-denied'});
});

test('topic reconciliation respects marketing consent, all installations, role promotion, unfollow, rotation and switch', async () => {
  const {credit, enable, register, sync, store, actions, subscriptions, svc} = setup();
  await credit('first');
  await assert.rejects(register(), {code:'permission-denied'});
  await enable();
  await register();
  await register(customer, token2, secondId);
  await sync.reconcile(topicId);
  await sync.reconcile(key(token2));
  assert.deepEqual([...subscriptions].sort(), [`${token2}:shop_a`, `${token}:shop_a`].sort());
  assert.equal((await svc.page(owner, {section:'followers', shopId:'a'})).count, 1);
  store.data.set('users/customer', user('staff', ['a'], true));
  await actions(customer, 'deactivateInstallation', {installationId: installId, accountSwitchOnly: true});
  assert.equal(store.data.get(`installations/${installId}`).active, true);
  await sync.reconcile(topicId);
  await sync.reconcile(key(token2));
  assert.equal(subscriptions.size, 0);
  store.data.set('users/customer', user('customer', [], true));
  await sync.reconcile(topicId);
  assert.equal(subscriptions.size, 1);
  await actions(customer, 'unfollow', {requestId:'unfollow', shopId:'a'});
  await sync.reconcile(topicId);
  assert.equal(subscriptions.size, 0);
  await credit('other', 'other');
  await actions(other, 'deactivateInstallation', {installationId: installId, accountSwitchOnly: true});
  assert.equal(store.data.get(`installations/${installId}`).active, false);
  await register(other, token, installId);
  await sync.reconcile(topicId);
  assert.deepEqual([...subscriptions], [`${token}:shop_a`]);
  await register(other, 'new-rotated-token', installId);
  await sync.reconcile(topicId);
  await sync.reconcile(key('new-rotated-token'));
  assert.deepEqual([...subscriptions], ['new-rotated-token:shop_a']);
  assert.equal(store.data.get(`topicSync/${topicId}`).registrationId, null);
  await actions(other, 'deactivateInstallation', {installationId: installId});
  await sync.reconcile(key('new-rotated-token'));
  assert.equal(subscriptions.size, 0);
});

test('uncertain subscribe is durably reconciled with current opt-out, not stale intent', async () => {
  const {credit, enable, register, sync, actions, provider, subscriptions, store} = setup();
  await credit('first'); await enable(); await register();
  const original = provider.changeTopic;
  provider.changeTopic = async (...args) => { await original(...args); throw new Error('timeout'); };
  await sync.reconcile(topicId);
  assert.equal(store.data.get(`topicSync/${topicId}`).pending.subscribe, true);
  assert.equal(subscriptions.size, 1);
  await actions(customer, 'setMarketingPreference', {requestId:'disable', enabled:false});
  provider.changeTopic = original;
  await sync.reconcile(topicId);
  assert.equal(subscriptions.size, 0);
  assert.equal(store.data.get(`topicSync/${topicId}`).pending, null);
});

test('broadcast uses one shop topic, idempotent sends, quota, permissions and separate delivery audit', async () => {
  const {broadcast, sends, records, advance, svc, credit, enable} = setup();
  const result = await broadcast('first');
  assert.equal(result.status, 'accepted_by_fcm');
  assert.equal(sends[0][0], 'shop_a');
  assert.equal(sends[0][3].shopId, 'a');
  assert.deepEqual(await broadcast('first'), result);
  await assert.rejects(broadcast('first', {title:'changed'}), {code:'already-exists'});
  await assert.rejects(broadcast('staff', {}, staff), {code:'permission-denied'});
  await assert.rejects(broadcast('invalid', {title:' '.repeat(12)}), {code:'invalid-argument'});
  await credit('follow');
  await enable();
  const longBody = '🎁'.repeat(1000);
  const long = await broadcast('localized', {body: longBody});
  assert.ok(Buffer.byteLength(sends.at(-1)[2]) <= 1000);
  assert.equal((await svc.page(customer, {section:'announcementEligibility', shopId:'a', broadcastId:long.broadcastId})).body, longBody);
  for (let i=0;i<8;i++) await broadcast(`more-${i}`);
  await assert.rejects(broadcast('over-limit'), e => e.details.reason === 'daily_broadcast_limit');
  assert.equal(sends.length, 10);
  advance(1000);
  await broadcast('next-day');
  assert.equal(sends.length, 11);
  assert.equal(records('audit').filter(a => a.event === 'BROADCAST_OUTCOME').length, 11);
  assert.equal((await svc.page(owner, {section:'broadcasts', shopId:'a'})).items.length, 11);
});

test('ambiguous provider outcome is never sent twice; audit failure before provider sends nothing', async () => {
  const {broadcast, provider, store, sends, records} = setup();
  provider.send = async (...args) => { sends.push(args); throw new Error('uncertain'); };
  store.failAudit = true;
  await assert.rejects(broadcast('audit-fail'), /audit unavailable/);
  assert.equal(sends.length, 0);
  store.failAudit = false;
  assert.equal((await broadcast('unknown')).status, 'unknown');
  assert.equal((await broadcast('unknown')).status, 'unknown');
  assert.equal(sends.length, 1);
  assert.equal(records('broadcasts').length, 1);
});

test('audit listing is Owner-only, filtered and descending; CSV protects formulas, avoids secrets and is audited once', async () => {
  const {audit, store, advance, records} = setup();
  const date = Date.parse('2026-12-22T00:00:00Z');
  store.data.set('audit/a', {timestamp:date, event:'CHECKIN_COMPLETED', outcome:'success', actorUid:'staff', shopId:'a', billNumber:'=1+1', billAmountMinor:100, token:'secret', snapshot:{email:'private'}});
  store.data.set('audit/b', {timestamp:date+1000, event:'CHECKIN_COMPLETED', outcome:'success', actorUid:'staff', shopId:'a', billNumber:'"quoted", bill', billAmountMinor:250});
  store.data.set('audit/c', {timestamp:date+2000, event:'FOLLOW_CREATED', actorUid:'staff', shopId:'b'});
  const filters = {from:date, to:date+10000, shopId:'a', actorUid:'staff', event:'CHECKIN_COMPLETED'};
  const page = await audit.page(owner, filters);
  assert.deepEqual(page.items.map(i => i.id), ['b','a']);
  assert.equal(page.items[1].token, undefined);
  assert.equal(page.items[1].snapshot, undefined);
  await assert.rejects(audit.page(staff, filters), {code:'permission-denied'});
  await assert.rejects(audit.export(customer, {...filters, requestId:'denied'}), {code:'permission-denied'});
  const result = await audit.export(owner, {...filters, requestId:'export'});
  assert.equal(result.count, 2);
  assert.match(result.csv, /"'=1\+1"/);
  assert.match(result.csv, /""quoted"", bill/);
  assert.doesNotMatch(result.csv, /secret|private/);
  advance(1000);
  assert.deepEqual(await audit.export(owner, {...filters, requestId:'export'}), result);
  assert.equal(records('audit').filter(a => a.event === 'AUDIT_EXPORTED').length, 1);
  store.afterList = () => { store.data.set('users/owner', user('customer')); };
  await assert.rejects(audit.page(owner, filters), {code:'permission-denied'});
});
