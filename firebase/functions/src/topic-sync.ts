import { getMessaging } from "firebase-admin/messaging";
import { key } from "./checkins";
import { MessagingProvider, shopTopic } from "./followers";
import { RecordData, Store, Transaction } from "./store";

export class FirebaseMessagingProvider implements MessagingProvider {
  async send(topic: string, title: string, body: string, data: Record<string, string>) {
    return getMessaging().send({ topic, notification: { title, body }, data });
  }

  async changeTopic(token: string, topic: string, subscribe: boolean): Promise<"success" | "invalid"> {
    const messaging = getMessaging();
    const result = subscribe ? await messaging.subscribeToTopic(token, topic) : await messaging.unsubscribeFromTopic(token, topic);
    if (result.failureCount === 0) return "success";
    const error = result.errors[0]?.error;
    if (["messaging/registration-token-not-registered", "messaging/invalid-registration-token"].includes(error?.code ?? "")) return "invalid";
    throw error ?? new Error("Topic operation failed.");
  }
}

/** One scheduled worker owns provider operations. Each call persists its intent
 * first; ambiguous outcomes are reconciled against current authority on retry. */
export class TopicSyncService {
  constructor(readonly store: Store, readonly messaging: MessagingProvider, readonly now = () => Date.now()) {}

  private async eligible(tx: Transaction, sync: RecordData): Promise<string | null> {
    const install = await tx.get(`installations/${sync.installationId}`);
    if (!install || install.active !== true || install.registrationId !== sync.registrationId) return null;
    const user = await tx.get(`users/${install.uid}`);
    return user?.role === "customer" && user.status === "active" && user.marketingEnabled === true ? install.uid : null;
  }

  private async desired(tx: Transaction, sync: RecordData, shopId: string): Promise<boolean> {
    const uid = await this.eligible(tx, sync);
    if (!uid) return false;
    const [follow, shop] = await Promise.all([tx.get(`follows/${key(shopId, uid)}`), tx.get(`shops/${shopId}`)]);
    return follow?.status === "active" && follow.customerUid === uid && follow.shopId === shopId && shop?.status === "active";
  }

  async reconcile(syncId: string): Promise<void> {
    const path = `topicSync/${syncId}`;
    const initial = await this.store.run(async tx => {
      const sync = await tx.get(path);
      if (!sync?.registrationId) return null;
      return { sync, uid: await this.eligible(tx, sync) };
    });
    if (!initial) return;
    // Include all known/maybe-subscribed topics so revocation and token rotation
    // unsubscribe old topics even when the in-flight provider outcome is unknown.
    const shops = new Set<string>(initial.sync.topics ?? []);
    if (initial.sync.pending?.shopId) shops.add(initial.sync.pending.shopId);
    if (initial.uid) {
      // FCM supports at most 2,000 topic subscriptions per registration. The
      // bounded per-run mutation budget below keeps the worker responsive.
      let cursor: string | undefined;
      do {
        const page = await this.store.list("follows", 100, cursor, { customerUid: initial.uid, status: "active" });
        for (const follow of page) shops.add(follow.shopId);
        cursor = page.length === 100 && shops.size < 2000 ? page.at(-1)!.id : undefined;
      } while (cursor);
    }
    let operations = 0;
    for (const shopId of shops) {
      if (operations >= 40) break;
      const intent = await this.store.run(async tx => {
        const sync = await tx.get(path);
        if (!sync?.registrationId) return null;
        const subscribe = await this.desired(tx, sync, shopId);
        const topics: string[] = sync.topics ?? [];
        const ambiguous = sync.pending?.shopId === shopId;
        // Complete an unknown operation before changing another topic. A later
        // retry recomputes desired state rather than replaying a stale intent.
        if (sync.pending && !ambiguous) return null;
        if (!ambiguous && topics.includes(shopId) === subscribe) return null;
        if (subscribe && !topics.includes(shopId) && topics.length >= 2000) return null;
        tx.set(path, { ...sync, pending: { shopId, subscribe }, updatedAt: this.now() });
        return { token: sync.registrationId as string, subscribe };
      });
      if (!intent) continue;
      operations++;
      let result: "success" | "invalid";
      try {
        result = await this.messaging.changeTopic(intent.token, shopTopic(shopId), intent.subscribe);
      } catch (_) {
        // Preserve the intent without provider error contents or token logging.
        await this.store.run(async tx => {
          const sync = await tx.get(path);
          if (sync) tx.set(path, { ...sync, lastError: "topic_operation_unknown", updatedAt: this.now() });
        });
        return;
      }
      await this.store.run(async tx => {
        const sync = await tx.get(path);
        if (!sync) return;
        if (result === "invalid") {
          const install = await tx.get(`installations/${sync.installationId}`);
          if (install?.registrationId === intent.token) tx.set(`installations/${sync.installationId}`, { ...install, active: false, registrationId: null, updatedAt: this.now() });
          tx.set(path, { ...sync, registrationId: null, activeToken: false, topics: [], pending: null, lastError: "registration_invalid", updatedAt: this.now() });
        } else {
          const topics = new Set<string>(sync.topics ?? []);
          if (intent.subscribe) topics.add(shopId); else topics.delete(shopId);
          tx.set(path, { ...sync, topics: [...topics].sort(), pending: null, lastError: null, updatedAt: this.now() });
        }
      });
      if (result === "invalid") return;
    }
    // Remove the retired token value after all its possible subscriptions have
    // been removed. The hashed record remains available for a later binding.
    await this.store.run(async tx => {
      const sync = await tx.get(path);
      if (!sync?.registrationId || sync.pending || sync.topics?.length) return;
      const install = await tx.get(`installations/${sync.installationId}`);
      if (!install || install.active !== true || install.registrationId !== sync.registrationId) {
        tx.set(path, { ...sync, registrationId: null, activeToken: false, updatedAt: this.now() });
      }
    });
  }

  async sweep() {
    const cursorPath = "runtime/topicSweep";
    const previous = await this.store.run(tx => tx.get(cursorPath));
    const records = await this.store.list("topicSync", 25, previous?.cursor ?? undefined, { activeToken: true });
    for (const record of records) {
      await this.reconcile(record.id);
      await this.store.run(async tx => tx.set(cursorPath, { cursor: record.id, updatedAt: this.now() }));
    }
    if (records.length < 25) await this.store.run(async tx => tx.set(cursorPath, { cursor: null, updatedAt: this.now() }));
  }
}
