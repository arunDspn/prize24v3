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

## Next milestones

2. Finish hosted acceptance for identity, Owner provisioning, shop-scoped Staff QR, Customer QR and audit recording.
3. Shops, reward catalogs, milestones, and bucket allocation controls.
4. Transactional check-ins, cumulative loyalty, and pending milestone entitlements.
5. Reward allocation, inventory, Customer rewards, and Owner handover.
6. Followers, FCM broadcasts, Owner audit tools, and CSV.
7. Approved lifecycle/correction/privacy workflows, white-label release automation, and operations.

Each milestone must be split into small tasks, deliver UI/backend/rules/tests together,
and record acceptance evidence before it is marked complete. Store approval is external.
