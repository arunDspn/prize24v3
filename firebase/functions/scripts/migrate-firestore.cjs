// Run with the development callables in maintenance mode before applying.
const { createHash } = require('node:crypto');
const { isDeepStrictEqual } = require('node:util');
const { readFileSync, writeFileSync } = require('node:fs');
const { initializeApp, applicationDefault } = require('firebase-admin/app');
const { getFirestore, Timestamp, GeoPoint, DocumentReference } = require('firebase-admin/firestore');

const PROJECT = 'prize24v3';
const DEPLOYMENT = 'p24-development';
const collections = new Set(['access', 'profiles', 'memberships', 'deployment', 'users', 'shops',
  'libraries', 'buckets', 'items', 'audit', 'requests', 'catalogRequests']);
const roles = ['customer', 'staff', 'owner'];
const hash = value => createHash('sha256').update(value).digest('hex');
const same = (a, b) => isDeepStrictEqual(a, b);
const withoutDeployment = ({ deploymentId, ...data }) => data;
const docId = /^[A-Za-z0-9_-]{1,128}$/;

function planMigration(source) {
  const problems = [];
  const writes = new Map();
  const plannedUsers = new Map();
  const plannedShops = new Map();
  const entries = collection => [...source].filter(([path]) => path.startsWith(`${collection}/`) &&
    !path.slice(collection.length + 1).includes('/'));
  const report = (path, message) => problems.push(`${path}: ${message}`);
  const verifyDeployment = (path, record) => {
    if (record?.deploymentId !== DEPLOYMENT) report(path, 'unexpected or missing deployment ID');
  };
  const add = (path, value, replace = false) => {
    const existing = writes.get(path) ?? source.get(path);
    if (existing !== undefined && !same(existing, value) && !replace) {
      report(path, 'destination conflicts with migrated data');
      return;
    }
    if (!same(source.get(path), value)) writes.set(path, value);
  };
  const importAudit = (path, event, metadata, original) => {
    const id = `migration-${hash(path)}`;
    const date = original.updatedAt ?? original.createdAt ?? original.addedAt ?? original.effectiveAt ?? 0;
    add(`audit/${id}`, { schemaVersion: 1, deploymentId: DEPLOYMENT, actorUid: 'migration',
      actorRole: 'trusted-operator', event, outcome: 'success', requestId: id,
      timestamp: date instanceof Timestamp ? date.toMillis() : date, ...metadata, sourcePath: path, snapshot: original });
  };
  const userIds = new Set(['access', 'profiles', 'memberships'].flatMap(collection =>
    entries(collection).map(([path]) => path.split('/')[1])));
  const config = source.get('deployment/current');
  // The retired console-managed record may contain surrounding whitespace.
  // Every legacy user and the Owner pointer are still validated independently.
  if (config && (typeof config.deploymentId !== 'string' || config.deploymentId.trim() !== DEPLOYMENT)) {
    report('deployment/current', 'unexpected or missing deployment ID');
  }
  const legacyOwners = [];

  for (const uid of userIds) {
    const access = source.get(`access/${uid}`);
    const profile = source.get(`profiles/${uid}`);
    const membership = source.get(`memberships/${uid}`);
    if (!access || !profile) {
      report(`users/${uid}`, 'missing legacy access or profile');
      continue;
    }
    for (const [collection, record] of [['access', access], ['profiles', profile], ['memberships', membership]]) {
      if (!record) continue;
      verifyDeployment(`${collection}/${uid}`, record);
      if (record.uid !== uid) report(`${collection}/${uid}`, 'UID mismatch');
    }
    if (!roles.includes(access.role) || typeof access.status !== 'string' ||
        !Array.isArray(access.shopIds) || access.shopIds.some(id => typeof id !== 'string' || !docId.test(id)) ||
        new Set(access.shopIds).size !== access.shopIds.length ||
        typeof profile.displayName !== 'string' || typeof profile.phone !== 'string' || typeof profile.phoneVerified !== 'boolean') {
      report(`users/${uid}`, 'invalid role, assignments or profile');
      continue;
    }
    if (access.role === 'owner') legacyOwners.push(uid);
    if (access.role === 'staff') {
      if (!access.shopIds.length || membership?.status !== 'active' || !same(access.shopIds, membership.shopIds)) {
        report(`users/${uid}`, 'inconsistent legacy Staff assignments');
      }
    } else if (access.shopIds.length || membership?.status === 'active') {
      report(`users/${uid}`, 'unexpected Staff assignments');
    }
    const user = { displayName: profile.displayName, phone: profile.phone, phoneVerified: profile.phoneVerified,
      role: access.role, status: access.status, shopIds: access.shopIds };
    for (const field of ['createdAt', 'updatedAt']) if (profile[field] !== undefined) user[field] = profile[field];
    for (const field of Object.keys(profile)) {
      if (!['uid', 'deploymentId', 'displayName', 'phone', 'phoneVerified', 'createdAt', 'updatedAt'].includes(field)) {
        report(`profiles/${uid}`, `unmapped profile field ${field}`);
      }
    }
    if (membership) {
      if (membership.periodId) user.lastStaffPeriodId = membership.periodId;
      importAudit(`memberships/${uid}`, 'STAFF_PERIOD_IMPORTED', { affectedUid: uid }, membership);
    }
    plannedUsers.set(uid, user);
    add(`users/${uid}`, user);
  }
  if (legacyOwners.length > 1 || (legacyOwners[0] ?? null) !== (config?.ownerUid ?? null)) {
    report('deployment/current', 'legacy Owner role and Owner UID disagree');
  }
  for (const [path, user] of entries('users')) {
    const uid = path.split('/')[1];
    if (!plannedUsers.has(uid)) plannedUsers.set(uid, user);
  }
  const activeOwners = [...plannedUsers.values()].filter(user => user.role === 'owner' && user.status === 'active');
  if (activeOwners.length > 1) report('users', 'multiple active Owners');

  for (const [path, shop] of entries('shops')) {
    const id = path.split('/')[1];
    const milestones = entries(`${path}/milestones`).map(([milestonePath, record]) => {
      verifyDeployment(milestonePath, record);
      const milestoneId = milestonePath.split('/').at(-1);
      if (record.shopId !== id) report(milestonePath, 'shop ID mismatch');
      const versions = entries(`${milestonePath}/versions`);
      if (!versions.some(([versionPath, version]) => versionPath.endsWith(`/${record.revision}`) && same(version, record))) {
        report(milestonePath, 'current milestone version missing or inconsistent');
      }
      for (const [versionPath, version] of versions) {
        verifyDeployment(versionPath, version);
        if (version.shopId !== id || String(version.revision) !== versionPath.split('/').at(-1)) report(versionPath, 'version identity mismatch');
        importAudit(versionPath, 'MILESTONE_VERSION_IMPORTED', { shopId: id, milestoneId, revision: version.revision }, version);
      }
      return { ...withoutDeployment(record), id: milestoneId };
    }).sort((a, b) => a.id.localeCompare(b.id));
    const guards = entries(`${path}/milestoneThresholds`);
    for (const [guardPath, guard] of guards) {
      verifyDeployment(guardPath, guard);
      if (guard.active && !milestones.some(m => m.id === guard.milestoneId && guardPath.endsWith(`/visits-${m.visits}`))) {
        report(guardPath, 'active milestone guard mismatch');
      }
    }
    for (const milestone of milestones) {
      if (!guards.some(([guardPath, guard]) => guard.active && guard.milestoneId === milestone.id && guardPath.endsWith(`/visits-${milestone.visits}`))) {
        report(path, `missing guard for milestone ${milestone.id}`);
      }
    }
    if (new Set(milestones.map(m => m.visits)).size !== milestones.length || milestones.some(m => !Number.isSafeInteger(m.visits) || m.visits < 1)) {
      report(path, 'invalid or duplicate milestone threshold');
    }
    if (shop.deploymentId !== undefined) verifyDeployment(path, shop);
    if (shop.milestones !== undefined && milestones.length && !same(shop.milestones, milestones)) report(path, 'existing milestone array conflicts with legacy records');
    const value = { ...withoutDeployment(shop), milestones: shop.milestones ?? milestones };
    plannedShops.set(id, value);
    add(path, value, true);
  }

  for (const [uid, user] of plannedUsers) {
    if (!Array.isArray(user.shopIds) || !roles.includes(user.role) ||
        (user.role === 'staff') !== (user.shopIds.length > 0)) {
      report(`users/${uid}`, 'invalid new user role or assignments');
      continue;
    }
    for (const id of user.shopIds) if (!plannedShops.has(id)) report(`users/${uid}`, 'assigned shop missing');
  }

  for (const [path, library] of entries('libraries')) {
    const libraryId = path.split('/')[1];
    if (library.deploymentId !== undefined) verifyDeployment(path, library);
    add(path, withoutDeployment(library), true);
    for (const [bucketPath, bucket] of entries(`${path}/buckets`)) {
      const bucketId = bucketPath.split('/').at(-1);
      verifyDeployment(bucketPath, bucket);
      if (bucket.libraryId !== libraryId) report(bucketPath, 'library ID mismatch');
      add(`buckets/${bucketId}`, withoutDeployment(bucket));
      for (const [itemPath, item] of entries(`${bucketPath}/items`)) {
        verifyDeployment(itemPath, item);
        if (item.libraryId !== libraryId || item.bucketId !== bucketId) report(itemPath, 'parent ID mismatch');
        add(`items/${itemPath.split('/').at(-1)}`, withoutDeployment(item));
      }
    }
  }
  for (const [id, shop] of plannedShops) {
    if (shop.giftLibraryId && !source.has(`libraries/${shop.giftLibraryId}`)) report(`shops/${id}`, 'linked library missing');
  }

  for (const [collection, scope] of [['requests', 'identity'], ['catalogRequests', 'catalog']]) {
    for (const [path, record] of entries(collection)) {
      const id = path.split('/')[1];
      if (collection === 'requests' && /^(identity|catalog)-[a-f0-9]{64}$/.test(id)) continue;
      verifyDeployment(path, record);
      const result = scope === 'identity' ? record.result?.value : record.result;
      if (!/^[a-f0-9]{64}$/.test(id) || result === undefined || record.timestamp === undefined || typeof record.uid !== 'string' || typeof record.fingerprint !== 'string') {
        report(path, 'invalid legacy request');
        continue;
      }
      add(`requests/${scope}-${id}`, { uid: record.uid, scope, fingerprint: record.fingerprint, result, timestamp: record.timestamp });
    }
  }

  for (const path of source.keys()) {
    const parts = path.split('/');
    if (parts.length > 2) {
      const supported = /^shops\/[^/]+\/(milestones|milestoneThresholds)\/[^/]+$|^shops\/[^/]+\/milestones\/[^/]+\/versions\/[^/]+$|^libraries\/[^/]+\/buckets\/[^/]+(?:\/items\/[^/]+)?$/.test(path);
      if (!supported || !source.has(parts.slice(0, -2).join('/'))) report(path, 'unexpected nested collection or missing parent');
    }
  }
  for (const [path, value] of writes) {
    if (documentSize(path, value) > 1048576) report(path, 'migrated document exceeds Firestore size limit');
  }
  return { writes, problems };
}

// Firestore's document size formula for the field types used by this app.
const stringSize = value => Buffer.byteLength(value) + 1;
function valueSize(value) {
  if (value === null || typeof value === 'boolean') return 1;
  if (typeof value === 'number' || value instanceof Timestamp) return 8;
  if (typeof value === 'string') return stringSize(value);
  if (Buffer.isBuffer(value)) return value.length;
  if (value instanceof GeoPoint) return 16;
  if (value instanceof DocumentReference) return nameSize(value.path);
  if (Array.isArray(value)) return value.reduce((size, item) => size + valueSize(item), 0);
  if (value && Object.getPrototypeOf(value) === Object.prototype) return mapSize(value);
  throw new Error('Unsupported Firestore field type in migration');
}
const mapSize = value => 32 + Object.entries(value).reduce((size, [key, field]) => size + stringSize(key) + valueSize(field), 0);
const nameSize = path => 16 + path.split('/').reduce((size, segment) => size + stringSize(segment), 0);
const documentSize = (path, value) => nameSize(path) + mapSize(value);

// Tagged values preserve Firestore-specific types in the private rollback backup.
function encode(value) {
  if (value instanceof Timestamp) return ['timestamp', value.seconds, value.nanoseconds];
  if (value instanceof GeoPoint) return ['geo', value.latitude, value.longitude];
  if (value instanceof DocumentReference) return ['reference', value.path];
  if (Buffer.isBuffer(value)) return ['bytes', value.toString('base64')];
  if (Array.isArray(value)) return ['array', value.map(encode)];
  if (value && Object.getPrototypeOf(value) === Object.prototype) return ['map', Object.entries(value).map(([key, field]) => [key, encode(field)])];
  if (typeof value === 'number' && !Number.isFinite(value)) return ['number', String(value)];
  if (value === null || ['number', 'string', 'boolean'].includes(typeof value)) return ['scalar', value];
  throw new Error('Unsupported Firestore field type in backup');
}
function decode(value, db) {
  const [type, a, b] = value;
  switch (type) {
    case 'timestamp': return new Timestamp(a, b);
    case 'geo': return new GeoPoint(a, b);
    case 'reference': return db.doc(a);
    case 'bytes': return Buffer.from(a, 'base64');
    case 'array': return a.map(item => decode(item, db));
    case 'map': return Object.fromEntries(a.map(([key, field]) => [key, decode(field, db)]));
    case 'number': return Number(a);
    case 'scalar': return a;
    default: throw new Error('Invalid migration backup');
  }
}

async function inventory(db) {
  const records = new Map();
  const unexpected = [];
  async function visit(collection) {
    for (const doc of await collection.listDocuments()) {
      const snapshot = await doc.get();
      if (snapshot.exists) records.set(doc.path, snapshot.data());
      for (const child of await doc.listCollections()) await visit(child);
    }
  }
  for (const collection of await db.listCollections()) {
    if (collections.has(collection.id)) await visit(collection);
    else unexpected.push(collection.id);
  }
  return { records, unexpected };
}

async function writeChecked(db, path, before, after) {
  await db.runTransaction(async tx => {
    const ref = db.doc(path);
    const existing = (await tx.get(ref)).data();
    if (same(existing, after)) return;
    if (!same(existing, before)) throw new Error(`Record changed during migration: ${path}`);
    if (after === undefined) tx.delete(ref);
    else tx.set(ref, after);
  });
}

async function requireMaintenance(credential) {
  const { access_token } = await credential.getAccessToken();
  const root = `https://cloudfunctions.googleapis.com/v2/projects/${PROJECT}/locations/asia-south1/functions`;
  const names = ['identitySession', 'identityAction', 'identityDirectory', 'catalogAction', 'catalogDirectory'];
  for (const name of names) {
    const response = await fetch(`${root}/${name}`, { headers: { Authorization: `Bearer ${access_token}` } });
    if (!response.ok) throw new Error(`Cannot verify maintenance for ${name}: HTTP ${response.status}`);
    const config = await response.json();
    if (config.state !== 'ACTIVE' || config.serviceConfig?.environmentVariables?.P24_MAINTENANCE !== 'true') {
      throw new Error(`Deploy all identity and catalog callables in maintenance mode before migration (${name}).`);
    }
  }
}

async function runMigration(args, connect = () => {
  const credential = applicationDefault();
  initializeApp({ credential, projectId: PROJECT });
  return { db: getFirestore(), credential };
}) {
  const [project, action, backupPath, ...extra] = args;
  if (project !== PROJECT || extra.length || !['--dry-run', '--apply', '--rollback'].includes(action) ||
      ((action !== '--dry-run') !== Boolean(backupPath))) {
    throw new Error(`Usage: node scripts/migrate-firestore.cjs ${PROJECT} --dry-run | --apply BACKUP_PATH | --rollback BACKUP_PATH`);
  }
  const { db, credential } = await connect();
  if (action !== '--dry-run') await requireMaintenance(credential);
  if (action === '--rollback') {
    const backup = JSON.parse(readFileSync(backupPath, 'utf8'));
    if (backup.project !== PROJECT || backup.format !== 1) throw new Error('Unexpected migration backup');
    const before = new Map(backup.source.map(([path, value]) => [path, decode(value, db)]));
    const writes = backup.writes.map(([path, value]) => [path, decode(value, db)]);
    // Check every affected document before restoring any of them.
    for (const [path, value] of writes) {
      const current = (await db.doc(path).get()).data();
      if (!same(current, value) && !same(current, before.get(path))) throw new Error(`Rollback conflict at ${path}`);
    }
    for (const [path, value] of writes.reverse()) await writeChecked(db, path, value, before.get(path));
    console.log(`Restored ${writes.length} affected documents.`);
    return;
  }
  const { records, unexpected } = await inventory(db);
  const { writes, problems } = planMigration(records);
  const counts = {};
  for (const path of records.keys()) counts[path.split('/')[0]] = (counts[path.split('/')[0]] ?? 0) + 1;
  console.log(JSON.stringify({ project: PROJECT, counts, destinationWrites: writes.size, unexpectedCollections: unexpected, problems }, null, 2));
  if (problems.length) throw new Error('Resolve migration conflicts before applying.');
  if (action === '--dry-run') return;
  writeFileSync(backupPath, JSON.stringify({ format: 1, project: PROJECT, source: [...records].map(([path, value]) => [path, encode(value)]),
    writes: [...writes].map(([path, value]) => [path, encode(value)]) }), { flag: 'wx', mode: 0o600 });
  for (const [path, value] of writes) await writeChecked(db, path, records.get(path), value);
  const updated = await inventory(db);
  const check = planMigration(updated.records);
  if (check.problems.length || check.writes.size) throw new Error('Post-migration verification failed; retain maintenance mode and the backup.');
  console.log(`Migration verified, ${writes.size} documents written.`);
}

module.exports = { planMigration, encode, decode, runMigration };
if (require.main === module) runMigration(process.argv.slice(2)).catch(error => { console.error(error.message); process.exitCode = 1; });
