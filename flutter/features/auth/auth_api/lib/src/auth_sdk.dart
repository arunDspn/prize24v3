import 'package:auth_api/src/auth_event.dart';
import 'package:auth_api/src/auth_status.dart';
import 'package:auth_api/src/enums/logout_reason.dart';
import 'package:auth_api/src/typedefs.dart';
import 'package:feature_sdk/feature_sdk.dart';
import 'package:flutter/foundation.dart';

/// SDK contract for Auth feature.
///
/// Provides the public interface for other features to interact
/// with authentication without tight coupling to implementation.
///
/// ## What this interface promises
///
/// Every member declared here is genuinely implemented. An interface member
/// advertises a capability whether or not it works, so a method that could
/// only ever return a hardcoded failure does not belong here -- it belongs
/// behind a brick variable that either generates a working implementation or
/// generates nothing at all. That is why anonymous sign-in and phone OTP are
/// opt-in (`includeAnonymousAuth`, `includePhoneOtp`) rather than always
/// present and always failing.
///
/// The SDK also **never navigates**. It publishes state; a route guard
/// (`AuthGuard`) decides where a gated user lands. See
/// [requireAuthentication].
///
/// Example usage:
/// ```dart
/// final authSDK = getIt<AuthSDK>();
///
/// // Check auth status
/// if (authSDK.isAuthenticated) {
///   // User is logged in
/// }
///
/// // Listen to auth changes (reactive UI)
/// authSDK.statusStream.listen((status) {
///   if (status == AuthStatus.unauthenticated) {
///     // Handle logout in UI
///   }
/// });
///
/// // Listen to auth events (cross-feature communication)
/// final removeListener = authSDK.addAuthEventListener((event) {
///   switch (event) {
///     case AuthLoginEvent():
///       prefetchData();
///     case AuthLogoutEvent(reason: final reason):
///       clearCache();
///     case AuthenticationFailedEvent():
///       // Token refresh in progress
///     case TokenRefreshFailedEvent():
///       // Will auto-logout
///   }
/// });
///
/// // Ask for authentication (the guard performs the redirect)
/// authSDK.requireAuthentication();
/// ```
abstract interface class AuthSDK() implements FeatureSDK {
  //============================================================
  // STATE
  //============================================================

  /// Stream of authentication status changes.
  ///
  /// Use this for reactive UI updates. For cross-feature communication,
  /// prefer [addAuthEventListener] which provides more context.
  ///
  /// The stream is broadcast and does **not** replay: read [currentStatus]
  /// for the synchronous current value and subscribe for subsequent changes.
  Stream<AuthStatus> get statusStream;

  /// Current authentication status.
  AuthStatus get currentStatus;

  /// Whether user is currently authenticated.
  ///
  /// True for exactly the statuses in which a real session exists. It is
  /// never true for a status the implementation cannot actually reach -- a
  /// status that grants access but can never be entered legitimately is one
  /// refactor away from granting access with no authentication at all.
  bool get isAuthenticated;

  //============================================================
  // ENTRY POINT
  //============================================================

  /// Declare that the caller needs an authenticated user.
  ///
  /// This **publishes state and does not navigate**. It replaced the old
  /// `launchAuthFlow(BuildContext)`, which called
  /// `context.router.replaceAll([AuthShellRoute()])` directly and so
  /// bypassed every `AuthGuard` a project had installed, wiping the back
  /// stack behind the router's back.
  ///
  /// If the user is currently authenticated, this drops them to
  /// [AuthStatus.unauthenticated]. If they are already gated, the current
  /// status is re-emitted so a subscriber that attached after the last
  /// transition still observes it.
  ///
  /// The redirect itself is the route guard's job.
  void requireAuthentication();

  //============================================================
  // LIFECYCLE EVENTS
  //============================================================

  /// Add listener for auth lifecycle events.
  ///
  /// Returns a function to remove the listener. Call this function
  /// when the listener is no longer needed to prevent memory leaks.
  ///
  /// Events:
  /// - [AuthLoginEvent] - User successfully logged in
  /// - [AuthLogoutEvent] - User logged out (with reason)
  /// - [AuthenticationFailedEvent] - 401/403 received, refreshing token
  /// - [TokenRefreshFailedEvent] - Refresh failed, will auto-logout
  VoidCallback addAuthEventListener(AuthEventListener listener);

  //============================================================
  // ACTIONS
  //============================================================

  /// Called when login is successful.
  ///
  /// Updates auth state and emits [AuthLoginEvent].
  void loginSuccess({String? userId});

  /// Perform logout operation.
  ///
  /// Discards the session's credentials, then emits [AuthLogoutEvent] with
  /// the specified reason.
  Future<void> logout({LogoutReason reason = LogoutReason.userInitiated});

  /// Handle authentication failure (401/403).
  ///
  /// Call this from a network interceptor when receiving 401/403.
  /// The SDK will attempt to refresh the token.
  ///
  /// **Single-flight.** Concurrent callers join one refresh attempt and all
  /// observe its outcome; the consequences of that attempt (the
  /// [TokenRefreshFailedEvent], the sign-out) run inside it and therefore
  /// happen exactly once no matter how many requests 401 at the same time.
  /// A burst of parallel 401s is the *normal* case when an access token
  /// lapses, not an exotic race, so this is a correctness requirement:
  /// against a rotating-refresh backend, firing one refresh per 401 hands
  /// the server a token it has already rotated away, which it reads as
  /// token reuse.
  ///
  /// Returns `true` if the token was refreshed and the request should be
  /// retried, `false` if refresh failed (the session is then signed out).
  Future<bool> handleAuthenticationFailed({
    required int statusCode,
    String? endpoint,
  });

  //============================================================
  // ACCOUNT MANAGEMENT
  //============================================================

  /// Permanently delete the current user's account.
  ///
  /// Calls the backend deletion endpoint, then logs the user out locally
  /// with [LogoutReason.accountDeleted].
  ///
  /// Returns `true` on success, `false` if the backend call failed. The SDK
  /// never throws.
  Future<bool> deleteAccount();
}
