import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:test_prereq/test_prereq.dart';

/// Installs an in-memory `SharedPreferencesAsyncPlatform` so
/// `SharedPreferencesStorageProvider` can be built, and non-secure namespaces
/// read and written, under plain `flutter test`.
///
/// Without it the provider's initializer list throws on
/// `SharedPreferencesAsync()`, and a module that resolves
/// `StorageProvider` and awaits a non-secure read during `initializeInjector()`.
/// Archipelago-rsi4 makes construction lazy; the read still needs this fake.
///
/// See `docs/adr/017-composition-root-test-prerequisites.md`.
class StorageSdkSharedPreferencesTestPrerequisite()
    implements TestPrerequisite {
  static bool _installed = false;

  @override
  String get owner => 'storage_sdk_shared_preferences';

  @override
  String get reason =>
      "SharedPreferencesStorageProvider's initializer list constructs "
      'SharedPreferencesAsync, which throws with no platform registered; '
      'a module that resolves StorageProvider and reads it '
      'during initializeInjector().';

  @override
  Future<void> install() async {
    // Invariant 1 (idempotent): a second install() must keep the stored data.
    if (_installed) return;
    _installed = true;
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  }

  @override
  Future<void> uninstall() async {}
}
