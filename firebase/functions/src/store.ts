import { getFirestore } from "firebase-admin/firestore";

export type RecordData = Record<string, any>;
export type Filters = Record<string, string | boolean>;
export interface Transaction {
  get(path: string): Promise<RecordData | undefined>;
  list(collection: string, limit: number, filters?: Filters): Promise<RecordData[]>;
  create(path: string, value: RecordData): void;
  set(path: string, value: RecordData): void;
}
export interface Store {
  run<T>(work: (tx: Transaction) => Promise<T>): Promise<T>;
  list(collection: string, limit: number, after?: string, filters?: Filters): Promise<RecordData[]>;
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
}
