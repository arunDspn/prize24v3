import 'package:dependencies/meta.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_android/shared_preferences_android.dart';
import 'package:storage_sdk_api/storage_sdk_api.dart';
import 'package:storage_sdk_shared_preferences/src/secure_app_storage.dart';
import 'package:storage_sdk_shared_preferences/src/shared_preferences_app_storage.dart';

/// [StorageProvider] backed by a shared [SharedPreferencesAsync] instance for
/// non-secure namespaces and a shared [FlutterSecureStorage] instance for
/// secure ones, handing out key-prefixed [AppStorage] per (namespace, secure)
/// pair.
///
/// A namespace requested with a non-null `hardening` gets its own
/// [FlutterSecureStorage] instance instead, built from that
/// [SecureStorageHardening] and cached by hardening value — every namespace
/// sharing the same hardening shares one instance, so at most one instance
/// exists per distinct hardening.
class SharedPreferencesStorageProvider({
  SharedPreferencesAsync? prefs,
  FlutterSecureStorage? secureStorage,
}) implements StorageProvider {
  /// Creates a provider backed by [prefs] (defaults to a fresh
  /// [SharedPreferencesAsync] on the dataStore backend on
  /// Android) and [secureStorage] (defaults to a fresh [FlutterSecureStorage]
  /// with first_unlock accessibility on iOS/macOS).
  this;

  final SharedPreferencesAsync _prefs =
      prefs ??
      SharedPreferencesAsync(
        options: const SharedPreferencesAsyncAndroidOptions(),
      );
  final FlutterSecureStorage _secureStorage =
      secureStorage ??
      const FlutterSecureStorage(
        iOptions: IOSOptions(
          accessibility: KeychainAccessibility.first_unlock,

          useSecureEnclave: true,
        ),
        mOptions: MacOsOptions(
          accessibility: KeychainAccessibility.first_unlock,

          useSecureEnclave: true,
        ),
      );
  final Map<String, AppStorage> _nonSecureCache = {};
  final Map<String, AppStorage> _secureCache = {};
  final Map<String, SecureStorageHardening?> _secureHardeningByNamespace = {};
  final Map<SecureStorageHardening, FlutterSecureStorage> _hardenedStorage = {};
  final Map<String, AppStorage> _userScoped = {};

  @override
  AppStorage forNamespace(
    String namespace, {
    bool secure = false,
    StorageScope scope = StorageScope.application,
    SecureStorageHardening? hardening,
  }) {
    assert(
      secure || hardening == null,
      'hardening is only meaningful when secure is true '
      '(namespace: "$namespace")',
    );

    final store = secure
        ? _secureCache.putIfAbsent(namespace, () {
            _secureHardeningByNamespace[namespace] = hardening;
            return SecureAppStorage(
              storage: _resolveSecureStorage(hardening),
              namespace: namespace,
            );
          })
        : _nonSecureCache.putIfAbsent(
            namespace,
            () => SharedPreferencesAppStorage(
              prefs: _prefs,
              namespace: namespace,
            ),
          );

    if (secure) {
      final recorded = _secureHardeningByNamespace[namespace];
      assert(
        hardening == null || recorded == null || hardening == recorded,
        'Namespace "$namespace" was first requested with hardening '
        '$recorded and is now being requested with different hardening '
        "$hardening — a namespace's hardening must be requested "
        'consistently across every call.',
      );
    }

    if (scope == StorageScope.user) {
      _userScoped[namespace] = store;
    }

    return store;
  }

  /// Resolves the [FlutterSecureStorage] instance backing [hardening] —
  /// exposed for tests to verify hardening-based caching and option mapping
  /// without exercising platform channels. Not part of the [StorageProvider]
  /// contract.
  @visibleForTesting
  FlutterSecureStorage resolveSecureStorageForTesting(
    SecureStorageHardening? hardening,
  ) => _resolveSecureStorage(hardening);

  /// Resolves the [FlutterSecureStorage] instance backing [hardening],
  /// caching one instance per distinct [SecureStorageHardening] so every
  /// namespace requesting the same hardening shares it. `null` resolves to
  /// the app-wide default [_secureStorage].
  FlutterSecureStorage _resolveSecureStorage(
    SecureStorageHardening? hardening,
  ) {
    if (hardening == null) return _secureStorage;

    return _hardenedStorage.putIfAbsent(hardening, () {
      final accessibility = _keychainAccessibility(hardening.accessibility);
      return FlutterSecureStorage(
        iOptions: IOSOptions(
          accessibility: accessibility,

          useSecureEnclave: true,
        ),
        mOptions: MacOsOptions(
          accessibility: accessibility,

          useSecureEnclave: true,
        ),
        aOptions: AndroidOptions(
          storageNamespace: hardening.androidStorageNamespace,
        ),
      );
    });
  }

  /// Maps the vendor-neutral [SecureAccessibility] to
  /// `flutter_secure_storage`'s own [KeychainAccessibility].
  static KeychainAccessibility _keychainAccessibility(
    SecureAccessibility accessibility,
  ) {
    switch (accessibility) {
      case SecureAccessibility.passcode:
        return KeychainAccessibility.passcode;
      case SecureAccessibility.unlocked:
        return KeychainAccessibility.unlocked;
      case SecureAccessibility.unlockedThisDevice:
        return KeychainAccessibility.unlocked_this_device;
      case SecureAccessibility.firstUnlock:
        return KeychainAccessibility.first_unlock;
      case SecureAccessibility.firstUnlockThisDevice:
        return KeychainAccessibility.first_unlock_this_device;
    }
  }

  @override
  Future<void> clearAllUserScoped() async {
    await Future.wait(_userScoped.values.map((store) => store.clear()));
  }
}
