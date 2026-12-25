import { FieldPath, getFirestore } from "firebase-admin/firestore";

export type RecordData = Record<string, any>;
export type Filters = Record<string, string | boolean>;
export interface Transaction {
  get(path: string): Promise<RecordData | undefined>;
  list(collection: string, limit: number, filters?: Filters): Promise<RecordData[]>;
  create(path: string, value: RecordData): void;
  set(path: string, value: RecordData): void;
}
export interface AuditQuery {
  filters: Filters;
  from: number;
  to: number;
  cursor?: { timestamp: number; id: string };
}
export interface Store {
  run<T>(work: (tx: Transaction) => Promise<T>): Promise<T>;
  list(collection: string, limit: number, after?: string, filters?: Filters): Promise<RecordData[]>;
  count(collection: string, filters: Filters): Promise<number>;
  auditPage(query: AuditQuery, limit: number): Promise<RecordData[]>;
}

function queryFor(collection: string, limit: number, filters: Filters = {}, after?: string) {
  let query = getFirestore().collection(collection).orderBy("__name__");
  for (const [field, value] of Object.entries(filters)) query = query.where(field, "==", value);
  if (after) query = query.startAfter(after);
  return query.limit(limit);
}

export class FirestoreStore implements Store {
  async run<T>(work: (tx: Transaction) => Promise<T>): Promise<T> {
    const db = getFirestore();
    return db.runTransaction((tx) => work({
      get: async (path) => (await tx.get(db.doc(path))).data(),
      list: async (collection, limit, filters) => (await tx.get(queryFor(collection, limit, filters))).docs.map(doc => ({ ...doc.data(), id: doc.id })),
      create: (path, value) => { tx.create(db.doc(path), value); },
      set: (path, value) => { tx.set(db.doc(path), value); },
    }));
  }

  async list(collection: string, limit: number, after?: string, filters?: Filters): Promise<RecordData[]> {
    return (await queryFor(collection, limit, filters, after).get()).docs.map((doc) => ({ ...doc.data(), id: doc.id }));
  }

  async count(collection: string, filters: Filters): Promise<number> {
    let query: FirebaseFirestore.Query = getFirestore().collection(collection);
    for (const [field, value] of Object.entries(filters)) query = query.where(field, "==", value);
    return (await query.count().get()).data().count;
  }

  async auditPage(options: AuditQuery, limit: number): Promise<RecordData[]> {
    let query = getFirestore().collection("audit").where("timestamp", ">=", options.from)
      .where("timestamp", "<", options.to).orderBy("timestamp", "desc").orderBy(FieldPath.documentId(), "desc");
    for (const [field, value] of Object.entries(options.filters)) query = query.where(field, "==", value);
    if (options.cursor) query = query.startAfter(options.cursor.timestamp, options.cursor.id);
    return (await query.limit(limit).get()).docs.map(doc => ({ ...doc.data(), id: doc.id }));
  }
}
