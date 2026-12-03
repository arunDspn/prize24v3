# pinisi

Commands for on-demand feature islands: Android dynamic feature modules that carry Flutter deferred components.

```bash
# Build the Play bundle, repair the Android setup, check the island rules
dart run monorepo_toolkit pinisi sync --flavor production

# CI: change nothing, exit 1 when the setup is stale (no build)
dart run monorepo_toolkit pinisi sync --check

# Build the Play bundle and install it with bundletool local testing
dart run monorepo_toolkit pinisi try --flavor development --device emulator-5554
```

## `sync`

1. Deletes Flutter's old setup output, then runs `flutter build appbundle --release [--flavor f] --dart-define=PINISI_MODE=play` in the app.
2. When Flutter's validator fails, copies what it wrote under `build/android_deferred_components_setup_files` into `android/`: missing module files, the golden `deferred_components_loading_units.yaml`. It derives the base manifest `loadingUnitMapping` from the golden, adds `<component>Name` to `strings.xml` and the module's `include` to `settings.gradle`. Nothing is rewritten when it is already right. Then it rebuilds, up to four rounds.
3. Checks the island rules and stops before building when one fails and only a person can fix it:
   - no code outside an island's package imports its impl except `deferred as` (a plain `import` or any `export` is reported with file and line);
   - every flavor in `flavorizr.yaml` exists in each module's Gradle script, or the script reads them from `:app`, and it sets `minSdk`;
   - each component is listed in the app's `dynamicFeatures`.
4. Opens the built bundle and fails when a component has no `<component>/lib/<abi>/libapp.so-<N>.part.so`. A bundle can build green without them.

`--check` runs the checks of step 3 plus the file consistency of step 2 without a build or a write. The release build's validator stays the authority on the golden, so keep the Play release build in CI too.

Run it again after you add, move or rename a deferred import.

## `try`

Checks that `bundletool` and `adb` run, builds the bundle as in `sync`, runs `bundletool build-apks --local-testing --connected-device` and `install-apks`, and prints a QA checklist (first open, offline open, cancel and retry, low storage, reinstall). Local testing fakes the Play download; use internal app sharing for the real Play path.

## Tests

`dart test` uses the fixture project in `test/fixtures/stale_app` and a fake process runner; it never starts Gradle, bundletool or adb.

## Limits

- The eager-import check reads `import` and `export` lines with a `package:` URI only. A relative import that reaches into an impl package, or code that loads it another way, is not seen.
- Gradle checks ignore commented-out lines. They are text checks, not a Gradle evaluation: each module must set `android:hasCode="false"`, add the `deferred_libs` output as a `jniLibs` source, declare `flavorDimensions` and a `dimension` for every flavor (or read them from `:app`), and set `minSdk`.
- `--device` accepts an `adb devices` id or `host:port` and nothing else.
- The bundle check shells out to `unzip`, so on Windows it needs an `unzip` on `PATH`.
