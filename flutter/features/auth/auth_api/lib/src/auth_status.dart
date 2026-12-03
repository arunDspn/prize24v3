/// Authentication status enumeration.
///
/// Every member here must be reachable by the implementation. A status for
/// which `AuthSDK.isAuthenticated` is `true` but which no code path can
/// legitimately enter is a latent access grant -- one refactor away from
/// letting a user in with no authentication having happened. `anonymous` is
/// therefore generated only alongside a working `signInAnonymously` (the
/// `includeAnonymousAuth` brick variable); without it, `isAuthenticated` is
/// true for exactly one value.
enum AuthStatus() {
  /// Initial state, status not yet determined.
  unknown,

  /// User is authenticated.
  authenticated,

  /// User is not authenticated.
  unauthenticated,
}
