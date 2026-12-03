import 'package:auth_impl/src/data/models/login_result.dart';

/// Remote data source for login and auth operations.
abstract interface class LoginRemoteDataSource() {
  /// Perform login with email and password.
  ///
  /// Returns [LoginResult] on success, throws on failure.
  Future<LoginResult> login(String email, String password);

  /// Register a new user with email and password.
  ///
  /// Returns [LoginResult] on success, throws on failure.
  Future<LoginResult> register(String email, String password);

  /// Whether a session is already present locally.
  ///
  /// Answered **without a network call** -- it decides what the app renders
  /// on the very first frame of a cold start. A `true` here is optimistic:
  /// the server remains the authority, and the first 401 corrects it through
  /// [refreshToken].
  Future<bool> hasSession();

  /// End the local session and discard its credentials.
  ///
  /// Must clear whatever this backend uses to prove the session, so no
  /// bearer material outlives the session it belonged to.
  Future<void> logout();

  /// Attempt to exchange the stored refresh token for a new token pair.
  ///
  /// Returns `true` if a new pair was issued and persisted, `false` if
  /// there was nothing to refresh with or the backend refused.
  ///
  /// Persists the new pair through `AuthTokenStore.rotate` -- never by
  /// writing the storage keys directly, and never with `save`. `rotate`
  /// refuses the write when the user signed out or signed in again while
  /// the request was in flight; return its `false`.
  Future<bool> refreshToken();

  /// Permanently delete the current user's account.
  ///
  /// Returns `true` on success, throws on failure.
  Future<bool> deleteAccount();
}
