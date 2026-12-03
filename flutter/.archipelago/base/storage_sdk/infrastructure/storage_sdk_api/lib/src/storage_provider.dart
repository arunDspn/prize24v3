import 'package:storage_sdk_api/src/app_storage.dart';
import 'package:storage_sdk_api/src/secure_storage_hardening.dart';

/// Lifecycle bookkeeping for a namespace requested from [StorageProvider].
///
/// Purely a clearing signal — it never changes which backend/engine handles
/// the namespace (that's [StorageProvider.forNamespace]'s `secure` param).
enum StorageScope() {
  /// Swept by [StorageProvider.clearAllUserScoped] — use for data that
  /// belongs to a signed-in user and must not survive their logout (e.g.
  /// auth tokens, user-specific cached preferences).
  user,

  /// Never auto-cleared. Use for data that outlives any single user session
  /// (e.g. device-level settings, onboarding-seen flags).
  application,
}

/// Vends namespace-scoped [AppStorage] instances.
///
/// Registered exactly once, globally, by the app's storage backend package
/// (e.g. `storage_sdk_shared_preferences`). Every feature that needs local
/// storage depends on [StorageProvider] directly and requests its own
/// namespace — never a second, independent storage registration — so no two
/// features can ever collide on the same GetIt type.
abstract interface class StorageProvider() {
  /// Returns the [AppStorage] scoped to [namespace].
  ///
  /// [secure] selects the backend (Keychain/Keystore-backed encrypted
  /// storage vs plain preferences) — it never changes based on [scope].
  /// [scope] is pure bookkeeping: `user`-scoped namespaces are swept by
  /// [clearAllUserScoped]; `application`-scoped ones never auto-clear.
  ///
  /// [hardening] requests device/platform protection for this namespace
  /// alone, stronger than (or different from) the app-wide secure-storage
  /// default — e.g. device-bound, non-backed-up storage for long-lived
  /// encryption-key material, as opposed to short-lived bearer tokens. Only
  /// meaningful when [secure] is `true`; implementations must ignore or
  /// assert against a non-null [hardening] passed with `secure: false`
  /// rather than silently applying it.
  ///
  /// Logically isolated from every other namespace — implementations must
  /// ensure keys never collide across namespaces and that
  /// [AppStorage.clear]/[AppStorage.getKeys] never observe another
  /// namespace's data. Safe to call repeatedly for the same [namespace] with
  /// the same [secure] value — implementations should cache and return the
  /// same instance.
  AppStorage forNamespace(
    String namespace, {
    bool secure = false,
    StorageScope scope = StorageScope.application,
    SecureStorageHardening? hardening,
  });

  /// Clears every namespace ever requested with `scope: StorageScope.user`,
  /// across every feature, regardless of `secure`.
  ///
  /// Call this once, from a central logout-clear coordinator — never from
  /// individual features. Namespaces requested with
  /// `scope: StorageScope.application` are never touched.
  Future<void> clearAllUserScoped();
}
