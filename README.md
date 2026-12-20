# P24

Flutter + Firebase white-label loyalty app. Requirements live in `docs/`.

## Workspace

- `flutter/`: generated Archipelago Dart/Melos workspace, mobile host, features, shared UI kit, and devtools.
- `firebase/`: TypeScript Cloud Functions, Firestore indexes, and Firestore/Storage rules.
- `.github/workflows/`: backend and Flutter CI; publishing recipes remain inactive under `.github/workflow-templates/`.

Android and iOS share one role-aware app, using BLoC and basic Material 3 UI.
Development uses hosted Firebase projects. No Firebase emulators or offline business queue.
This machine builds and runs iOS only because of disk/RAM limits. Keep Android
configuration maintained, but run Android builds and device checks elsewhere.

## Prerequisites

- Flutter/Dart compatible with the selected Archipelago templates (currently installed: Flutter 3.50.1 / Dart 3.14.0).
- Archipelago CLI (installed version 2.27.0), authenticated with access to its templates.
- Node.js 22 (`nvm install` then `nvm use`), npm, Firebase CLI.
- Xcode for iOS builds and Android SDK for Android builds.

## Backend checks

```sh
make backend-install
make backend-check
```

The `readiness` callable requires a Firebase-authenticated caller and returns
`{"status":"ok","apiVersion":1}`. It does not grant roles or inspect business data.
The deployment region is required through `P24_FUNCTIONS_REGION`; no production location is assumed.
Firestore allows only a signed-in user to get their own protected user document.
All direct client writes and other business/Storage reads remain denied; identity
business operations go through authorization-checked callables.
There are no cloud deployments in the setup commands or CI.

## Flutter setup and run

```sh
make flutter-bootstrap
cd flutter
dart run melos run build
dart run melos run asset-gen:generate
cd ..
make ios-build
make ios-run IOS_DEVICE=YOUR_IOS_DEVICE_ID
```

The workspace was generated with Archipelago CLI 2.27.0 and scaffold 5.11.2.
Its configuration is recorded in `flutter/archipelago.create.json`; do not run
`create` over an existing workspace. Read `flutter/AGENTS.md` before changing it.
Use Archipelago feature generation and its flavor tooling for subsequent work.
Find simulator IDs with `xcrun simctl list devices available`. `ios-run` requires
an explicit iOS device ID; there is no local Android build/run target.

Authentication uses Google/Apple with server-resolved Customer, Staff and Owner
roles. Customer Profile displays the Firebase UID QR and optional unverified
contact phone. Under each owned shop, **Add as Staff Scanner** promotes an existing
Customer to Staff for that shop; Customer history stays attached to the same UID.
Owner manages assignments/removal; final removal restores Customer. R-16 replaces
all invitation proposals. No paywall, introduction or telemetry vendor is configured.

Google sign-in in `prize24v3` was reported working on 2026-12-14. The simplified
schema is deployed to development in `asia-south1`, with one active Owner and one
active Customer migrated. iOS Google OAuth options were refreshed. Phase 2 still
needs authenticated app role, Apple sign-in and Staff QR acceptance. See the
[migration runbook](firebase/README.md#firestore-schema-migration), [backend setup](firebase/README.md) and
[native sign-in setup](flutter/apps/p24/firebase/README.md).

```sh
make config-check
make flutter-check
```

Material 3 light/dark themes and reusable controls live in the generated UI kit.
Full analysis runs once over the workspace. Non-golden tests run through Melos;
pixel/golden verification is a separate generated command.

## Firebase connection and client builds

Development uses `prize24v3`, with Android/iOS app ID `com.prize24.p24.dev` and
Functions region `asia-south1`. Its default Native Firestore database is in
`asia-south1`. Public app configuration is committed; service-account keys are not.
The backend CLI alias is `development` in `firebase/.firebaserc`.

`flutter/config/clients/p24.json` records the client/environment mapping.
`make config-check` checks the manifest against Dart options, native configuration,
backend project alias, and region. Runtime initialization rejects unconfigured
flavors; production and staging cannot fall back to development Firebase.

Maintain one shared app and backend source. Each client/environment maps to its
own Firebase project and native app identity. Native build configurations and
Firebase options must be generated together through the Flutter workspace tooling;
changing Dart defines alone is insufficient to change package IDs, icons, or signing.

Start with development and production; add staging when required. Client config
includes app name, logo, Material theme seed color, Android package ID, iOS bundle
ID, Firebase project/options, Functions region, and references to signing secrets.
Keep service-account keys, API tokens, signing files, and secrets outside Git.

The generated staging/production native flavors are not connected to Firebase.
New client builds require their own identifiers, branding, and Firebase mapping;
automated client onboarding and publishing are completed in Phase 7.
See [development progress](docs/development-progress.md) for phase gates and verification.

Phase 1 verification: 745 Flutter tests in 22 package suites pass, backend checks
and configuration tests pass, and the iOS development app builds and launches on
an iPhone simulator. Android configuration is present; native Android verification
must run elsewhere. Development Functions/rules deployment follows in Phase 2.

Phase 2 adds transactional identity/Staff operations, live role invalidation,
Customer UID QR and immutable transition audits. Phase 3 now implements shop creation and reward configuration in source;
Staff scanning consumes the selected trusted shop record. Phase 3 catalog deployment is complete with authenticated acceptance pending; see the backend guide. Phase 2 is not marked
complete until the remaining hosted identity, Owner, camera and authorization acceptance
checks in [development progress](docs/development-progress.md) pass.
