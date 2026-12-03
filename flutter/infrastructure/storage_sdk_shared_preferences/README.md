# storage_sdk_shared_preferences

`SharedPreferencesAsync` + `FlutterSecureStorage`-backed implementation of
`storage_sdk_api`.

Registers `StorageProvider` once, globally, as a `@lazySingleton`. Every
feature that needs local storage depends on `storage_sdk_api` and calls
`storageProvider.forNamespace('my_feature')` — never registers its own
`SharedPreferences`/storage instance — so no two features can collide on the
same GetIt type.

## Namespace, secure, and scope axes

`forNamespace` takes three independent axes:

- **namespace** — isolates one feature's keys from every other's.
- **secure** (`bool`, default `false`) — `true` routes through
  `FlutterSecureStorage` (Keychain on iOS, with Secure Enclave-backed keys;
  Keystore-backed encryption on Android); `false` routes through
  `SharedPreferencesAsync`.
- **scope** (`StorageScope`, default `application`) — `StorageScope.user`
  registers the namespace to be swept by `clearAllUserScoped()`, intended to
  be called once by a central logout-clear coordinator (never by individual
  features). `StorageScope.application` namespaces are never auto-cleared.

## Namespace isolation

Namespaces are isolated by key prefix (`"$namespace::$key"`) within one
shared `SharedPreferencesAsync` instance, not by separate OS-level files.
The reason: Android's
per-file option only works on the legacy (non-DataStore) backend, and
iOS/macOS's per-suite option requires a manually provisioned App Group
entitlement a generator can't automate. `AppStorage.clear()`/`getKeys()`
only ever operate on a namespace's own prefixed keys, so isolation still
holds — no cross-feature collisions, no accidental cross-feature wipe —
identically on every platform, with zero native project configuration.

## Usage

Depend on `storage_sdk_api` (not this package) from feature packages —
`StorageProvider` is wired into the app once by `template_app`, the same way
`network_sdk_dio` is only added to the host app's `pubspec.yaml`, not to
every feature that uses `Dio`.
