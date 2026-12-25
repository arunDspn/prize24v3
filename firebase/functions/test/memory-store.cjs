const assert = require('node:assert/strict');

function page(data, collection, limit, after, filters = {}) {
  return [...data].filter(([path, value]) => path.startsWith(`${collection}/`) &&
    !path.slice(collection.length + 1).includes('/') &&
    Object.entries(filters).every(([field, expected]) => value[field] === expected))
    .map(([path, value]) => ({ ...value, id: path.slice(collection.length + 1) }))
    .sort((a, b) => a.id.localeCompare(b.id)).filter(r => !after || r.id > after).slice(0, limit);
}

// Serialized, rollback-capable Firestore transaction test double.
class MemoryStore {
  data = new Map();
  queue = Promise.resolve();
  failAudit = false;
  afterList;
  run(work) {
    const pending = this.queue.then(async () => {
      const draft = structuredClone(this.data);
      let writing = false;
      const result = await work({
        get: async path => {
          assert.equal(writing, false, 'Firestore reads must precede writes');
          return structuredClone(draft.get(path));
        },
        list: async (collection, limit, filters) => {
          assert.equal(writing, false, 'Firestore reads must precede writes');
          return structuredClone(page(draft, collection, limit, undefined, filters));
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
    this.queue = pending.catch(() => {});
    return pending;
  }
  async count(collection, filters) { return page(this.data, collection, Infinity, undefined, filters).length; }
  async auditPage(query, limit) {
    const items = page(this.data, 'audit', Infinity, undefined, query.filters)
      .filter(r => r.timestamp >= query.from && r.timestamp < query.to)
      .sort((a, b) => b.timestamp - a.timestamp || b.id.localeCompare(a.id))
      .filter(r => !query.cursor || r.timestamp < query.cursor.timestamp || (r.timestamp === query.cursor.timestamp && r.id < query.cursor.id))
      .slice(0, limit);
    this.afterList?.();
    return structuredClone(items);
  }
  async list(collection, limit, after, filters) {
    const items = page(this.data, collection, limit, after, filters);
    this.afterList?.();
    return structuredClone(items);
  }
}
module.exports = { MemoryStore };
