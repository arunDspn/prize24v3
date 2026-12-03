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

## Next milestones

2. Identity, Owner provisioning, Staff lifecycle, Customer QR, and audit recording.
3. Shops, reward catalogs, milestones, and bucket allocation controls.
4. Transactional check-ins, cumulative loyalty, and pending milestone entitlements.
5. Reward allocation, inventory, Customer rewards, and Owner handover.
6. Followers, FCM broadcasts, Owner audit tools, and CSV.
7. Approved lifecycle/correction/privacy workflows, white-label release automation, and operations.

Each milestone must be split into small tasks, deliver UI/backend/rules/tests together,
and record acceptance evidence before it is marked complete. Store approval is external.
