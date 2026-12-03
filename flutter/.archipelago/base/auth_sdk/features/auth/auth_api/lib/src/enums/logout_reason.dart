/// Reason for user logout.
enum LogoutReason() {
  /// User explicitly requested logout.
  userInitiated,

  /// Session expired (token refresh failed).
  sessionExpired,

  /// Forced logout by server (e.g., password changed, account disabled).
  forceLogout,

  /// Account was permanently deleted by the user.
  accountDeleted,
}
