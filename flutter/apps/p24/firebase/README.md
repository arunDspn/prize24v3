# Firebase and native sign-in setup

Development maps to hosted Firebase `prize24v3`, bundle/package ID
`com.prize24.p24.dev`, Functions region `asia-south1`, deployment
`p24-development`. Staging/production have no Firebase configuration and fail
closed at runtime. Keep a separate mapping for each future client/environment.

Public development configuration is committed at:

- `android/app/src/development/google-services.json`
- `ios/config/development/GoogleService-Info.plist`
- `lib/firebase_options_development.dart`
- `firebase.json` (FlutterFire build-configuration mapping)

Never place provider secrets, service-account keys or signing material in these
files. Firebase initialization is awaited before app startup; it does not silently
skip an invalid deployment.

## Google

Development Google OAuth is configured in the refreshed iOS and Android public
service files and Dart options as of 2026-12-19. The actual iOS sign-in flow and
role routing still need acceptance with the migrated accounts.

1. Initialize Firebase Authentication in the `prize24v3` console and enable Google
   using the intended project support identity. No production project is configured.
2. Register Android signing SHA fingerprints for the development and eventual
   release certificates in Firebase. Do this without running Android locally;
   Android native verification belongs on another machine/CI.
3. Download refreshed iOS/Android public service files after OAuth setup. The
   iOS file must contain `CLIENT_ID` and `REVERSED_CLIENT_ID`; Android configuration
   must contain the matching OAuth clients. Keep the flavor paths above.
4. Re-run FlutterFire configuration for **development only**, preserving the
   native flavor/build configuration mapping and generating
   `lib/firebase_options_development.dart` with the iOS client ID. Do not hand-edit
   generated options or point another environment at the development project.
5. Run `make config-check` from the repository root.

The existing FlutterFire Xcode phase bundles the selected flavor service file.
An app-owned **P24 Native Auth** Xcode phase runs
`ios/scripts/configure_auth.sh`, reading the selected flavor source file to install
its Google client ID and reversed URL scheme into the built app Info.plist. This
phase survives FlutterFire regeneration and preserves unrelated URL schemes. It
can run repeatedly. Missing OAuth keys leave Google sign-in unavailable; the
Dart service checks the iOS client ID before invoking native Google Sign-In.
No guessed OAuth ID is used. FlutterFire uses the configured Android flavor
service file through the Google Services Gradle plugin.

Current FlutterFire mapping covers `Debug-development`; configure the matching
Profile/Release development mappings through FlutterFire before those builds.
Staging/production require their own Firebase identities, options and mappings.

## Apple

Enable Apple in Firebase Authentication and Sign in with Apple on the matching
Apple Developer App ID. Configure the provider's required team/key/service
settings privately in the provider console. `ios/Runner/Runner.entitlements`
contains the native Apple sign-in capability and is referenced by Runner build
configurations. Device signing profiles must include that capability.

Flutter uses Firebase's native Apple provider. Android uses its provider web
flow and requires the configured Apple service ID/redirect URI. Keep that setup
maintained, but run Android builds/device checks elsewhere. Do not merge accounts
or grant Staff based on names, contact phone or matching unverified email.

## Camera and Staff

Customer signs in first, then shows the QR containing their Firebase UID. Owner
opens a shop's **Add as Staff Scanner**; scanning activates Staff for that shop
through the backend. No email invitations, domain or invitation link are required.
iOS includes a camera usage description; Android declares camera permission and
an optional camera feature. Denied/unavailable cameras have a recoverable error
state. Real camera acceptance needs iOS hardware; a simulator smoke run cannot
establish that a physical QR scan works.

## Backend and Owner

See [backend setup](../../../../firebase/README.md) for development deployment,
IAM-backed initial Owner provisioning, schemas and hosted acceptance checks.
The app never self-provisions Owner and never treats a cached role as authority.

## Shop announcements (Phase 6)

The development app registers eligible Customer installations with
`prize24v3` after they enable **Shop announcements** in **Following** and grant
notification permission. iOS uses an APNs entitlement per Xcode configuration,
background fetch, remote notifications and Firebase's APNs token association. Enable Push
Notifications for the `com.prize24.p24.dev` App ID, use a matching provisioning
profile and upload the APNs authentication key to the Firebase project. Keep
key material outside the repository. Verify delivery on a physical iPhone.

Android keeps the notification permission and FCM auto-init configuration in the
shared manifest, using the existing development Firebase service file. Verify
OS notification permission and delivery on Android externally. Native execution
on the development machine is iOS only.
