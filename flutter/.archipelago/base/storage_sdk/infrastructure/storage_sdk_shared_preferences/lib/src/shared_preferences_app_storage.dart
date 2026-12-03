import 'package:shared_preferences/shared_preferences.dart';
import 'package:storage_sdk_api/storage_sdk_api.dart';

/// [AppStorage] backed by a shared [SharedPreferencesAsync] instance.
///
/// Isolation is key-prefix based rather than a separate OS-level file/suite
/// — see `docs/plans/2026-08-09-storage-sdk-design.md` for why: Android's
/// per-file option only works on the legacy (non-DataStore) backend, and
/// iOS/macOS's per-suite option requires a manually provisioned App Group
/// entitlement that a generator cannot automate. Every key this class reads
/// or writes is transparently prefixed with `"$namespace::"`, and [clear]/
/// [getKeys] only ever operate on keys carrying that prefix, so two
/// namespaces sharing the same underlying store can never collide or
/// observe each other's data.
class SharedPreferencesAppStorage({
  required final SharedPreferencesAsync _prefs,
  required String namespace,
}) implements AppStorage {
  /// Creates a store scoped to [namespace], backed by a shared
  /// `SharedPreferencesAsync` instance passed as `prefs`.
  this;

  final String _prefix = '$namespace::';

  String _key(String key) => '$_prefix$key';

  @override
  Future<String?> getString(String key) => _prefs.getString(_key(key));

  @override
  Future<void> setString(String key, String value) =>
      _prefs.setString(_key(key), value);

  @override
  Future<bool?> getBool(String key) => _prefs.getBool(_key(key));

  @override
  Future<void> setBool(String key, bool value) =>
      _prefs.setBool(_key(key), value);

  @override
  Future<int?> getInt(String key) => _prefs.getInt(_key(key));

  @override
  Future<void> setInt(String key, int value) => _prefs.setInt(_key(key), value);

  @override
  Future<double?> getDouble(String key) => _prefs.getDouble(_key(key));

  @override
  Future<void> setDouble(String key, double value) =>
      _prefs.setDouble(_key(key), value);

  @override
  Future<List<String>?> getStringList(String key) =>
      _prefs.getStringList(_key(key));

  @override
  Future<void> setStringList(String key, List<String> value) =>
      _prefs.setStringList(_key(key), value);

  @override
  Future<void> remove(String key) => _prefs.remove(_key(key));

  @override
  Future<void> clear() async {
    final ownKeys = await _namespaceKeys();
    if (ownKeys.isEmpty) return;
    await _prefs.clear(allowList: ownKeys);
  }

  @override
  Future<Set<String>> getKeys() async {
    final ownKeys = await _namespaceKeys();
    return ownKeys.map((k) => k.substring(_prefix.length)).toSet();
  }

  Future<Set<String>> _namespaceKeys() async {
    final allKeys = await _prefs.getKeys();
    return allKeys.where((k) => k.startsWith(_prefix)).toSet();
  }
}
