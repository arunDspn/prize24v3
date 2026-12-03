import 'package:auth_api/src/enums/logout_reason.dart';
import 'package:flutter/foundation.dart';

/// Auth lifecycle events for cross-feature communication.
///
/// Use these events to react to authentication state changes
/// from other features/SDKs.
///
/// Example:
/// ```dart
/// authSDK.addAuthEventListener((event) {
///   switch (event) {
///     case AuthLoginEvent():
///       prefetchUserData();
///     case AuthLogoutEvent(reason: final reason):
///       clearCache();
///       if (reason == LogoutReason.sessionExpired) {
///         showSessionExpiredDialog();
///       }
///     case AuthenticationFailedEvent():
///       // Token refresh will be attempted automatically
///     case TokenRefreshFailedEvent():
///       // Auto-logout will occur
///   }
/// });
/// ```
@immutable
sealed class const AuthEvent();

/// Emitted when user successfully logs in.
@immutable
class const AuthLoginEvent({
  /// Optional user ID from the login response.
  final String? userId,
}) extends AuthEvent {
  @override
  String toString() => 'AuthLoginEvent(userId: $userId)';
}

/// Emitted when user logs out.
@immutable
class const AuthLogoutEvent({
  /// Reason for logout.
  final LogoutReason reason = LogoutReason.userInitiated,
}) extends AuthEvent {
  @override
  String toString() => 'AuthLogoutEvent(reason: $reason)';
}

/// Emitted when an API request fails with 401/403.
///
/// The SDK will automatically attempt to refresh the token.
/// Listen to this event for logging or UI feedback.
@immutable
class const AuthenticationFailedEvent({
  /// HTTP status code (401 or 403).
  required final int statusCode,

  /// The endpoint that failed (for debugging).
  final String? endpoint,
}) extends AuthEvent {
  @override
  String toString() =>
      'AuthenticationFailedEvent(statusCode: $statusCode, endpoint: $endpoint)';
}

/// Emitted when token refresh fails.
///
/// After this event, [AuthLogoutEvent] with [LogoutReason.sessionExpired]
/// will be emitted automatically.
@immutable
class const TokenRefreshFailedEvent({
  /// The error that caused refresh to fail.
  final Object? error,
}) extends AuthEvent {
  @override
  String toString() => 'TokenRefreshFailedEvent(error: $error)';
}
