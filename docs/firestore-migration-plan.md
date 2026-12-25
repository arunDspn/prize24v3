# Firestore simplification and migration plan

Approved for implementation on 2026-12-18. The source implementation and hosted cutover to `prize24v3` are complete. The migration verified two user documents and two scoped request records. All six functions are active with maintenance disabled, and the new rules and indexes are deployed. Authenticated app acceptance and subsequent explicitly approved legacy cleanup remain open. Each branded deployment uses its own Firebase project under the agreed development architecture.

## 1. Target collections

Use one document for each business entity, keyed by its existing ID. Use the Firebase Auth UID as the user document ID. Store relationships as IDs and query them when needed.

```text
users/{uid}
shops/{shopId}
libraries/{libraryId}
buckets/{bucketId}
items/{itemId}
audit/{eventId}
requests/{requestKey}
```

| Collection | Main fields |
| --- | --- |
| `users` | `role`, `status`, `displayName`, `phone`, `phoneVerified`, `shopIds`, `createdAt` |
| `shops` | `name`, `status`, `giftLibraryId`, `milestones`, timestamps |
| `libraries` | `name`, `active`, timestamps |
| `buckets` | `libraryId`, `name`, `active`, `independentAllocationEnabled`, timestamps |
| `items` | `libraryId`, `bucketId`, `name`, `active`, timestamps |
| `audit` | Existing immutable business events, including Staff periods and milestone version snapshots |
| `requests` | Successful request identity, operation scope, fingerprint, result and timestamp for safe retries |

Example `users/{uid}` immediately after Google or Apple sign-in:

```json
{
  "displayName": "Example User",
  "phone": "",
  "phoneVerified": false,
  "role": "customer",
  "status": "active",
  "shopIds": []
}
```

Example `shops/{shopId}`:

```json
{
  "name": "Main Shop",
  "status": "active",
  "giftLibraryId": "library-1",
  "milestones": [
    {"id": "milestone-1", "visits": 5, "revision": 1},
    {"id": "milestone-2", "visits": 10, "revision": 1}
  ]
}
```

Examples omit timestamps and other metadata. Keep catalog edit revisions and milestone effective dates for existing stale-edit and versioning behavior. India-only timezone and currency come from the existing server defaults `Asia/Kolkata` and `INR`. The configured Firebase project is the deployment boundary. Retire the repeated `deploymentId` field from current business documents in the new format, and continue putting deployment context in audit records where required.

## 2. Identity and Owner access

- Registration creates `users/{uid}` with `role: customer`, `status: active` and an empty `shopIds` array. There is one user record containing the person's current role, own profile and Staff assignments.
- To make the first Owner, a trusted project administrator edits `users/{uid}.role` to `owner` in Firestore Console after the person signs in. The field edit is sufficient to resolve Owner Home on the next online session refresh.
- Preserve the existing single active Owner requirement using a bounded query of active Owner users when authorizing Owner operations. Zero Owners supports initial setup. If there are multiple active Owners, reject Owner authority until the records are corrected. The optional audited provisioning helper can query and grant in a transaction to prevent competing grants. Direct console edits in development skip the application's transactional provisioning audit. Before production release, settle how the required Owner grant audit is captured if direct console editing is the standard flow.
- The Owner scans a Customer UID under a shop. The function updates that user's `role` and `shopIds` with the audit and request result in the same transaction. Additional shop assignments update that array. Removing the last shop restores `customer`. Query `users` for active Staff, and by `shopIds` when listing a shop's Staff. Preserve the profile, UID and history. Retain an optional `lastStaffPeriodId` on the user, with period details in audit events.
- Allow the signed-in user to read their own user document for live role updates. Protect all client role/assignment writes and user enumeration with Firestore rules. Functions validate the caller's current user document and target shop on privileged operations. Profile fields remain allowlisted for edits. With a combined readable user document, Staff and Owner can technically read their own basic name and phone fields. Customer features and loyalty history still require Customer authority. This visibility consequence is part of the proposed schema.
- Watch `users/{uid}` from Flutter. Resolve changes to `role`, `status`, `shopIds` and the user's displayed profile through the existing server session check. This removes the requirement to manually bump an identity revision. Retain online validation, revocation and late-response handling.

## 3. Shops and catalog

- Keep `shops` and `libraries` as first-class collections. A shop references the complete library through `giftLibraryId`. Multiple shops can reference the same library. A Staff user reads the linked library only through an assigned shop.
- Flatten bucket and item documents using their existing IDs, with parent ID fields. Owner and Staff catalog browsing queries by parent ID, with pagination and current role/shop checks. Keep library links, names, active flags and the Owner-controlled bucket allocation switch.
- Store the current configured milestones in the shop document. Each milestone has a stable ID, threshold, effective date and revision. Update the current list in one shop transaction, checking threshold uniqueness against that list. Record a complete immutable milestone version in the audit event on each edit. This replaces standalone current milestone, threshold guard and version documents while retaining the history needed for the next-visit adjustment and future earned reward snapshots.
- The milestone list is small configuration. Keep historical visits, reward records and expanding lists in separate documents as they are implemented. Firestore documents have a 1 MiB size limit, so verify that the combined configurations fit during the migration dry run. If existing data is too large, revise the model to use a flat dedicated milestones collection for every shop before cutover. See [Firestore limits](https://firebase.google.com/docs/firestore/quotas) and [data structure guidance](https://firebase.google.com/docs/firestore/manage-data/structure-data).
- Keep atomic mutations, idempotency and immutable audit records. These support concurrent Staff changes, duplicate QR frames, configuration edits and the future loyalty and reward transactions. Firestore provides [serializable transaction isolation](https://firebase.google.com/docs/firestore/transaction-data-contention).

## 4. Existing record migration

| Current path | New destination and handling |
| --- | --- |
| `access/{uid}` | `users/{uid}` role, status and shop IDs |
| `profiles/{uid}` | Same `users/{uid}` profile and original creation/update times |
| `memberships/{uid}` | Same user for current assignment and last period reference. Import remaining historical metadata into deterministic audit records |
| `deployment/current` | Verify its Owner UID against the existing active Owner during migration. The Owner role in `users` becomes authoritative |
| `shops/{shopId}` | Same document and ID, with the current milestone list added |
| `shops/{shopId}/milestones/{id}` | Shop's `milestones` list, preserving ID, threshold and revision |
| `shops/{shopId}/milestoneThresholds/*` | Validate existing active guards against current milestones. Their uniqueness function moves into the shop transaction |
| `shops/{shopId}/milestones/{id}/versions/{revision}` | Immutable audit import records keyed deterministically by shop, milestone and revision, preserving the full version and original dates |
| `libraries/{libraryId}` | Same library ID and fields |
| `libraries/{libraryId}/buckets/{id}` | `buckets/{id}`, with `libraryId` |
| `libraries/{libraryId}/buckets/{id}/items/{id}` | `items/{id}`, with `libraryId` and `bucketId` |
| `audit/{eventId}` | Preserve every existing audit event and its ID |
| `requests/*`, `catalogRequests/*` | Unified `requests`, using identity/catalog operation scopes to avoid key collisions. Preserve existing request fingerprints and replay results through a common format |

Use the existing project and Firebase Authentication accounts. Preserve all existing user, shop, library, bucket, item and milestone IDs. A migration dry run must report missing profiles, inconsistent roles/assignments, duplicate active Owners, conflicting flattened IDs, unknown parent references, foreign deployment records and unexpected business collections. Resolve discrepancies explicitly before writing. Actual hosted document counts and catalog deployment status must be inspected during the implementation preflight.

## 5. Implementation and cutover order

1. Record the schema decision and update the relevant FRDs and knowledge base. Keep pending product decisions on inventory, privacy, Owner transfer and other later-phase policies for their owning phases.
2. Adapt Firebase identity registration, session, profile, Staff operations, Owner access and directory queries to the `users` model. Switch catalog authorization to the same record. Update the transaction/store abstraction for filtered, paginated queries and the active Owner query. Rewrite catalog storage to use the flat parent references and shop milestones. Update Firestore rules and required indexes. Preserve callable operation names and existing UI-facing shapes where practical.
3. Update Flutter identity parsing and the live user document listener. Keep existing Owner, Staff and Customer UI flows. Update existing backend, auth and catalog tests and add migration regression coverage for records that the old schema created.
4. Build a resumable Admin SDK migration tool under `firebase/functions/scripts` with a read-only dry run and explicit apply mode scoped to `prize24v3`. Back up the affected documents, including nested collections, before applying. Compare record totals, IDs, references, roles, history and request replay results. Repeated runs must safely recognize already-migrated records.
5. Schedule a short development cutover. Stop identity and catalog writes, including writes through old callables, while the data is migrated. Deploy the updated backend and rules and install the matching iOS build before resuming testing. A single cutover avoids maintaining two live copies of each user. Old app builds that watch `access` will need an update.
6. Verify the new app and backend with real development accounts and compare migrated data against the backup. Keep the old collections restricted during this verification window. Remove retired collections and their descendants after acceptance and explicit cleanup approval.

For rollback before resuming writes, restore the prior backend/rules, app build and changed documents from the backup. If new-schema writes have already been accepted, reconcile those writes before rollback so newly created or updated business records are preserved.

## 6. Acceptance checks

- Existing Google account signs in with the same UID and profile. New Google/Apple accounts start as Customers. Changing the first Owner's `role` field alone switches the app to Owner Home following a fresh online session.
- Owner can create shops, configure shared libraries and milestones, add Staff by QR and remove Staff. A second active Owner is rejected. Staff sees only assigned shops. Client attempts to change roles or read other users are denied.
- Multiple-shop assignments, final Staff removal, revocation, stale responses and request retries work across the migration. Reject mismatched roles, invalid parent IDs and unauthorized requests on the backend.
- Current and historical milestone IDs/versions, active library links, bucket switches, existing audit entries and request replay behavior survive migration. Concurrent edits of a shop enforce unique thresholds and preserve existing revision checks.
- Backend tests, Flutter analysis and affected unit/widget tests pass. Verify the development iOS build and hosted acceptance on the configured project. Maintain Android source/configuration and run native Android verification externally.

## 7. Future phases

Complete the hosted cutover and identity/catalog acceptance for Phases 2 and 3 before Phase 4. Use the same entity-oriented layout from then on. The following collection names are proposed implementation targets for the remaining phases. Business-policy decisions retain their existing status in the [decision register](P24_Pending_FRDs_Conflicts_and_Decisions.md).

### Phase 4 — Transactional check-ins and loyalty

| Collection | Purpose |
| --- | --- |
| `checkIns` | One credited check-in per customer/shop/local date, with bill details and historical scanner attribution |
| `billKeys` | Unique normalized bill number within a shop, linked to its check-in |
| `shopProgress` | One cumulative visit counter per customer/shop |
| `milestoneEntitlements` | One earned milestone per customer/shop/stable milestone ID, with immutable earned terms and pending allocation status |
| `follows` | One follower relationship per customer/shop, created on the first eligible visit |

Read the scanner, recipient and current `shops/{shopId}.milestones` through the existing user and shop model. Use deterministic, collision-safe document keys for the daily check-in, bill, progress, entitlement and follower identities. Commit the accepted visit, uniqueness key, cumulative count, earned entitlements, first-follow state, scoped `requests` result and `audit` events together. Evaluate the current milestone revision with the R-18 next-eligible-visit rule. The entitlement itself is the pending Owner allocation work item; later allocation reads that same record. Phase 6 adds installation synchronization and broadcasts.

Implement the shop scanner and bill entry UI, ordinary and milestone success states, and Customer progress. Verify concurrent daily/bill collisions, retry identity, milestone threshold edits, assignment revocation and preservation of historical records. P-06/P-07 confirmed by the user on 2026-12-21 (R-20/R-21).

### Phase 5 — Allocation and handover

- `allocations/{allocationId}` holds the recipient, shop, library, bucket, item, optional entitlement ID, origin, item snapshot, authorizing actors and lifecycle status. The milestone flow reads and updates the Phase 4 entitlement; the independent Bucket Scanner checks the current linked library, bucket flag and Staff assignment at commit. Both create an allocation with a durable audit and request result.
- Owner handover changes the allocation to `REDEEMED`, records the confirming Owner and timestamp, and creates a distinct redemption audit. This single allocation record represents its lifecycle, with a separate authorized handover transaction.
- R-22 confirms unlimited gift definitions. R-23 limits independent allocation to one unit/customer/item/shop/India day, using a deterministic allocation document ID. R-24 keeps pending milestone entitlements and selects from the currently connected active library. Cancellation and expiry retain their review gates.

Implement Owner pending allocation, the independent scanner, Customer reward views and Owner handover. Verify once-only allocation/redemption, role and bucket changes during scans, historical snapshots and India-day duplicate prevention.

### Phase 6 — Followers, FCM and audit tools

- Extend the `follows` records from Phase 4 with unfollow state and any approved preference fields. Use `installations` for independently managed account/device registrations, `topicSync` for durable installation/shop reconciliation where needed, and `broadcasts` for per-shop delivery requests and outcomes. Keep FCM registration identifiers in backend-protected installation records.
- Reconcile subscriptions using current user role/status, follower state and installation authority. Persist delivery intent and retry metadata before sending. FCM operations run outside business transactions.
- Reuse `audit` and its event envelope for Owner browsing, filters, pagination and CSV exports. Document required query indexes and approved privacy/export settings. Reuse scoped `requests` for retryable business mutations.

Implement first-follow visibility, unfollow, installation lifecycle, Owner messaging, audit browsing and CSV. Verify role revocation, account switching, unfollow persistence, delivery reconciliation and Owner-only broadcast/audit access. R-25–R-28 confirm eligible check-in re-follow, role-based marketing pause, per-shop FCM broadcast and quota, and Owner audit filters/CSV. Retention policy remains under P-24.

### Phase 7 — Lifecycle and white-label operations

- Implement approved account suspension and role lifecycle through `users/{uid}.status`, `role` and `shopIds`. For approved Owner transfer, update the affected user records in a controlled transaction and audit the grant/revocation. Preserve the one-active-Owner invariant. Settle production audit capture for direct initial Owner console edits.
- Implement approved check-in corrections and reward reversals against the original `checkIns`, `billKeys`, `shopProgress`, `milestoneEntitlements` and `allocations` records using compensating audit events and idempotent requests. Keep original uniqueness references and historical terms.
- Build approved privacy/export/deletion workflows using the user UID to find related records. A `lifecycleJobs` collection may hold durable processing checkpoints if required by the approved policy. Include legacy migration backups and retired collections in the relevant retention and cleanup review.
- Configure each branded client's Firebase project, native app identity, assets and signing/release automation. The first authorized Owner assignment uses that project's `users/{uid}.role` after their initial sign-in. Verify project mapping, security, role provisioning, release configuration and recovery operations. Review the remaining P-01/P-09/P-12/P-23/P-24 policies before their respective features and production release.

Across every phase, keep role and shop assignment authority in `users`, current milestones in `shops`, parent references in the flat catalog, and histories in their domain collections. Extend the existing callable authorization, protected query, transaction, request reconciliation and audit patterns. Keep user/shop documents small as visit, reward and follower records grow. Add indexes, unit/widget coverage and hosted acceptance evidence with each delivered workflow.
