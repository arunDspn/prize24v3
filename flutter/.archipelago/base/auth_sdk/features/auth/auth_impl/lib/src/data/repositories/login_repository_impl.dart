import 'package:auth_impl/src/data/datasources/login_remote_datasource.dart';
import 'package:auth_impl/src/data/models/login_result.dart';
import 'package:auth_impl/src/data/repositories/login_repository.dart';
import 'package:auth_impl/src/di/auth_global_module.dart'
    show AuthImplGlobalModule;

/// Implementation of [LoginRepository].
///
/// Registered **globally** by [AuthImplGlobalModule]. It used to live in the
/// auth feature's local scope, pushed when the auth shell mounted -- which
/// meant token refresh, an app-lifetime concern, was unavailable until a
/// screen the user may never visit had been shown.
class LoginRepositoryImpl(final LoginRemoteDataSource _dataSource)
    implements LoginRepository {
  @override
  Future<LoginResult> login(String email, String password) =>
      _dataSource.login(email, password);

  @override
  Future<LoginResult> register(String email, String password) =>
      _dataSource.register(email, password);

  @override
  Future<bool> hasSession() => _dataSource.hasSession();

  @override
  Future<void> logout() => _dataSource.logout();

  @override
  Future<bool> refreshToken() => _dataSource.refreshToken();

  @override
  Future<bool> deleteAccount() => _dataSource.deleteAccount();
}
