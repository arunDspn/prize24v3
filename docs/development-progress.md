# Development progress

## Agreed implementation baseline

- One root repository with `flutter/`, `firebase/`, and the existing requirements in `docs/`.
- Android/iOS; Archipelago conventions; BLoC; basic Material 3 shared UI.
- Local native builds/runs are iOS only, per user instruction. Maintain Android setup without running Android builds, emulators, or device tests on this machine.
- One source codebase, client-specific app builds, and separate Firebase projects per client/environment.
- Hosted Firebase development only; no Firebase emulator configuration or offline action queue. iOS simulators are allowed.
- Resolve proposed product defaults at their owning phase, then update FRDs and the knowledge base.

## Phase 1 — foundation complete (iOS verified locally)

Implemented:

- Installed Archipelago CLI 2.27.0 and confirmed compatible installed Flutter/Dart versions.
- Generated the actual Archipelago workspace (CLI 2.27.0, scaffold 5.11.2), including Android/iOS flavors and the Material 3 UI kit.
- Bootstrapped 49 packages; kept Archipelago's feature registration, DI, dependency barrels, and generated records.
- Added TypeScript Functions scaffold and authenticated, versioned readiness callable.
- Added deny-all initial Firestore/Storage rules and empty index configuration.
- Added root setup/check commands and backend/Flutter CI. Original publishing recipes are inactive until Phase 7.
- Registered Android/iOS development apps `com.prize24.p24.dev` in `p24-v3` and generated FlutterFire configuration.
- Created the default Native Firestore development database in `asia-south1`; Functions uses the same region.
- Added client/environment mapping validation and runtime protection against using development Firebase from unconfigured flavors.

Deferred checks and subsequent work:

1. Android native verification runs on another machine/CI, per user instruction.
2. Remote GitHub CI execution follows pushing this repository; equivalent checks passed locally.

Development Functions/rules deployment and authenticated callable verification accompany real sign-in in Phase 2.

No production resources or store releases have been configured.

## Generation recovery and verification

Archipelago's concurrent template requests timed out repeatedly. A temporary copy
of CLI 2.27.0 staged sub-templates sequentially, preserving authentication,
licensing, signature checks, and template contents. Generation then succeeded
in a fresh temporary directory; the successful workspace was copied here. The
application does not depend on the temporary CLI copy.

- Backend TypeScript checks and both readiness tests pass; installed dependency audit reports zero vulnerabilities.
- Client/native/Firebase mapping check and three negative/positive mapping tests pass.
- Dart workspace analysis passes with zero errors/warnings and ten informational diagnostics in generated code.
- All 745 tests across 22 non-golden Flutter package suites pass, including the app's deployment-isolation tests.
- The interrupted Android build command did not start: no build log or Android/Gradle build process exists. No further Android execution is permitted locally.
- iOS development simulator build passes: `Runner.app` built successfully. Compilation and simulator execution are kept sequential to reduce RAM use.
- iOS simulator launch passes on iPhone 17e (iOS 27.0): the starter sign-in screen renders after the awaited Firebase initialization. Screenshot captured at `/private/tmp/p24-ios-smoke.png`.
- Simulator is shut down after verification to release RAM. Use `make ios-build` and `make ios-run IOS_DEVICE=YOUR_IOS_DEVICE_ID` for subsequent local checks.

## Phase 2 — identity and shop-scoped Staff QR (implementation; hosted acceptance pending)

User decision R-16 supersedes invitation onboarding: person signs in as Customer,
shows Firebase UID QR, and Owner scans through **Add as Staff Scanner under each
shop** to activate Staff for that shop. No email sender, invitation domain,
expiry, token or separate invite acceptance is required. FRD-01/04/05/07/08, the
knowledge base and decision register reflect this decision; other product
proposals remain unapproved.

Development project changed by user on 2026-12-04 to `prize24v3`, project number
`1053587140868`. Android/iOS development apps were registered there and native
service files/Dart options regenerated using FlutterFire. Backend alias, scoped
parameters, Owner tool, tests, instructions and client manifest now use the new
project. `p24-v3` references in Phase 1 and earlier deployment evidence are history.

Implemented:

- Firebase Google/Apple sign-in entry points replace active sample email/password
  routes. Firebase owns credentials; no provider tokens are stored by business code.
- Server-resolved role/deployment/status, live protected access-document watching,
  online refresh at resume, fail-closed UI and suppression of late session results.
- Ordinary Customer registration, own profile/UID QR and optional contact phone
  explicitly labeled unverified; no client-writable authorization/profile records.
- Owner-only shop Add as Staff Scanner, duplicate-frame suppression, stable
  request IDs for uncertain retries, Staff assignment management and removal.
- Atomic Staff role/membership/shop assignment plus immutable audits; partial
  unassignment retains Staff, final removal restores Customer without changing UID
  or rewriting profile, visits, rewards or follows.
- Trusted initial Owner script using IAM/ADC and a pre-existing Google/Apple
  Customer. Singleton Owner invariant is transactional; replacement is refused.
- Paged Owner directory, minimal assigned-shop directory for Staff, current backend
  authority on each operation and strict profile-field allowlisting.
- Android camera declaration and shared provider source maintained; no Android
  build/emulator/device execution. iOS camera permission, Apple entitlements and
  flavor-derived Google client/URL configuration are maintained.
- Backend schemas, audit vocabulary, setup and hosted acceptance runbook in
  `firebase/README.md`; native provider setup in the app Firebase guide.

Verification evidence:

- All 94 tests across affected Flutter packages pass: 43 auth, 13 home and 38 host.
  Includes role revocation/late response/sign-out, exact UID QR rendering,
  Customer→Staff→Customer hiding/restoration, automatic dashboard routing from an
  open Customer QR, and scanner retry/frame suppression.
- All 14 backend tests pass, including concurrent sole-Owner provisioning,
  invalid/foreign/unauthorized Staff QR, preserved Customer records, idempotency,
  partial/final removal, rollback on mandatory audit failure, and current-role
  revalidation even for replay of a completed request.
- Five client/native/Firebase mapping tests pass, including project-number isolation
  and required explicit Firestore region;
  development mapping is valid for `prize24v3` / `1053587140868`.
- iOS auth plist configuration is repeatable and preserves other URL schemes;
  native plist/project validation passes. An app-owned phase survives FlutterFire
  regeneration and reads the selected flavor source service file.
- Development iOS simulator build passes after the project switch. The built app's
  service plist was verified as `prize24v3` / `1053587140868`; simulator launch
  renders the Google/Apple sign-in screen. Screenshot: `/private/tmp/p24-phase2-ios-smoke.png`.
- Firestore default Native database exists in `prize24v3` / `asia-south1`.
  The initial rules deployment auto-created an empty `nam5` database; after an
  emptiness check and explicit user approval it was deleted/recreated in the
  planned region. Config now requires an explicit region to prevent recurrence.
- All four Node.js 22 Functions are deployed in `asia-south1`: `readiness`,
  `identitySession`, `identityAction` and `identityDirectory`. The final
  `identityAction` update includes role checks before request reconciliation.
  A seven-day cleanup policy applies only to generated Functions container images
  in the development `gcf-artifacts` repository, not to business data or audits.
- Hosted smoke checks confirm all four callables return 401/UNAUTHENTICATED without
  credentials. `firebase/functions/scripts/check-callables.cjs` supports a real
  sign-in token through a local environment variable for authenticated readiness.
- Firestore rules compiled/released to `prize24v3` after recreation: own
  access-document get only, no client writes or collection listing; remaining
  business access denied. Hosted authenticated acceptance requires real sign-in.

The user reported successful Google sign-in in `prize24v3` on 2026-12-14 after
adding a signing certificate fingerprint. Customer session creation and Apple
sign-in still need recorded acceptance evidence.

Remaining acceptance:

1. Confirm authenticated readiness and the Customer session, then provision the
   verified development Owner UID through the trusted operator script.
2. With a development shop and a second Customer account, verify a physical iOS
   Staff QR scan, live revocation, Customer history preservation, duplicate
   requests and direct rules denial.
3. Verify Apple sign-in on iOS. Android native verification remains external.

- Final workspace analysis has zero errors/warnings and 12 informational
  diagnostics. Archipelago DI/test-prerequisite checks pass.
- Final simulator smoke uses the built `prize24v3` app; iPhone 17e is shut down
  after verification to release memory.

Phase 2 is not complete until its hosted/provider/camera acceptance is recorded.
No production resource, store release or approved privacy/Owner-transfer workflow
has been configured.

## Phase 3 — shops and reward configuration (implementation; hosted acceptance pending)

Implementation tasks (2026-12-08):

1. **Shops and whole-library links:** Owner create/rename and detail UI, whole-library
   selection/replacement/disconnection, selected-shop Staff onboarding entry and
   shop-specific read-only Staff view. New shops have no implicit library link.
   Current shop IDs and all Customer histories survive configuration edits.
2. **Reward catalog hierarchy:** Owner create/edit libraries, buckets and items,
   active catalog flags, immutable parent IDs, document-ID paging and shop-connected
   Staff browsing. Shared libraries expose new item definitions to every linked
   shop; no per-shop item association or shared physical inventory is introduced.
3. **Configured visit milestones:** Owner creates/edits positive integral thresholds per
   shop at any time, with stable IDs independent of thresholds, immutable version
   snapshots, unique current-threshold guards and read-only Staff viewing. No hardcoded milestone cycle, bucket restriction,
   check-in, immediate entitlement or reward allocation is generated here. The
   tested next-visit target contract handles lowering 7→2 at 5 visits as target 6
   without resetting cumulative progress or reissuing an already-earned milestone.
4. **Bucket allocation controls:** Owner explicitly enables/disables independent
   allocation on create/edit; omitted permission defaults false. Audits retain
   previous/new permission, actor, server timestamp and library/bucket context.
   Staff cannot alter the switch. It does not filter milestone bucket selection
   or change the separate Owner milestone/handover requirements.
5. **Authorization/rules/reliability:** new `catalogAction`/`catalogDirectory`
   callables use current deployment/role/membership, parent validation, bounded
   pages and post-query revocation rechecks. Mutations use transactional audits,
   caller request fingerprints and optimistic revisions; uncertain UI submissions
   retain the request ID and block another change until reconciled. Privileged
   data clears on authority loss, including late responses. Explicit recursive
   catalog/shops/request deny rules retain the own-access-get-only client model.

Requirements decisions and scope:

- Confirmed baseline R-05/R-06/R-09/R-14/R-15/R-16, plus user decisions R-17/R-18; FRD-01 SHOP-FR-001…007,
  FRD-03 GFT-FR-001…004/020…024, FRD-02 STR-FR-007/008 configuration and FRD-07
  configuration/immutable audit requirements. Source tests are not hosted AC passes.
- User decision 2026-12-08: India only, no timezone/currency setup inputs; use
  fixed Asia/Kolkata and INR (R-17). Owner may edit milestones at any time (R-18).
  When an unearned lowered threshold is behind existing progress, the next eligible
  visit qualifies: 7→2 at 5 visits targets 6. Stable milestone IDs, cumulative visits
  and earned reward snapshots remain intact; no recurring/modulo cycle is added.
  FRD-01/02/03/04/07, the knowledge base and decision register record the amendment.
  Shop lifecycle/archive, milestone deletion/quantities and inventory proposals
  remain unapproved. Phase 4 must apply the adjustment in its transaction.
- Catalog active flags follow the confirmed eligible-active-definition model;
  no shop lifecycle controls, destructive deletion, stock/reservation/expiry,
  scanner issuance or reward settlement policies are silently approved.
- Phase 4 owns check-ins/cumulative progress/pending entitlements. Phase 5 owns
  Bucket Scanner/allocation/inventory/handover. Its transaction must re-read the
  current bucket switch and assignment at allocation commit; no Phase 3 test claims
  that a future allocation endpoint is verified.
- Staff onboarding remains an existing Customer Firebase UID QR scanned by the
  Owner under the selected shop. Phase 2 remaining acceptance stays open below.

Verification evidence:

- Backend TypeScript build and all 33 tests pass (14 existing identity/readiness,
  15 catalog service tests, three milestone target-policy tests and one rules
  source-contract regression). Includes
  multi-shop whole-library updates, cross-parent/deployment denial, Staff/Customer
  mutation denial, permission audits, post-query revocation/disconnection,
  duplicate requests, concurrent edits and rollback on audit failure. Store
  doubles enforce Firestore read-before-write ordering and transactional rollback;
  no Firebase emulators were started. Rules test checks source grants only, not
  hosted rule evaluation or compilation.
- Full workspace analysis passes with zero errors/warnings and the same 12
  informational diagnostics recorded after Phase 2. Full `melos run build`
  regeneration and DI/test-prerequisite manifest checks pass; generated files
  and Archipelago marker records were not edited by hand.
- All 108 tests across the affected Flutter packages pass: 43 auth, 27 home
  (including 14 new catalog unit/widget tests), and 38 host. New tests exercise
  bucket create/edit opt-in, milestone create/edit with stable identity, Staff/Customer direct
  routes, authority loss, late results, optimistic edits, request reconciliation
  and repeat-submit suppression. Existing UID QR/role routing regressions pass.
- Five client/native/Firebase mapping tests pass; validator confirms `prize24v3`
  / `1053587140868`, Functions/Firestore `asia-south1`. Android shared source and
  native configuration remain maintained; no local Android execution.

- Final development iOS simulator build passes after the milestone edit update:
  `flutter build ios --simulator --debug --no-pub --flavor development -t
  lib/main_development.dart` builds `Runner.app` (Xcode 109.0 seconds). The built
  service plist is verified as `prize24v3` / `1053587140868` /
  `com.prize24.p24.dev`. No new authenticated native flow or physical camera
  acceptance is claimed; those remain gated on real providers/accounts.

Remaining verification and release gates:

1. Catalog callables, indexes and updated rules were deployed during the hosted
   cutover recorded below.
2. With real Google/Apple Customer, verified Owner and assigned Staff accounts,
   execute the Phase 3 hosted runbook in `firebase/README.md`: create/edit/link
   hierarchy, multiple-shop visibility, threshold duplication/retry, bucket switch
   audits, stale editor/revoked Staff denial and authenticated direct rules denial.
3. Complete the remaining Phase 2 acceptance checks above. Android native
   validation remains external.

Phase 3 is not marked complete until deployment and authenticated acceptance are
recorded. No production resources, release, account grant or stock policy changed.

## Firestore simplification — approved 2026-12-18

The user approved the [migration plan](firestore-migration-plan.md) before Phase 4.
The source now uses one `users/{uid}` document for profile, role and Staff shop
assignments. A trusted administrator can change only `role` to `owner` in a
migrated deployment. The backend checks that one active Owner exists. The catalog
uses flat libraries, buckets and items, embedded current shop milestones,
immutable audit snapshots and shared scoped request records.

The Admin SDK migration tool provides dry-run, checked apply, a private backup
and conflict-checked rollback. The maintenance parameter closes business callables
during cutover. Source tests cover legacy document consolidation, preserved IDs
and audit versions, request replay and resume after partial writes. The detailed
hosted sequence is in the [backend runbook](../firebase/README.md#firestore-schema-migration).

All 38 backend tests and the affected Flutter auth, home and host suites pass
locally. Workspace analysis has zero errors/warnings and 12 informational
diagnostics. The development mapping check and development iOS simulator build
pass (Xcode 210.6 seconds). The subsequent hosted cutover is recorded below.

### Hosted cutover — 2026-12-18/19

- Dry run of `prize24v3` found two legacy accounts, two request records and
  four audit records. The legacy deployment ID had surrounding whitespace;
  the intended Owner UID and both legacy user deployment IDs were verified.
  The migration accepts that formatting difference in the retired config only.
- Deployed all six Node.js 22 callables in maintenance mode and the updated
  Firestore indexes. Migrated four documents and verified a clean repeat check.
  Private rollback backup: `/private/tmp/p24-firestore-backup-20261218.json`.
- Deployed the `users/{uid}` rules and resumed all six callables with
  `P24_MAINTENANCE=false`. Hosted composite queries passed. The new `users`
  collection has one active Owner (the previously supplied UID) and one active
  Customer. Both legacy request results were migrated. Legacy documents remain
  available for rollback and later explicitly approved cleanup.
- Hosted unauthenticated callable smoke checks passed for all six endpoints.
  Authenticated readiness, actual app role routing and catalog/Staff acceptance
  require real sign-in and camera testing. Apple sign-in remains open.
- FlutterFire refreshed development iOS and Android public options using the
  existing app registrations. The iOS OAuth client and reversed scheme are now
  present. Development mapping validation passed. Hosted provider inspection
  confirmed Google enabled and Apple provider configuration absent (HTTP 404).
- The iOS development simulator rebuilt successfully with refreshed OAuth options
  (Xcode 114.4 seconds); the built plist's project, Google client and URL scheme
  match. The app launched on iPhone 17e, and the debug UI tree verified its
  Google sign-in control. The Google sign-in flow was initiated for real Owner
  account acceptance.

## Phase 4 — Customer check-ins, visit counting and milestone rewards (implementation; hosted acceptance pending)

User confirmed R-20/P-06 and R-21/P-07 on 2026-12-21. Require a nonblank
edge-trimmed, case-preserving bill number with leading zeros retained and a
positive INR amount with up to two decimal places. Reject and audit a second
distinct bill for the same customer/shop/India calendar day, leaving its bill
number available for a later eligible visit. The decision register, FRD-02,
FRD-07 and knowledge base reflect the approvals.

Implemented:

- Owner/assigned Staff shop check-in entry, Customer UID QR lookup, INR bill
  form, current shop/customer authority checks, duplicate-frame and repeat-submit
  suppression, explicit duplicate messages and same-request reconciliation.
- Atomic shop/day and shop/bill uniqueness, credited check-in with historical
  scanner/role attribution, cumulative per-shop progress, first eligible follow,
  earned milestone entitlements and audit/request results. Server time defines
  the India calendar day. Library availability does not gate visit credit.
- Current stable milestone identities and revision snapshots are evaluated in the
  check-in transaction. R-18 lowers an already-passed unearned threshold to the
  next eligible visit, preserves earlier earned terms and never reissues them.
- Ordinary success displays the visit count. Newly earned milestones display the
  pending reward and active buckets from the connected library using a protected
  paged read. The durable entitlement is consumed by Phase 5 item selection,
  Owner allocation and handover. Allocation/inventory policies retain their
  existing review gates.
- Customer dashboard entry **My visits & milestones** opens paged own shop
  progress, next target and earned/pending milestone summaries. Staff promotion
  and other authorization changes hide Customer/privileged data and suppress late
  results. Existing Firestore rules deny direct business data access.

Verification:

- All 45 backend tests pass, including seven Phase 4 tests for concurrency,
  Asia/Kolkata midnight, shop isolation, R-18 edits, unfollow preservation,
  idempotency, current authorization and rollback on audit failure.
- All 36 Home and 38 host Flutter tests pass, including nine Phase 4 regression
  cases. Workspace analysis passes with no errors or warnings. Development
  client/Firebase mapping validation passes.
- Deployed `checkInAction` and `loyaltyDirectory` to `prize24v3` in
  `asia-south1` (Node.js 22), with the new bucket index. Firebase CLI lists the
  deployed index. A direct hosted query could not be run because Application
  Default Credentials were unavailable. Hosted unauthenticated smoke tests pass
  for all eight callable endpoints. Authenticated visit,
  milestone, rules and physical-camera acceptance still require real Customer,
  Owner and assigned Staff sign-in. Follow the Phase 4 runbook in
  [firebase/README.md](../firebase/README.md#phase-4-hosted-acceptance).
- Development iOS simulator build passes (Xcode 110.6 seconds). Built
  `Runner.app` verified as `com.prize24.p24.dev`, Firebase project
  `prize24v3` / `1053587140868`. Android source is maintained through the shared
  app; local execution is iOS only.

## Phase 5 — Gift allocation and redemption (implementation; hosted acceptance pending)

User confirmed R-22/R-23/R-24 on 2026-12-21. Gift definitions have unlimited
availability, independent gifts are one unit per request and at most one per
Customer/item/shop/India calendar day, and pending milestone entitlements use
the currently connected active library while preserving earned terms. One
item per earned entitlement is the Phase 5 implementation. Quantity expansion,
corrections, cancellation and expiry retain their review gates.

Implemented:

- Check-in milestone success links each earned entitlement to eligible gift
  buckets and items. Assigned Staff can prepare an item for later Owner
  confirmation. The Owner's shop reward queue lists pending entitlements and
  prepared selections; confirmation creates a single durable allocation.
- Owner library/bucket scanner selects a linked active shop, and Staff enters
  through the assigned shop's connected library. Both scan a Customer UID,
  select an enabled bucket item and explicitly allocate one gift. The server
  enforces the independent daily limit and current assignment, active hierarchy
  and permission switch. This flow creates no visit, bill, follow or milestone.
- Customer **My gifts** has separately paged pending, allocated and redeemed
  views showing both origins and item snapshots. Owner **Shop rewards** has
  pending allocation and handover views. Current-role and authorization checks
  clear sensitive data and suppress late responses; uncertain confirmations
  reconcile the same request ID.
- Owner-only handover changes the allocation lifecycle to `REDEEMED` and records
  its own immutable audit. Current catalog edits and bucket disables do not
  invalidate earlier allocations. Independent and milestone uniqueness guards,
  request records and audits are transactional. All business collections remain
  protected by the default-deny Firestore rules.

Verification:

- All 51 backend tests pass, including six Phase 5 regression tests for concurrent
  duplicate independent/milestone allocation and handover, Staff/Customer
  authorization, library replacement, role and permission changes, protected
  history and mandatory audit rollback. No emulator was used.
- Full Flutter code generation passes. All 40 Home and 38 host tests pass,
  including four additional reward regressions for retry, revocation, own history
  and Customer tabs. Workspace analysis passes with zero errors/warnings and
  the same 12 informational diagnostics. Development Firebase/native mapping
  validation passes.
- Development iOS simulator build passes (Xcode 111.5 seconds). The built app's
  bundle ID and Firebase service plist match `com.prize24.p24.dev`, `prize24v3`
  and `1053587140868`. Local native execution remains iOS-only.
- `giftAction` and `giftDirectory` deployed to `prize24v3` in `asia-south1` (Node.js
  22) with the required Firestore indexes. Firebase CLI lists all five new
  composite index definitions. All ten callable unauthenticated smoke checks
  passed. Authenticated end-to-end acceptance requires real
  Owner, Staff and Customer accounts and a physical camera. Follow the
  [Phase 5 hosted runbook](../firebase/README.md#phase-5-hosted-acceptance).

## Phase 6 — Followers, messaging and audit logs (implementation; hosted acceptance pending)

User confirmed R-25–R-28 on 2026-12-23. A later eligible check-in reactivates an
unfollowed shop. Staff/Owner roles pause Customer marketing and preserve follows.
Owner broadcasts use one FCM topic per shop, immediate text up to 100/1,000
characters and ten submissions per shop per India day. Owner audit uses India-local
presentation and date, shop, actor and event filters with audited server CSV.

Implemented:

- Customer **Following**, unfollow and account marketing preference; Owner
  paged follower list and unique active-relationship count. Reactivation uses the
  original relationship and first-follow date in the eligible visit transaction.
- Secure device installation ID, permission-based FCM token registration,
  refresh, account switch, logout and role/pref lifecycle. Scheduled topic
  reconciliation persists provider intent before subscription changes and
  recalculates eligibility on retry. Current role and follow are checked before
  showing the full announcement after opening the notification.
- Owner per-shop broadcaster and history, pre-send quota/audit transaction, FCM
  acceptance/failure/unknown result and duplicate prevention. Multibyte text
  uses a size-bounded notification preview and the backend retains full text.
- Owner **Audit logs** with paged chronological list, event detail, compound
  filters and shareable server-generated CSV. Export is capped at 1,000 events
  and 2 MB. CSV preserves integer paise, uses UTC ISO-8601 and escapes spreadsheet
  formulas. Only allowlisted fields are shown or exported. Existing Firestore
  rules continue to protect business collections.

Verification:

- All 57 Firebase backend tests pass, including six Phase 6 tests for unfollow
  reactivation, installation synchronization, role/opt-out races, token rotation,
  idempotent broadcasts, quota, authorization and filtered CSV escaping.
- Flutter code generation and all 43 Home, 44 auth and 38 host tests pass.
  Home tests cover broadcast request reconciliation, audit cursor/filter and
  revocation handling, and role-scoped mutation controls. Workspace analysis has
  zero errors or warnings and the same 12 informational diagnostics. Development
  mapping validation passes.
- Development iOS simulator build passes (Xcode 124.3 seconds). Verified the
  built app's `prize24v3` mapping, both notification background modes and opt-in
  auto-initialization setting. Android configuration is maintained for external
  verification.
- Deployed updated `identitySession` and `checkInAction`, four new callables,
  scheduled `reconcileTopics`, and composite indexes to `prize24v3` in
  `asia-south1`. All 14 hosted callables rejected unauthenticated requests.
  Cloud logs show the scheduled worker running each minute. Hosted compound
  audit/follower queries pass. The FCM API is enabled and the runtime service
  account has subscription and send permissions. Authenticated delivery of real FCM announcements requires APNs and a signed-in physical iOS
  device. Follow the [Phase 6 hosted runbook](../firebase/README.md#phase-6-hosted-acceptance).

## Next milestones

The [remaining phase schema and implementation plan](firestore-migration-plan.md#7-future-phases) is aligned with the simplified Firestore model as of 2026-12-18.

| Phase | Next implementation and acceptance work |
| --- | --- |
| 2 | Hosted identity migration and Owner record verified. Complete authenticated app routing, Customer QR and shop-scoped Staff QR/role changes. |
| 3 | Simplified catalog functions, indexes and rules deployed. Verify shop/catalog configuration, embedded milestones and bucket allocation switch through a real Owner and assigned Staff account. |
| 4 | Shop scanner, transactional visit credit, milestone entitlements and Customer progress implemented and deployed to development. Complete authenticated hosted and physical-camera acceptance. |
| 5 | Milestone and independent gift allocation, Customer rewards and Owner handover implemented and deployed to development. Verify authenticated hosted and physical-camera acceptance. |
| 6 | Followers, per-shop FCM messaging and Owner audit/CSV implemented and deployed to development. Complete real-account and physical iOS notification acceptance. |
| 7 | Implement approved lifecycle, correction, privacy and Owner transfer workflows against the unified user and domain records. Finish white-label provisioning, release automation and operations. |

Each milestone must be split into small tasks, deliver UI/backend/rules/tests together,
and record acceptance evidence before it is marked complete. Store approval is external.
