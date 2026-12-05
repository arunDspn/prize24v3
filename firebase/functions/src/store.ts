import { getFirestore } from "firebase-admin/firestore";

export type RecordData = Record<string, any>;
export interface Transaction {
  get(path: string): Promise<RecordData | undefined>;
  create(path: string, value: RecordData): void;
  set(path: string, value: RecordData): void;
}
export interface Store {
  run<T>(work: (tx: Transaction) => Promise<T>): Promise<T>;
  list(collection: string, limit: number, after?: string): Promise<RecordData[]>;
}

export class FirestoreStore implements Store {
  async run<T>(work: (tx: Transaction) => Promise<T>): Promise<T> {
    const db = getFirestore();
    return db.runTransaction((tx) => work({
      get: async (path) => (await tx.get(db.doc(path))).data(),
      create: (path, value) => { tx.create(db.doc(path), value); },
      set: (path, value) => { tx.set(db.doc(path), value); },
    }));
  }

  async list(collection: string, limit: number, after?: string): Promise<RecordData[]> {
    let query = getFirestore().collection(collection).orderBy("__name__").limit(limit);
    if (after) query = query.startAfter(after);
    return (await query.get()).docs.map((doc) => ({ ...doc.data(), id: doc.id }));
  }
}
