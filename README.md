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
All Firestore and Storage client access is denied until individual feature rules ship.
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

Home requires the generated Auth starter. Its sample authentication is not P24's
Google/Apple authentication or authorization; those are Phase 2 work. No paywall,
introduction flow, analytics vendor, or monitoring vendor is configured.

```sh
make config-check
make flutter-check
```

Material 3 light/dark themes and reusable controls live in the generated UI kit.
Full analysis runs once over the workspace. Non-golden tests run through Melos;
pixel/golden verification is a separate generated command.

## Firebase connection and client builds

Development uses `p24-v3`, with Android/iOS app ID `com.prize24.p24.dev` and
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
