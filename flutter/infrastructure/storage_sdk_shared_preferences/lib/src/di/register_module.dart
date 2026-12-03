import 'package:dependencies/di.dart';
import 'package:storage_sdk_api/storage_sdk_api.dart';
import 'package:storage_sdk_shared_preferences/src/shared_preferences_storage_provider.dart';

/// DI module for storage_sdk_shared_preferences.
///
/// Registers [SharedPreferencesStorageProvider] as [StorageProvider] — the
/// single, global source of scoped local storage for every feature. No
/// `@preResolve` is needed: `SharedPreferencesAsync`'s constructor is
/// synchronous, so registration can stay a plain lazy singleton with no
/// boot-order requirement on the app's other DI modules.
///
/// Registering [StorageProvider] here, and only here, is what makes the
/// double-registration crash this package was built to fix structurally
/// impossible: every feature depends on this one type instead of each
/// registering its own `SharedPreferences`/storage instance.
@module
abstract class RegisterModule() {
  /// Provides the app-wide [StorageProvider].
  @lazySingleton
  StorageProvider storageProvider() => SharedPreferencesStorageProvider();
}
