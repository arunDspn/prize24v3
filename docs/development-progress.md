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

External gates and remaining acceptance:

1. Earlier `p24-v3` deployment was blocked by Blaze; that project is no longer the
   active target. The selected `prize24v3` now accepts deployment and its Functions
   and Firestore rules are live. Authentication/provider setup remains pending.
2. Hosted Auth inspection in `prize24v3` returned `CONFIGURATION_NOT_FOUND`: initialize Firebase
   Authentication and configure real Google/Apple OAuth/provider credentials,
   then regenerate public native/Dart options together. No credentials are invented.
3. Intended development Owner UID and trusted operator verification are still
   needed. No real account was granted Owner or Staff.
4. With hosted providers/Functions ready, verify authenticated readiness, ordinary
   Customer sign-in, trusted Owner grant, a real iOS camera scan, live revocation,
   Customer history preservation, duplicate requests and direct rules denial.
   Use an existing trusted development shop; full shop creation UI is Phase 3.
5. Android native verification remains external; remote GitHub CI awaits pushing.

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

1. Deploy the two new catalog callables/rules to the hosted development project;
   this implementation has not deployed them or changed hosted business records.
2. With real Google/Apple Customer, verified Owner and assigned Staff accounts,
   execute the Phase 3 hosted runbook in `firebase/README.md`: create/edit/link
   hierarchy, multiple-shop visibility, threshold duplication/retry, bucket switch
   audits, stale editor/revoked Staff denial and authenticated direct rules denial.
3. Keep all Phase 2 provider/Owner/physical camera/hosted authorization and history
   acceptance checks open. Android native validation remains external.

Phase 3 is not marked complete until deployment and authenticated acceptance are
recorded. No production resources, release, account grant or stock policy changed.

## Next milestones

2. Finish hosted acceptance for identity, Owner provisioning, shop-scoped Staff QR, Customer QR and audit recording.
3. Finish hosted acceptance for shops, reward catalogs, milestones, and bucket allocation controls.
4. Transactional check-ins, cumulative loyalty, and pending milestone entitlements.
5. Reward allocation, inventory, Customer rewards, and Owner handover.
6. Followers, FCM broadcasts, Owner audit tools, and CSV.
7. Approved lifecycle/correction/privacy workflows, white-label release automation, and operations.

Each milestone must be split into small tasks, deliver UI/backend/rules/tests together,
and record acceptance evidence before it is marked complete. Store approval is external.
