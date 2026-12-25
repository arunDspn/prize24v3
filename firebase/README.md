# P24 development backend

Only `prize24v3` (project number `1053587140868`) / deployment
`p24-development` is configured. Functions and the default Native Firestore
database use `asia-south1`; public parameters live in `functions/.env.prize24v3`. No emulator,
production configuration or service-account keys are included.

From the repository root:

```sh
make backend-install
make backend-check
make config-check
```

For the existing development database, follow the [migration runbook](#firestore-schema-migration) before deploying the new backend.

The Firestore location is explicit in `firebase.json` and checked by `make config-check`.
Deployment can require billing/IAM/API setup. Do not silently upgrade a project
or use another project if deployment fails.

## Identity APIs and records

- `identitySession`: Firebase-authenticated caller; creates an ordinary Customer
  for a first Google/Apple sign-in, or resolves current protected authority.
  Returns Customer profile only for the Customer role.
- `identityAction`: `{operation, data}`. Operations are `addStaffByQr`
  (`requestId`, `customerUid`, `shopId`), `setStaffShops` (`requestId`, `uid`,
  `shopIds`), and `updateProfile` (`requestId`, optional contact `phone` string).
  No public operation grants/replaces Owner. Profile fields are allowlisted;
  contact numbers are never labeled verified or used to grant authority.
- `identityDirectory`: `{section: "shops" | "members", cursor?}`. Owner sees
  paged shops and active Staff users; Staff receives only the assigned shop names/status.
  Customer cannot use this endpoint. Pages contain at most 50 records, with
  `nextCursor` for each independently requested section.
- `readiness`: authenticated connection check; grants no business authority.

The current schema uses `users/{uid}` for the person's profile, `role`, `status`
and `shopIds`. Firebase Auth UID is the document ID. First sign-in creates a
Customer. A Staff user has one or more assigned shops; an Owner or Customer has
an empty assignment list. Owner operations check that exactly one active Owner
exists. One Firebase project defines the deployment boundary.

Business collections are `shops`, `libraries`, `buckets` and `items`. The server
writes immutable events to `audit/{eventId}` and successful operation results to
`requests/{scope}-{hash}`. Only the signed-in user's own `users/{uid}` has a
direct client get rule, for live role refresh. App writes and other business
reads use authenticated, authorization-checked callables.
Business changes, request result and required success audits commit together.
Business rejections append a bounded failure event without the rejected mutation.
Structural requests without a valid request ID are rejected before this transaction.
Infrastructure failure rolls back the operation; it does not claim an audit exists.

## Staff QR flow (R-16)

Person signs in as Customer → shows own Firebase UID QR → Owner opens a shop's
**Add as Staff Scanner** → scans → server promotes that existing Customer and
assigns that shop. No invitations, email channel, matching emails, tokens,
expiry or separate acceptance. QR alone grants no permission.

Retries retain the request ID. Repeated frames/scans never duplicate successful
promotion. Unknown/inactive UID, wrong shop and non-Owner
actors cannot promote. Existing Staff already assigned to that shop is a no-op;
additional shops use Owner Staff management. Membership, effective role and
required audits change atomically; Customer profile/history remain untouched.
Removing the final assignment restores Customer. Prior periods remain in audit
history and new membership periods reference the preceding period.

Audit events: `CUSTOMER_REGISTERED`, `OWNER_ROLE_PROVISIONED`,
`STAFF_ADDED_BY_QR`, `STAFF_SHOP_ASSIGNED`, `STAFF_ASSIGNMENTS_CHANGED`,
`STAFF_REMOVED`, `USER_ROLE_CHANGED`, `CUSTOMER_PROFILE_UPDATED` and
`IDENTITY_ACTION_REJECTED`. Envelope: schema version, deployment, actor UID/role,
server UTC epoch milliseconds, request ID, outcome and allowlisted transition
metadata. No provider tokens, QR images or contact-phone values are logged.
Owner audit browsing/CSV follows in Phase 6; no audit editing API or rule exists.
No TTL/deletion policy is configured; privacy processing awaits approved policy.

## Trusted initial Owner provisioning

In the migrated development schema, sign in and reach Customer Home. A trusted
project administrator can open Firestore → `users` → the intended UID and change
only `role` to `owner`. The next online refresh resolves Owner Home. Keep one
active Owner. The app denies Owner operations when multiple active Owners exist.

For an audited initial grant, the optional IAM-backed Admin SDK command validates
the enabled Google/Apple identity, checks for one Owner in a transaction, and
records the provisioning audit. Direct console edits skip those application audit
entries; the production audit workflow for manual grants remains open.

```sh
cd firebase/functions
npm run build
node scripts/provision-owner.cjs prize24v3 p24-development OWNER_UID OPERATOR_REFERENCE 'Verified initial Owner' UNIQUE_REQUEST_ID
```

Use authorized Application Default Credentials (ADC). For local user credentials
for Firebase Authentication, use a Desktop OAuth client with
`gcloud auth application-default login --client-id-file=/path/to/desktop-oauth-client.json`.
See [Firebase Admin SDK setup](https://firebase.google.com/docs/admin/setup#test-with-gcloud-end-user-credentials).

## Firestore schema migration

The approved [migration plan](../docs/firestore-migration-plan.md) consolidates
users, flattens the catalog and embeds current milestones in shop records. The
migration command preserves IDs, legacy audit events, membership and milestone
history and request replay results. Run against the development project with
ADC authorized for Firestore and Cloud Functions. The existing source collections
stay available for verification and explicit later cleanup.

1. Run a read-only preflight from `firebase/functions`:

   ```sh
   node scripts/migrate-firestore.cjs prize24v3 --dry-run
   ```

2. Resolve reported inconsistencies. Set `P24_MAINTENANCE=true` in
   `firebase/functions/.env.prize24v3`. Deploy all functions and indexes from `firebase/`:

   ```sh
   firebase deploy --project prize24v3 --only functions:p24,firestore:indexes --non-interactive
   ```

   Wait for the indexes and all deployments to become ready. Identity and catalog
   callables return `unavailable` during maintenance; coordinate trusted console
   edits and operator scripts to pause them too.
3. From `firebase/functions`, apply the migration with a new private backup file
   outside the repository:

   ```sh
   node scripts/migrate-firestore.cjs prize24v3 --apply /private/tmp/p24-firestore-backup.json
   ```

   The script checks deployed maintenance configuration, saves source and planned
   writes in an exclusive backup file, verifies each destination before writing,
   and repeats the dry run afterwards. For partial completion, retain the original
   backup and use a fresh backup filename on retry.
4. Deploy `firestore:rules` from `firebase/`, then set `P24_MAINTENANCE=false` and
   redeploy `functions:p24`. Install a matching app build and run the hosted
   acceptance checks. Collect a real Customer, Owner and Staff result before
   requesting cleanup of retired collections.
5. For rollback before new writes resume, keep functions in maintenance and run
   `node scripts/migrate-firestore.cjs prize24v3 --rollback BACKUP_PATH`. It
   checks for conflicts before restoring the affected records. Restore the old
   functions/rules and app build from the pre-migration revision. Reconcile any
   new-schema writes before using rollback after testing has resumed.

## Current deployment and smoke checks

The simplified schema was migrated to `prize24v3` in `asia-south1` on 2026-12-18.
All six identity/catalog/readiness callables are active with maintenance off,
the updated rules are released, and the new composite query checks passed. The
database contains the two migrated users (one active Owner and one active
Customer) and two scoped identity request records. The rollback backup is
`/private/tmp/p24-firestore-backup-20261218.json`. Retired records remain restricted
pending authorized cleanup. Unauthenticated POST requests to all six callables
return 401/UNAUTHENTICATED.

```sh
cd firebase/functions
node scripts/check-callables.cjs --include-catalog
```

If a real Google/Apple Firebase ID token is supplied locally through
`P24_SMOKE_ID_TOKEN`, the same script also checks authenticated readiness without
printing the token. Never paste tokens or credentials into chat or commit them.
Google sign-in was reported working on 2026-12-14 after the user added a signing
certificate fingerprint. Hosted Google is enabled. The iOS OAuth configuration
was refreshed on 2026-12-19 using the existing development app registration, and
the iOS build and login screen were verified. The Apple provider configuration
is absent. Authenticated app acceptance remains open.

## Hosted acceptance still required

1. Verify Apple sign-in on iOS using the native sign-in guide.
2. Re-run the deployed callable smoke checks, including authenticated readiness.
3. Sign in with the migrated Owner and Customer accounts. Verify their current
   roles and create a development shop through Phase 3 configuration UI.
4. On iOS hardware, scan Customer QR under that shop; verify Staff-only UI,
   preserved Customer data, rejection for a non-Owner and real-time final removal.
5. Verify hosted rules deny every direct write, other-user reads, audit reads and
   collection lists, while allowing only the signed-in user's own user get.
6. Confirm required audits and idempotency with a repeated request. Test a stale
   open Staff session after removal. Never substitute a mock result for this evidence.

Unit tests use a rollback-capable store double; they do not run Firebase emulators
or establish that hosted IAM, deployed rules or provider credentials work.

## Phase 3 configuration APIs (simplified schema deployed; authenticated acceptance pending)

Both new callables use the existing development parameters for `prize24v3`
(`1053587140868`), deployment `p24-development`, region `asia-south1`.

`catalogAction`: `{operation, data}`. Every mutation requires the current active
Owner, a caller-scoped `requestId`, and strict allowlisted fields. Updates require
`revision` from the current record (legacy trusted shop records use revision 0).
A stale revision returns `failed-precondition`; reload before editing. Unknown
transport outcomes must retry the exact payload/request ID before a new change.
Current Owner authority is checked even for reconciliation of completed requests.

| Operation | Data besides requestId |
| --- | --- |
| createShop / updateShop | name; update also shopId, revision |
| setShopLibrary | shopId, revision, libraryId (null disconnects) |
| createLibrary / updateLibrary | name, active; update also id, revision |
| createBucket / updateBucket | libraryId, name, active, independentAllocationEnabled; update also id, revision |
| createItem / updateItem | libraryId, bucketId, name, active; update also id, revision |
| createMilestone / updateMilestone | shopId, visits (positive safe integer); update also id, revision |

The bucket switch defaults false if omitted at creation and is explicit on edit.
Only Owner can set it. No per-milestone bucket subsets, stock values, role changes,
parent moves, deletion/archive, earned rewards or issuance fields are accepted.
Shop names are required. India-only operation uses fixed Asia/Kolkata and INR
server defaults, with no timezone/currency setup inputs (R-17). Lifecycle/archive
proposals remain unapproved. Owner can edit thresholds at any time (R-18), retaining
the stable milestone ID, prior versions, cumulative visits and earned reward terms.
An unearned threshold lowered below existing progress is due on the next eligible
visit: 7→2 at 5 visits targets visit 6. `nextMilestoneVisit` in `milestones.ts`
encodes `max(currentThreshold, creditedVisits + 1)` for unearned milestones and
null for an already-earned stable milestone. This API never resets visits or
immediately issues rewards. Phase 4 must use this helper with authoritative current
config/progress and the earned-identity guard in its check-in transaction. Milestone
deletion, quantities, stock and library settlement remain outside this approval.

`catalogDirectory`: `{section, cursor?, shopId?, libraryId?, bucketId?}`. Sections:
shops, libraries, buckets, items, milestones. Pages are limited to 50 and ordered
by document ID; use `nextCursor` until null (milestones display their threshold).
Supplying shopId for shops or libraryId for libraries retrieves that one record.
Owner can browse all configuration; Staff must supply a currently assigned shop.
For catalog descendants Staff must also supply that shop's linked library; parent
buckets are independently validated. Staff receives only operational fields,
never creator/permission-updater/audit metadata. Customers are denied. Page reads
recheck authorization and the connection after the query; singleton reads use a
single transaction. Neither endpoint trusts a client role or ID as authorization.

Physical paths:

- `shops/{shopId}` stores the shop name, linked `giftLibraryId`, status, fixed
  timezone/currency defaults, creator/updater metadata, revision and current
  `milestones` list. Stable milestone IDs and increasing revisions preserve history; the shop transaction
  enforces distinct thresholds and audits a full immutable version snapshot.
- `libraries/{libraryId}`, `buckets/{bucketId}`, `items/{itemId}` are root
  collections. Buckets have `libraryId` and `independentAllocationEnabled`; items
  have `libraryId` and `bucketId`. Parent references are protected from edits.
- `requests/catalog-{sha256(actorUid:requestId)}` and
  `requests/identity-{sha256(actorUid:requestId)}` store the caller, scope,
  fingerprint, result and timestamp in the same transaction as mutation/audit.

Audits: SHOP_CREATED/UPDATED, SHOP_GIFT_LIBRARY_CONNECTED/DISCONNECTED,
SHOP_MILESTONE_CREATED/UPDATED, GIFT_LIBRARY_CREATED/UPDATED, GIFT_BUCKET_CREATED/UPDATED,
GIFT_ITEM_CREATED/UPDATED, CATALOG_ACTION_REJECTED. Bucket events include old/new
permission and parent IDs; configuration edits include bounded before/after data.
Mandatory audit failure rolls back configuration and request result. Rejected
business actions commit a failure event only. No allocation/redemption records
or Customer histories are rewritten. Whole-library links automatically include
new definitions; they never establish shared physical inventory.

Rules deny direct catalog, audit and request reads/writes. The user's own
`users/{uid}` get is the sole client grant. The index configuration supports the
active Owner/Staff query and parent-filtered item pages. Rule source checks are
local verification; hosted evaluation follows the cutover.

Phase 4 must validate current shop configuration and R-18 milestone adjustment for check-ins. Phase 5 must
validate the current bucket flag, active hierarchy, linked library, actor and shop
assignment in each independent allocation transaction. The flag does not gate
milestone bucket selection; Owner milestone allocation and handover stay separate.
No allocation endpoint or Bucket Scanner is delivered by this configuration phase.

### Phase 3 hosted acceptance (still open)

The catalog functions and new rules are deployed. Unauthenticated denial on all
six callables has passed. Continue with a verified real Owner and assigned Staff
account:

1. Create/edit two shops; create/edit libraries, buckets and items. Link both shops
   to one complete library; a newly created item must appear in each without a
   per-shop gift association. Replace/disconnect one link without changing history.
2. Create/edit configured thresholds (for example change 7 to 2); repeat a
   threshold and retry a request. Verify stable ID, old/new versions and audits,
   unique current thresholds, preserved Customer visits/earned rewards and no
   immediate visits/entitlements/stock/allocations. Transactional next-visit earning
   requires Phase 4; pure policy tests are not hosted check-in acceptance.
3. Create a bucket with switch off, enable it on create/edit, then disable it.
   Inspect immutable before/after permission audits and timestamp/actor evidence.
4. Attempt every mutation as Staff/Customer. Attempt other-shop/foreign-parent
   browsing and a stale Staff session after unassignment/disconnection. All deny.
5. Verify direct Firestore get/list/write denial on catalog trees and audit/request
   records with authenticated Owner, Staff and Customer tokens; own user get works.
6. Verify two simultaneous Owner edits: one commits, the stale revision fails;
   an uncertain replay returns its original result with no second success audit.

Phase 2 Apple sign-in, authenticated role routing and physical iOS camera gates remain open.
Do not turn source/unit tests into hosted acceptance evidence.

## Phase 4 — check-ins and cumulative loyalty

The authenticated `checkInAction` callable supports `lookup` (resolve an active
Customer in the selected authorized shop) and `credit` (confirm bill and visit).
Both accept a scoped `requestId`, `shopId` and `customerUid`. Credit also accepts
`billNumber` and integer `billAmountMinor` (INR paise). R-20 requires a nonblank
edge-trimmed bill number, preserving case and leading zeros (maximum 128
characters), and a positive amount with up to two decimal places. R-21 rejects
a second same-day visit and leaves the distinct bill available for a later day.

The server derives the date in Asia/Kolkata and reads current role, assigned shop,
recipient, uniqueness records, progress, follow and embedded milestone terms
inside a transaction. SHA-256 hashes of JSON tuples key the daily visit
(shop, UID, date), bill (shop, normalized bill), progress/follow (shop, UID) and
entitlement (shop, UID, stable milestone ID). The transaction creates:

- `checkIns` and `billKeys`, including historical scanner attribution and bill data.
- `shopProgress`, incremented exactly once, and the first eligible `follows` record.
- `milestoneEntitlements` with immutable terms, actual achieved count, library at
  achievement and status `PENDING_OWNER_ALLOCATION`. The subsequent allocation
  workflow uses this entitlement. R-18 applies even if a threshold is lowered
  below the previous count.
- `requests` with the caller-scoped result and `audit` records
  (`CHECKIN_COMPLETED`, `MILESTONE_EARNED`, `FOLLOW_CREATED`). Rejections record
  `CHECKIN_REJECTED`, `CHECKIN_DUPLICATE_DAY` or `BILL_NUMBER_DUPLICATE` and a
  scoped rejection result where the caller/shop is authorized. Uncertain retries
  use the original request ID and payload, subject to current scanner authority.

The authenticated `loyaltyDirectory` callable exposes paged `progress` for the
signed-in Customer and `buckets` for a pending milestone in the authorized shop
(`shopId`, `entitlementId`). The latter reads all active buckets from the currently
connected active library, including buckets with independent allocation disabled.
The earned library reference is preserved for future library-change settlement.
Fetch failures or closing the success screen leave the entitlement durable.
The existing deny-by-default rules cover every new collection. A composite
index on `buckets(libraryId, active)` supports the milestone bucket page.

### Phase 4 hosted acceptance

Use the development project `prize24v3` / `asia-south1`. Deploy the two functions
and indexes from `firebase/`:

```bash
firebase deploy --project prize24v3 --only functions:p24:checkInAction,functions:p24:loyaltyDirectory,firestore:indexes --non-interactive
node functions/scripts/check-callables.cjs --include-catalog --include-checkins
```

With a real Owner, active Customer and assigned Staff on iOS:

1. Configure a shop with a library, active/inactive buckets and a first-visit
   milestone. Scan the Customer UID, enter a bill and confirm. Verify the visit
   total, milestone success and active bucket list; leave it pending.
2. Scan again at that shop the same day with a different bill. Verify rejection,
   audit and absence of the second bill key. Repeat the original bill with a
   different Customer. Verify duplicate-bill rejection.
3. Use the same bill at a different authorized shop; credit independently. A
   non-milestone receipt displays the visit total without gift buckets.
4. On the next India calendar day, credit again. Verify cumulative progress,
   one-time milestone entitlement and stable follower ID. Lower an unearned
   threshold behind the total; the next eligible visit earns it.
5. Lose connectivity during confirmation and retry the same request. Revoke
   Staff assignment and verify the scanner and in-flight results disappear.
   Check direct Firestore read/write denial and Customer-only own progress.
6. On the Customer account open **My visits & milestones** and verify the
   per-shop count, next eligible milestone, and earned pending reward.

Record actual hosted results in `docs/development-progress.md`. Local source
tests simulate concurrency and rollback; authenticated hosted tests and a
physical-camera test establish end-to-end acceptance.

## Phase 5 — gift allocation and redemption

R-22 allows unlimited gift definitions. R-23 requires one unit per independent
allocation and one allocation per Customer/item/shop/India calendar day.
R-24 preserves earned milestone entitlements when the library link changes and
uses the currently connected active library for the eventual allocation.

`giftAction` accepts `{operation, data}` with a `requestId` and `shopId` for each
operation:

- `lookupGift`: `bucketId`, `customerUid` (active Customer UID QR).
- `allocateIndependent`: `bucketId`, `itemId`, `customerUid`. The current bucket
  enablement and assignment authorize either Owner or assigned Staff.
- `prepareMilestone`: `entitlementId`, `bucketId`, `itemId`. Saves a Staff/Owner
  selection within the existing pending entitlement. The entitlement stays pending.
- `allocateMilestone`: `entitlementId`, `bucketId`, `itemId`. Owner confirms a
  single item while the entitlement is pending, even in a bucket with independent
  allocation disabled.
- `redeemGift`: `allocationId`. Owner confirms physical handover of a committed
  allocation. Catalog changes do not invalidate an already allocated item.

`allocations/{allocationId}` stores historical shop, hierarchy, item and earned
milestone snapshots, origin (`milestone` or `independent_bucket_scan`), quantity,
actors, lifecycle state, and server timestamps. Independent IDs hash shop,
Customer, item and India day. Milestone IDs derive from the entitlement ID.
Allocation, entitlement update, scoped request result and audit commit together.
Handover updates the same allocation to `REDEEMED` and adds a separate audit.
The entitlement retains its allocation reference. No inventory collection is used.

`giftDirectory` accepts `section` and optional `cursor` (50 records per page):

- `giftShops`: Owner-only, `libraryId`, `bucketId`, returns linked active shops.
- `giftItems`: Owner/assigned Staff, `shopId`, `bucketId` and either
  `entitlementId` or `customerUid`. Active items and independent daily-limit status.
- `giftPending` and `giftHandovers`: Owner-only, `shopId`.
- `myPendingGifts`, `myAvailableGifts`, `myRedeemedGifts`: current Customer's own
  records only. The `users` grant and default-deny business collection rules
  protect these collections, including writes.

Audits include `MILESTONE_GIFT_SELECTION_PREPARED`, `MILESTONE_GIFT_ALLOCATED`,
`BUCKET_GIFT_ALLOCATED`, `GIFT_REDEEMED`, `GIFT_ALLOCATION_FAILED` and
`GIFT_REDEMPTION_REJECTED`. Failed transactions preserve the prior state.

### Phase 5 hosted acceptance

Deploy from `firebase/` to the configured development project:

```sh
firebase deploy --project prize24v3 --only functions:p24:giftAction,functions:p24:giftDirectory,firestore:indexes --non-interactive
node functions/scripts/check-callables.cjs --include-catalog --include-checkins --include-gifts
```

Verify with real signed-in Owner, assigned Staff and Customer accounts on iOS:

1. Earn a milestone using the shop check-in. As Staff, select an active bucket
   and prepare an item. Verify the Customer sees a pending reward and no allocation.
2. As Owner, open the shop's **Shop rewards**, select the pending entitlement,
   confirm an item and verify the Customer sees it in Allocated. Try a second
   confirmation (including after a library change). Verify one allocation.
3. Enable a bucket, then open its **Bucket Scanner** as Owner or assigned Staff.
   Scan the Customer QR, select/confirm an item. Verify one independent allocated
   gift with no new visit, bill, follow or milestone. A second same-day allocation
   of the same item at the same shop must be rejected. A different item/shop or
   the next India day can be eligible.
4. Disable the bucket or revoke Staff assignment during a scan. Confirm that the
   pending commit is rejected; previously allocated items remain valid.
5. As Owner confirm physical handover from **Shop rewards**. Verify the Customer
   moves from Allocated to Redeemed with the original item details, with one
   separate redemption audit. Repeat the handover to check duplicate rejection.
6. Disconnect/change the library with a pending milestone. Verify the original
   earned terms persist and the picker uses the newly connected active library.
7. Verify own Customer history access, promotion hiding/restoration, direct
   Firestore denial and same-request retries on connectivity loss.

Record authenticated and physical-camera acceptance in `docs/development-progress.md`.

## Phase 6 — followers, messaging and audit

R-25 reactivates the existing follower relationship on a later eligible
check-in. `unfollow` preserves loyalty, reward and first-follow history.
The Customer's marketing preference defaults off. `setMarketingPreference`
controls eligibility separately from following. Staff and Owner roles pause
Customer delivery across installations, and returning Customers restore
eligible active follows (R-26/R-27).

`followerAction` accepts `{operation, data}`. `unfollow` takes `shopId` and
`requestId`. `setMarketingPreference` takes `enabled` and `requestId`.
`registerInstallation` takes a private random `installationId`, `registrationId`
and `platform`. `deactivateInstallation` takes the same installation ID and
can detach a previous account binding. The app stores the installation ID in
its device-bound secure storage namespace and binds tokens only after the
Customer preference and OS permission allow delivery. Role or preference
changes suspend same-account subscriptions while preserving the installation.

`followerDirectory` pages `following` for the current Customer and `followers`
and `broadcasts` for the Owner's selected `shopId`. Follower counts are taken
from Firestore and count relationships once across devices. Its
`announcementEligibility` lookup verifies the Customer, preference, active
follow and shop/broadcast association before returning the full announcement.

One topic per shop uses `shop_<shopId>` within the development Firebase project.
`reconcileTopics` runs every minute, processing up to 25 active token records per
invocation with a durable cursor. The `topicSync` record holds the known topic
set and pending provider intent. It rechecks current authority, follow and
installation binding for each change and reconciles uncertain topic operations
on the next pass. Rotated or provider-invalid token values are retired after
cleanup. Delivery can lag follower state and changes can race with FCM fanout.
Only public announcements belong on these topics.

`sendBroadcast` takes `shopId`, `requestId`, `title` and `body`. The current
Owner can submit ten broadcasts per shop/India day, including attempts that
later fail. The server commits intent, quota and submission audit before the
FCM call. It records the provider outcome separately. A replay reads the
original status. An interrupted or uncertain send becomes `unknown` and is
never resent automatically. Long or multibyte text has a bounded push preview,
with full content available on tap after current eligibility is verified.

`auditDirectory` accepts optional `from`/`to` epoch milliseconds, `shopId`,
`actorUid`, `event` and compound `cursor`. `from` is inclusive and `to` is
exclusive. The Owner can combine all filters. Pages have up to 50 allowlisted
rows, newest first, with a document ID tiebreaker. `auditExport` accepts the same
filters without the cursor plus `requestId`. CSV timestamps are UTC ISO-8601,
bill amounts are integer paise and formula-like cells are escaped. Exports are
limited to 1,000 events and 2 MB. The service records the filtered export or
limit rejection in the immutable audit. The app presents the resulting CSV in
the system share sheet. The server stores neither a CSV file nor device tokens
in audit/export records. Existing Firestore default-deny rules cover all
Phase 6 collections.

### Phase 6 hosted acceptance

```sh
firebase deploy --project prize24v3 --only functions:p24:identitySession,functions:p24:checkInAction,functions:p24:followerAction,functions:p24:followerDirectory,functions:p24:auditDirectory,functions:p24:auditExport,functions:p24:reconcileTopics,firestore:indexes --non-interactive
node functions/scripts/check-callables.cjs --include-catalog --include-checkins --include-gifts --include-messaging
```

Verify the Firebase Cloud Messaging API is enabled. The Functions runtime
service account needs `cloudmessaging.messages.create` and the topic subscription
create/delete permissions. Configure Push Notifications for the Apple App ID
and upload the development APNs authentication key in Firebase Cloud Messaging
settings. Use the native development setup in the
[app Firebase guide](../flutter/apps/p24/firebase/README.md). See the
[FCM Admin topic guide](https://firebase.google.com/docs/cloud-messaging/manage-topic-subscriptions)
and [Flutter FCM setup](https://firebase.google.com/docs/cloud-messaging/flutter/get-started).

1. With real development accounts, credit a first eligible visit, verify
   Customer Following and the Owner's unique follower count, then unfollow.
   A rejected visit leaves the follow inactive. A later eligible visit restores it.
2. On a physical iPhone, enable **Shop announcements**, allow OS permission and
   confirm the installation reconciles to its shop's topic. Verify denied OS
   permission leaves Following intact. Check opt-out and logout, token rotation,
   account switching, Staff promotion and restoration with a second installation.
3. As Owner on a test shop, confirm a public test broadcast and verify it reaches
   eligible devices. Confirm the full message opens after tapping the preview.
   Verify separate provider outcome and quota audits. Do not send acceptance
   broadcasts to a shop with real marketing recipients.
4. As Owner, filter Audit logs by date, shop, actor and event, inspect event details
   and export. Confirm CSV matches the filter, retains exact paise, safely encodes
   a formula-like value and appears as an export audit. Verify Staff and Customer
   direct authorization denial and Firestore rule denial.

Record actual acceptance and device evidence in `docs/development-progress.md`.
