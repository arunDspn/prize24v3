# P24 development backend

Only `prize24v3` (project number `1053587140868`) / deployment
`p24-development` is configured. Functions and the default Native Firestore
database use `asia-south1`; public parameters live in `functions/.env.prize24v3`. No emulator,
production configuration or service-account keys are included.

From the repository root:

```sh
make backend-install
make backend-check
cd firebase
firebase deploy --project prize24v3 --only functions:p24,firestore:rules --non-interactive
```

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
  paged shops/memberships; Staff receives only the assigned shop names/status.
  Customer cannot use this endpoint. Pages contain at most 50 records, with
  `nextCursor` for each independently requested section.
- `readiness`: authenticated connection check; grants no business authority.

Protected collections: `deployment/current` (single Owner UID/deployment),
`access/{uid}` (effective role/status/shop IDs/revision), `profiles/{uid}`
(Customer data), `memberships/{uid}` (current/last membership period),
`requests/{hash}` (caller/request fingerprint and committed result), and
`audit/{eventId}` (immutable server event envelope). Shop records are consumed
from `shops/{id}`; shop creation/configuration is provided by the Phase 3 catalog APIs below. Every shop must have the current
`deploymentId`; an archived shop cannot receive a new assignment.

Only `access/{ownUid}` has a direct client **get** rule, for live role refresh.
All client writes, collection lists, audit/profile/other business reads and
Storage access are denied. Callables read authoritative role/deployment and
membership inside mutation transactions; cached claims are not role grants.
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
promotion. Unknown/inactive/foreign UID, wrong deployment/shop and non-Owner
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

First enable Firebase Authentication and Google/Apple providers and complete a
real sign-in in the app. An operator must independently verify the intended Owner
and business before running this script with IAM-backed Application Default
Credentials. The Firebase CLI login alone does not provide ADC to Admin SDKs.
Never put a service-account key in Git or send it through chat.

```sh
cd firebase/functions
npm run build
node scripts/provision-owner.cjs prize24v3 p24-development OWNER_UID OPERATOR_REFERENCE 'Verified initial Owner' UNIQUE_REQUEST_ID
```

The script verifies an enabled Google/Apple Auth identity, requires an existing
Customer profile, and atomically grants the sole Owner with audits. Concurrent
attempts cannot produce two Owners. Repeating the existing grant has no extra
effect; replacing an Owner is refused. Recovery/transfer policy remains P-23.
The operator/reason are audit evidence, not a substitute for external verification.

## Current deployment and smoke checks

All four Functions and the restrictive Firestore rules are deployed to
`prize24v3` in `asia-south1`. An unauthenticated POST to every callable returns
401/UNAUTHENTICATED. A seven-day cleanup policy covers only generated container
images in the development `gcf-artifacts` repository; audit/data retention is unchanged.

```sh
cd firebase/functions
node scripts/check-callables.cjs
```

If a real Google/Apple Firebase ID token is supplied locally through
`P24_SMOKE_ID_TOKEN`, the same script also checks authenticated readiness without
printing the token. Never paste tokens or credentials into chat or commit them.
Latest provider inspection still returned `CONFIGURATION_NOT_FOUND`; real sign-in
and Owner/Staff acceptance have not run. The following gates remain.

## Hosted acceptance still required

1. Initialize Firebase Authentication in `prize24v3` and enable Google/Apple.
2. Complete native OAuth/client setup per the root README and Flutter Firebase guide.
3. Re-run the deployed callable smoke checks, including authenticated readiness.
4. Sign in two real test accounts, resolve both Customers, provision the verified
   Owner UID, and use a trusted development shop record (Phase 3 supplies shop UI).
5. On iOS hardware, scan Customer QR under that shop; verify Staff-only UI,
   preserved Customer data, rejection for a non-Owner and real-time final removal.
6. Verify hosted rules deny every direct write, other-user reads, audit reads and
   collection lists, while allowing only the signed-in user's own access get.
7. Confirm required audits and idempotency with a repeated request. Test a stale
   open Staff session after removal. Never substitute a mock result for this evidence.

Unit tests use a rollback-capable store double; they do not run Firebase emulators
or establish that hosted IAM, deployed rules or provider credentials work.

## Phase 3 configuration APIs (source implementation; deployment pending)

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

- `shops/{shopId}`: deploymentId, name, giftLibraryId (null initially), internal
  active status, fixed timezone/currency, creator/updater server timestamps/UIDs, revision.
- `shops/{shopId}/milestones/{milestoneId}`: stable ID independent of threshold,
  deploymentId, shopId, visits, adjustmentPolicy, effectiveAt, creator/updater
  timestamps/UIDs, revision. `versions/{revision}` stores immutable terms; parent
  `milestoneThresholds/visits-{threshold}` guards unique current thresholds within
  the shop. Editing releases the old threshold guard and claims the new one in
  the same transaction. Replay returns its original result without rewinding terms.
- `libraries/{libraryId}/buckets/{bucketId}/items/{itemId}`: hierarchy of central
  definitions, each with deploymentId, name, active, timestamps/UIDs, revision.
  Buckets include independentAllocationEnabled, permissionUpdatedBy/At. Items
  retain both parent IDs. IDs cannot move between parents through the API.
- `catalogRequests/{sha256(actorUid:requestId)}`: deployment, caller, canonical
  fingerprint, result and server timestamp; same transaction as mutation/audit.

Audits: SHOP_CREATED/UPDATED, SHOP_GIFT_LIBRARY_CONNECTED/DISCONNECTED,
SHOP_MILESTONE_CREATED/UPDATED, GIFT_LIBRARY_CREATED/UPDATED, GIFT_BUCKET_CREATED/UPDATED,
GIFT_ITEM_CREATED/UPDATED, CATALOG_ACTION_REJECTED. Bucket events include old/new
permission and parent IDs; configuration edits include bounded before/after data.
Mandatory audit failure rolls back configuration and request result. Rejected
business actions commit a failure event only. No allocation/redemption records
or Customer histories are rewritten. Whole-library links automatically include
new definitions; they never establish shared physical inventory.

Rules explicitly deny direct access to shops and all descendants, libraries and
all descendants, and catalog request records. The only direct client grant is
still the user's own access-document get. No new indexes are needed: all catalog
queries are parent-collection document-ID pages. Rule source regression tests do
not replace hosted rules compilation/evaluation.

Phase 4 must validate current shop configuration and R-18 milestone adjustment for check-ins. Phase 5 must
validate the current bucket flag, active hierarchy, linked library, actor and shop
assignment in each independent allocation transaction. The flag does not gate
milestone bucket selection; Owner milestone allocation and handover stay separate.
No allocation endpoint or Bucket Scanner is delivered by this configuration phase.

### Phase 3 hosted acceptance (still open)

After deploying the two catalog Functions and rules to the configured development
project, run `node functions/scripts/check-callables.cjs --include-catalog` from
`firebase/` to check unauthenticated denial on all six callables. The flag is
opt-in while the two new endpoints remain undeployed. Then use a verified real
Owner and a real assigned Staff account:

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
   records with authenticated Owner, Staff and Customer tokens; own access get works.
6. Verify two simultaneous Owner edits: one commits, the stale revision fails;
   an uncertain replay returns its original result with no second success audit.

Phase 2 Google/Apple, trusted Owner and physical iOS camera gates remain open.
Do not turn source/unit tests into hosted acceptance evidence.
