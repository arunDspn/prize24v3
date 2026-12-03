import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:storage_sdk_api/storage_sdk_api.dart';

/// [AppStorage] backed by [FlutterSecureStorage].
///
/// Isolation mirrors `SharedPreferencesAppStorage`: every key is transparently
/// prefixed with `"$namespace::"`, and [clear]/[getKeys] only ever operate on
/// keys carrying that prefix. [FlutterSecureStorage] only stores strings, so
/// non-string values are encoded (bool as `"true"`/`"false"`, numbers via
/// [Object.toString]/`parse`, string lists via JSON).
class SecureAppStorage({
  required final FlutterSecureStorage _storage,
  required String namespace,
}) implements AppStorage {
  final String _prefix = '$namespace::';

  String _key(String key) => '$_prefix$key';

  @override
  Future<String?> getString(String key) => _storage.read(key: _key(key));

  @override
  Future<void> setString(String key, String value) =>
      _storage.write(key: _key(key), value: value);

  @override
  Future<bool?> getBool(String key) async {
    final raw = await getString(key);
    return raw == null ? null : raw == 'true';
  }

  @override
  Future<void> setBool(String key, bool value) =>
      setString(key, value.toString());

  @override
  Future<int?> getInt(String key) async {
    final raw = await getString(key);
    return raw == null ? null : int.parse(raw);
  }

  @override
  Future<void> setInt(String key, int value) =>
      setString(key, value.toString());

  @override
  Future<double?> getDouble(String key) async {
    final raw = await getString(key);
    return raw == null ? null : double.parse(raw);
  }

  @override
  Future<void> setDouble(String key, double value) =>
      setString(key, value.toString());

  @override
  Future<List<String>?> getStringList(String key) async {
    final raw = await getString(key);
    if (raw == null) return null;
    return (jsonDecode(raw) as List<dynamic>).cast<String>();
  }

  @override
  Future<void> setStringList(String key, List<String> value) =>
      setString(key, jsonEncode(value));

  @override
  Future<void> remove(String key) => _storage.delete(key: _key(key));

  @override
  Future<void> clear() async {
    final ownKeys = await _namespaceKeys();
    await Future.wait(ownKeys.map((key) => _storage.delete(key: key)));
  }

  @override
  Future<Set<String>> getKeys() async {
    final ownKeys = await _namespaceKeys();
    return ownKeys.map((k) => k.substring(_prefix.length)).toSet();
  }

  Future<Set<String>> _namespaceKeys() async {
    final all = await _storage.readAll();
    return all.keys.where((k) => k.startsWith(_prefix)).toSet();
  }
}
