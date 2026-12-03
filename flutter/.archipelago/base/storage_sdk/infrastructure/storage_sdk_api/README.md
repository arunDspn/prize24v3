# storage_sdk_api

Vendor-agnostic scoped key-value storage interfaces with zero external
dependencies.

This package defines the contract for local storage used throughout the
application. It contains no implementation details — only abstract
interfaces.

## Contents

- `StorageProvider` — Vends namespace-scoped `AppStorage` instances. Registered
  once, globally, by the app's storage backend package.
- `AppStorage` — A scoped key-value store (string/bool/int/double/string list),
  logically isolated per namespace (no cross-namespace key collisions,
  `clear()` never touches another namespace's data).

## Usage

Depend on this package for type definitions. Use
`storage_sdk_shared_preferences` for the concrete implementation.

Ask for your own namespace rather than sharing one with another feature:

```dart
class MyFeatureSDKImpl {
  MyFeatureSDKImpl({required StorageProvider storageProvider})
    : _storage = storageProvider.forNamespace('my_feature');

  final AppStorage _storage;
}
```
