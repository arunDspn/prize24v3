import { randomUUID } from "node:crypto";
import { customerUid, fail, fields, id, key } from "./checkins";
import { Caller, IdentityService } from "./identity";
import { AuditQuery, Filters, RecordData, Store, Transaction } from "./store";

const pageSize = 50;
const exportLimit = 1000;
const columns = ["id", "timestamp", "event", "outcome", "actorUid", "actorRole", "customerUid", "affectedUid", "shopId",
  "billNumber", "billAmountMinor", "currency", "checkInId", "milestoneId", "entitlementId", "allocationId", "origin", "libraryId", "bucketId", "itemId",
  "broadcastId", "deliveryStatus", "reason", "requestId"] as const;
const details = ["operation", "recordId", "previousVisitCount", "resultingVisitCount", "achievedVisitCount", "shopLocalDate",
  "approvedByUid", "allocatedByUid", "redeemedByUid", "initiatedByUid", "providerMessageId", "enabled", "exportCount"];
// Audit records can predate the current schema. Expose only known report fields;
// never return a raw migration snapshot, arbitrary provider metadata or tokens.
function projection(record: RecordData): RecordData {
  const value: RecordData = {};
  for (const field of [...columns, ...details]) {
    const item = record[field];
    if (typeof item === "string" || typeof item === "boolean" || typeof item === "number") value[field] = item;
  }
  for (const field of ["itemSnapshot", "milestoneSnapshot", "selection", "before", "after"]) {
    const item = record[field];
    if (!item || typeof item !== "object") continue;
    const selected = Object.fromEntries(["name", "libraryName", "bucketName", "visits", "revision", "active", "independentAllocationEnabled", "itemId", "bucketId", "libraryId", "selectedByUid", "selectorRoleAtTime"]
      .filter(k => ["string", "number", "boolean"].includes(typeof item[k])).map(k => [k, item[k]]));
    if (Object.keys(selected).length) value[field] = selected;
  }
  if (record.exportFilters && typeof record.exportFilters === "object") {
    value.exportFilters = Object.fromEntries(["shopId", "actorUid", "event", "from", "to"]
      .filter(field => ["string", "number"].includes(typeof record.exportFilters[field])).map(field => [field, record.exportFilters[field]]));
  }
  return value;
}

function csvCell(value: unknown): string {
  // All string cells beginning with spreadsheet formula characters (including
  // prefixed whitespace/control characters) are escaped as text.
  let text = value === undefined || value === null ? "" : String(value);
  if (typeof value === "string" && /^(?:[\t\r\n]|[\s\u0000-\u001f]*[=+\-@＝＋－＠])/.test(text)) text = `'${text}`;
  return `"${text.replace(/"/g, '""')}"`;
}
function csv(rows: RecordData[]): string {
  return [columns.join(","), ...rows.map(row => columns.map(column => csvCell(column === "timestamp" ? new Date(row.timestamp).toISOString() : row[column])).join(","))].join("\r\n") + "\r\n";
}
function query(data: RecordData, exportRequest = false): AuditQuery {
  fields(data, ["from", "to", "shopId", "actorUid", "event", ...(exportRequest ? ["requestId"] : ["cursor"])]);
  const from = data.from ?? 0;
  const to = data.to ?? 8640000000000000;
  if (!Number.isSafeInteger(from) || !Number.isSafeInteger(to) || from < 0 || to <= from || to > 8640000000000000) fail("invalid-argument", "Invalid date range.");
  const filters: Filters = {};
  if (data.shopId !== undefined) filters.shopId = id(data.shopId);
  if (data.actorUid !== undefined) filters.actorUid = customerUid(data.actorUid);
  if (data.event !== undefined) filters.event = id(data.event);
  let cursor: AuditQuery["cursor"];
  if (data.cursor !== undefined) {
    const c = data.cursor;
    if (!c || typeof c !== "object" || Array.isArray(c) || !Number.isSafeInteger(c.timestamp) || c.timestamp < from || c.timestamp >= to) fail("invalid-argument", "Invalid audit cursor.");
    fields(c, ["timestamp", "id"]);
    cursor = { timestamp: c.timestamp, id: id(c.id) };
  }
  return { filters, from, to, cursor };
}

export class AuditService {
  private readonly identity: IdentityService;
  constructor(readonly store: Store, readonly deploymentId: string, readonly now = () => Date.now()) {
    this.identity = new IdentityService(store, deploymentId, now);
  }
  private async owner(tx: Transaction, caller: Caller) {
    if ((await this.identity.access(tx, caller.uid)).role !== "owner") fail("permission-denied", "Owner permission required.");
  }
  async page(caller: Caller, data: RecordData) {
    const options = query(data);
    await this.store.run(tx => this.owner(tx, caller));
    const records = await this.store.auditPage(options, pageSize);
    await this.store.run(tx => this.owner(tx, caller));
    return { items: records.map(projection), nextCursor: records.length === pageSize ? { timestamp: records.at(-1)!.timestamp, id: records.at(-1)!.id } : null };
  }
  async export(caller: Caller, data: RecordData) {
    const options = query(data, true);
    const requestId = id(data.requestId);
    const path = `requests/audit-export-${key(caller.uid, requestId)}`;
    const fingerprint = key(JSON.stringify(options));
    const existing = await this.store.run(async tx => {
      await this.owner(tx, caller);
      const previous = await tx.get(path);
      if (previous && previous.fingerprint !== fingerprint) fail("already-exists", "Request identifier already used.");
      return previous;
    });
    // Fix the upper bound on the first successful request. On reconciliation,
    // query the same immutable interval and do not duplicate the export audit.
    const effectiveTo = existing?.effectiveTo ?? Math.min(options.to, this.now());
    const records = effectiveTo > options.from ? await this.store.auditPage({ ...options, to: effectiveTo }, exportLimit + 1) : [];
    const tooLarge = records.length > exportLimit;
    const rows = records.slice(0, exportLimit).map(projection);
    const output = csv(rows);
    const rejected = tooLarge || Buffer.byteLength(output, "utf8") > 2_000_000;
    await this.store.run(async tx => {
      await this.owner(tx, caller);
      const previous = await tx.get(path);
      if (previous) {
        if (previous.fingerprint !== fingerprint) fail("already-exists", "Request identifier already used.");
        // Concurrent same-request exports must reconcile the same cutoff.
        if (previous.effectiveTo !== effectiveTo) fail("aborted", "Retry export using the same request identifier.");
        return;
      }
      tx.create(path, { uid: caller.uid, scope: "audit-export", fingerprint, effectiveTo, timestamp: this.now() });
      tx.create(`audit/${randomUUID()}`, { schemaVersion: 1, deploymentId: this.deploymentId, actorUid: caller.uid, actorRole: "owner",
        event: rejected ? "AUDIT_EXPORT_REJECTED" : "AUDIT_EXPORTED", requestId, timestamp: this.now(), outcome: rejected ? "rejected" : "success",
        exportFilters: { ...options.filters, from: options.from, to: effectiveTo }, exportCount: rejected ? 0 : rows.length,
        ...(rejected ? { reason: "export_too_large" } : {}) });
    });
    if (rejected) fail("failed-precondition", "Narrow the date or other filters to export up to 1000 records.", "export_too_large");
    return { csv: output, count: rows.length, filename: `audit_logs_${new Date(effectiveTo).toISOString().replace(/[:.]/g, "-")}.csv` };
  }
}
