import 'package:dependencies_core/meta.dart';
import 'package:storage_sdk_api/src/storage_provider.dart';

/// Level of OS-provided protection a secure-storage entry gets, independent
/// of which platform stores it.
///
/// Mirrors the accessibility/device-binding axis every platform's secure
/// storage exposes in some form (iOS/macOS Keychain accessibility classes,
/// Android Keystore). Vendor-neutral so `storage_sdk_api` never depends on
/// `flutter_secure_storage`.
enum SecureAccessibility() {
  /// Weakest: requires the device passcode to be set, available whenever.
  passcode,

  /// Available whenever the device is unlocked.
  unlocked,

  /// [unlocked], excluded from backups/restores and device-to-device sync.
  unlockedThisDevice,

  /// Available from the first unlock after boot until the next reboot —
  /// lets a background process read it while the screen is locked.
  firstUnlock,

  /// [firstUnlock], excluded from backups/restores and device-to-device
  /// sync. The strongest option that still permits background access.
  firstUnlockThisDevice,
}

/// Per-namespace secure-storage hardening, passed to
/// [StorageProvider.forNamespace] when a namespace holds material that needs
/// stronger or different protection than the app-wide secure-storage
/// default — most commonly long-lived encryption keys, as opposed to
/// short-lived bearer tokens.
///
/// `null` (the default at every call site) uses the app-wide default
/// configured for the whole app at generation time — passing this changes
/// nothing about non-secure namespaces or about `secure: true` namespaces
/// that don't request it.
@immutable
class const SecureStorageHardening({
  /// How this entry is protected — see [SecureAccessibility].
  required final SecureAccessibility accessibility,

  /// A distinct Android Keystore-backed storage namespace for this entry,
  /// isolating its wrapping key from every other secure namespace that
  /// doesn't request one. `null` uses the app-wide default namespace.
  final String? androidStorageNamespace,
}) {
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SecureStorageHardening &&
          runtimeType == other.runtimeType &&
          other.accessibility == accessibility &&
          other.androidStorageNamespace == androidStorageNamespace;

  @override
  int get hashCode => Object.hash(accessibility, androidStorageNamespace);
}
