# Firebase Configuration

Each flavor has its own Firebase app. Put its config files here:

```
android/app/src/
├── development/google-services.json    ← Add your dev Firebase config
├── staging/google-services.json
└── production/google-services.json
ios/config/
├── development/GoogleService-Info.plist
├── staging/GoogleService-Info.plist
└── production/GoogleService-Info.plist
```

Use your own flavor names for the directories.

## How the build picks the right file

- **Android:** a Firebase-backed brick (push FCM, Crashlytics, Firebase Analytics, Remote Config) adds the `com.google.gms.google-services` Gradle plugin to `android/settings.gradle.kts` and `android/app/build.gradle.kts`. The plugin reads `android/app/src/<flavor>/google-services.json` for the flavor being built. The plugin's `missingGoogleServicesStrategy` is `WARN`, so the project builds before the files exist. Once every flavor has its file, change it to `ERROR` in `android/app/build.gradle.kts`.
- **iOS:** the same brick adds a `Copy Firebase Config` Run Script phase to the Runner target. It copies `ios/config/<flavor>/GoogleService-Info.plist` into the app, taking `<flavor>` from the part of the build configuration after the last `-` (`Debug-staging` gives `staging`). A missing file prints a warning and the build goes on.
- Without the files, `Firebase.initializeApp()` fails inside its try/catch, the app boots, and the Firebase-backed vendors are skipped.

Each flavor needs its own application ID on Android and bundle ID on iOS, registered in its Firebase project.

## Setup Instructions

1. Create a Firebase app per flavor (development, staging, production) with that flavor's application ID and bundle ID
2. Download `google-services.json` and `GoogleService-Info.plist` from the Firebase console, or run `firebase apps:sdkconfig <ANDROID|IOS> <app-id>`
3. Place them in the directories above

## FlutterFire CLI

`flutterfire configure` writes a single set of files and a `firebase_options.dart`, not one set per flavor. Use it for a one-flavor app, or run it with `--out=lib/firebase_options_<flavor>.dart` and pass those options to `Firebase.initializeApp(options: ...)`.

