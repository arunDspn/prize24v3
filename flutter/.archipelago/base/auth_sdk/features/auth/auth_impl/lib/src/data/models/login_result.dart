/// Result model for login operations.
class const LoginResult({
  /// The authenticated user's ID.
  required final String userId,

  /// The authentication token.
  required final String token,
}) {
  @override
  String toString() => 'LoginResult(userId: $userId, token: $token)';
}
