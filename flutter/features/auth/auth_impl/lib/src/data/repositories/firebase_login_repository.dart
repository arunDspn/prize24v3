import 'package:auth_api/auth_api.dart';
import 'package:auth_impl/src/data/models/login_result.dart';
import 'package:auth_impl/src/data/repositories/login_repository.dart';

/// Adapts the generated session lifecycle to Firebase identity.
class FirebaseLoginRepository implements LoginRepository {
  new(this._identity);
  final IdentityService _identity;

  @override
  Future<bool> hasSession() => _identity.restore();
  @override
  Future<void> logout() => _identity.signOut();
  @override
  Future<bool> refreshToken() async {
    await _identity.refresh();
    return _identity.current != null;
  }

  @override
  Future<LoginResult> login(String email, String password) =>
      Future.error(UnsupportedError('Use Google or Apple.'));
  @override
  Future<LoginResult> register(String email, String password) =>
      Future.error(UnsupportedError('Use Google or Apple.'));
  @override
  Future<bool> deleteAccount() => Future.syncValue(false);
}
