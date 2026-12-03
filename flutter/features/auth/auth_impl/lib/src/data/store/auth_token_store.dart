import 'package:flutter/foundation.dart';

/// A stored access + refresh token pair.
@immutable
class const StoredTokens({
  /// The bearer token attached to authenticated requests, or `null` if none
  /// is stored.
  required final String? accessToken,

  /// The token used to obtain a new pair, or `null` if none is stored.
  required final String? refreshToken,

  /// Whether the pair belongs to a guest session.
  ///
  /// `false` when no kind is stored, so tokens written before the kind was
  /// persisted read as a full session.
  final bool isGuest = false,
}) {
  /// Whether a refresh is even possible.
  ///
  /// Check this before calling the refresh endpoint: with no refresh token
  /// there is nothing to present, and the request would 401 for a reason
  /// that has nothing to do with the session being invalid.
  bool get canRefresh => refreshToken != null && refreshToken!.isNotEmpty;

  /// Deliberately omits both tokens — they are bearer material and must
  /// never reach a log line, a breadcrumb or a crash report.
  @override
  String toString() =>
      'StoredTokens(access: ${accessToken == null ? 'none' : '<redacted>'}, '
      'refresh: ${refreshToken == null ? 'none' : '<redacted>'})';
}

/// The single owner of the persisted auth token keys.
///
/// ## Why this exists
///
/// Before this contract, the datasource wrote `access_token`/`refresh_token`
/// straight into secure storage on login, register, refresh and OTP verify.
/// Nothing owned *rotation semantics*, so with a rotating-refresh backend
/// (rotate-on-every-use — the common, more secure pattern) whichever writer
/// ran last won, and a rotated refresh token could be silently lost.
///
/// Everything that persists tokens goes through this interface, and exactly
/// one implementation (`SecureAuthTokenStore`) touches the underlying keys.
/// That makes "who can corrupt the token pair?" a structural answer rather
/// than a code-review question.
///
/// See `test/src/data/store/auth_token_store_single_writer_test.dart`, which
/// fails if any other file in the package names those key strings.
abstract interface class AuthTokenStore() {
  /// Reads the current pair. Missing values come back as `null`, never as
  /// an exception.
  Future<StoredTokens> read();

  /// Reads just the access token — the hot path for attaching a bearer.
  Future<String?> readAccessToken();

  /// Starts a session: writes its pair and its kind ([guest] or full),
  /// replacing whatever was stored.
  ///
  /// Implementations must persist the **refresh** token first. If the
  /// process dies between the two writes, that ordering leaves a live
  /// refresh token with a stale access token, which the next 401 recovers
  /// from. The opposite ordering leaves a usable access token and a dead
  /// refresh token, which strands the session the moment the access token
  /// lapses, with no way back.
  Future<void> save({
    required String accessToken,
    required String refreshToken,
    bool guest = false,
  });

  /// Rotates the pair of the session that presented [presented], keeping its
  /// kind.
  ///
  /// Writes nothing and returns `false` when [presented] is no longer the
  /// stored refresh token: the session was signed out or replaced while the
  /// refresh request was in flight, and a late answer must not bring the old
  /// session back or overwrite the new one. Implementations must make the
  /// check and the write one step that no [save] or [clear] can interleave
  /// with.
  Future<bool> rotate({
    required String presented,
    required String accessToken,
    required String refreshToken,
  });

  /// Clears both tokens and the session kind.
  ///
  /// Called on sign-out and whenever a refresh terminally fails, so no
  /// bearer material outlives the session it belonged to.
  Future<void> clear();
}
