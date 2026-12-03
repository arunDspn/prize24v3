import 'package:auth_impl/src/data/models/login_result.dart';

/// Repository for login and auth operations.
///
/// This is the data layer backing the default REST auth backend, not
/// scaffolding tied to the generated login/register screens — it is
/// registered globally (see `AuthSDKImpl`'s class doc) and
/// `AuthSDKImpl.deleteAccount()` depends on [deleteAccount] here. A project
/// replacing the login/register screens with a different backend and
/// deleting this file must also repoint that call site at their own
/// repository (Archipelago-fg2y).
abstract interface class LoginRepository() {
  /// Perform login with email and password.
  ///
  /// Returns [LoginResult] on success, throws on failure.
  Future<LoginResult> login(String email, String password);

  /// Register a new user with email and password.
  ///
  /// Returns [LoginResult] on success, throws on failure.
  Future<LoginResult> register(String email, String password);

  /// Whether a session is already present locally, answered without a
  /// network call.
  ///
  /// Used on cold start so an already-signed-in user is not shown the
  /// sign-in screen for a frame.
  Future<bool> hasSession();

  /// End the local session and discard its credentials.
  Future<void> logout();

  /// Attempt to exchange the stored refresh token for a new token pair.
  ///
  /// Returns `true` if refresh succeeded, `false` otherwise.
  ///
  /// Called from the app-lifetime refresh path (`SessionRefresher`), which
  /// is why this repository is registered globally rather than in the auth
  /// feature's local scope.
  Future<bool> refreshToken();

  /// Permanently delete the current user's account.
  ///
  /// Returns `true` on success, throws on failure.
  Future<bool> deleteAccount();
}
