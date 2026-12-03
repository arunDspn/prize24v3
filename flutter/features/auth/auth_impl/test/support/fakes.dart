import 'package:auth_impl/src/data/models/login_result.dart';
import 'package:auth_impl/src/data/repositories/login_repository.dart';
import 'package:storage_sdk_api/storage_sdk_api.dart';

/// In-memory [AppStorage], so the token store's own key handling and
/// write ordering are the thing under test rather than the platform plugin.
class InMemoryAppStorage() implements AppStorage {
  /// The backing map, exposed so tests can assert on raw keys.
  final Map<String, dynamic> values = {};

  /// Every write, in order, as `(key, value)` pairs.
  ///
  /// Ordering matters: `AuthTokenStore.save` must persist the refresh token
  /// before the access token.
  final List<(String, String)> writes = [];

  /// Every deleted key, in order.
  final List<String> deletes = [];

  @override
  Future<String?> getString(String key) async => values[key] as String?;

  @override
  Future<void> setString(String key, String value) async {
    writes.add((key, value));
    values[key] = value;
  }

  @override
  Future<bool?> getBool(String key) async => values[key] as bool?;

  @override
  Future<void> setBool(String key, bool value) async => values[key] = value;

  @override
  Future<int?> getInt(String key) async => values[key] as int?;

  @override
  Future<void> setInt(String key, int value) async => values[key] = value;

  @override
  Future<double?> getDouble(String key) async => values[key] as double?;

  @override
  Future<void> setDouble(String key, double value) async => values[key] = value;

  @override
  Future<List<String>?> getStringList(String key) async =>
      values[key] as List<String>?;

  @override
  Future<void> setStringList(String key, List<String> value) async =>
      values[key] = value;

  @override
  Future<void> remove(String key) async {
    deletes.add(key);
    values.remove(key);
  }

  @override
  Future<void> clear() async {
    deletes.addAll(values.keys.cast<String>());
    values.clear();
  }

  @override
  Future<Set<String>> getKeys() async => values.keys.cast<String>().toSet();
}

/// [StorageProvider] that always hands back [storage], ignoring namespace,
/// secure, and scope — so tests exercise [AppStorage]'s behaviour directly
/// without needing a real multi-namespace backend.
class FakeStorageProvider(
  /// The single [AppStorage] returned for every namespace request.
  final AppStorage storage,
) implements StorageProvider {
  @override
  AppStorage forNamespace(
    String namespace, {
    bool secure = false,
    StorageScope scope = StorageScope.application,
    SecureStorageHardening? hardening,
  }) => storage;

  @override
  Future<void> clearAllUserScoped() async {}
}

/// A [LoginRepository] whose `refreshToken()` is fully controllable, and
/// which counts how many times it was actually called.
///
/// The count is the whole point of the single-flight assertions: a burst of
/// concurrent 401s must produce exactly one refresh call.
class FakeLoginRepository({
  /// Called for every [refreshToken] invocation. Defaults to succeeding.
  var Future<bool> Function()? onRefresh,

  /// What [hasSession] reports. Cleared by [logout].
  var bool session = true,
}) implements LoginRepository {
  /// How many times [refreshToken] was entered.
  int refreshCallCount = 0;

  /// How many times [logout] was entered.
  int logoutCallCount = 0;

  @override
  Future<bool> hasSession() async => session;

  @override
  Future<void> logout() async {
    logoutCallCount++;
    session = false;
  }

  @override
  Future<bool> refreshToken() async {
    refreshCallCount++;
    final handler = onRefresh;
    if (handler == null) return true;
    return await handler();
  }

  @override
  Future<LoginResult> login(String email, String password) async {
    session = true;
    return const LoginResult(userId: 'user_1', token: 'token_1');
  }

  @override
  Future<LoginResult> register(String email, String password) async =>
      const LoginResult(userId: 'user_1', token: 'token_1');

  @override
  Future<bool> deleteAccount() async => true;
}
