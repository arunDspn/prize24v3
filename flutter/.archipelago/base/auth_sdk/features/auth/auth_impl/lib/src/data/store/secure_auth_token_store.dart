import 'package:auth_impl/src/data/store/auth_token_store.dart';
import 'package:storage_sdk_api/storage_sdk_api.dart';

/// [AuthTokenStore] backed by the unified storage SDK's secure, user-scoped
/// namespace (Keychain/Secure Enclave on iOS, Keystore-backed encryption on
/// Android) — swept automatically on logout via `clearAllUserScoped()`
/// rather than a manual clear call. See
/// `docs/plans/2026-08-30-storage-sdk-unification-design.md`.
///
/// The only implementation, on purpose. Tokens belong in secure storage and
/// nowhere else, and a second implementation (prefs, cache, database) would
/// turn that into something a reviewer has to notice rather than something
/// the type system enforces. Tests substitute a fake [AppStorage], not a
/// different store.
///
/// This class is the **only** place in `auth_impl` that names the
/// `access_token` / `refresh_token` / `session_kind` keys.
class SecureAuthTokenStore(StorageProvider storageProvider)
    implements AuthTokenStore {
  /// Key for the bearer token attached to authenticated requests.
  static const accessTokenKey = 'access_token';

  /// Key for the token used to obtain a new pair.
  static const refreshTokenKey = 'refresh_token';

  /// Key for the session kind. Holds [_guestKind] for a guest session and is
  /// absent for a full one.
  static const sessionKindKey = 'session_kind';

  static const _guestKind = 'guest';

  // Writes run one at a time: a pair is several storage calls, and a
  // sign-out interleaved with a rotation would leave half of each.
  Future<void> _lastWrite = Future<void>.value();

  Future<T> _serial<T>(Future<T> Function() write) {
    final result = _lastWrite.then((_) => write());
    _lastWrite = result.then<void>((_) {}, onError: (_) {});
    return result;
  }

  final AppStorage _storage = storageProvider.forNamespace(
    'auth',
    secure: true,
    scope: StorageScope.user,
  );

  @override
  Future<StoredTokens> read() async => StoredTokens(
    accessToken: await _storage.getString(accessTokenKey),
    refreshToken: await _storage.getString(refreshTokenKey),
    isGuest: await _storage.getString(sessionKindKey) == _guestKind,
  );

  @override
  Future<String?> readAccessToken() => _storage.getString(accessTokenKey);

  @override
  Future<void> save({
    required String accessToken,
    required String refreshToken,
    bool guest = false,
  }) => _serial(() async {
    // A crash between the writes must never leave guest tokens labelled as a
    // full session: mark a guest before its tokens, unmark after a full
    // session's tokens.
    if (guest) await _storage.setString(sessionKindKey, _guestKind);
    await _writePair(accessToken, refreshToken);
    if (!guest) await _storage.remove(sessionKindKey);
  });

  @override
  Future<bool> rotate({
    required String presented,
    required String accessToken,
    required String refreshToken,
  }) => _serial(() async {
    if (await _storage.getString(refreshTokenKey) != presented) return false;
    await _writePair(accessToken, refreshToken);
    return true;
  });

  @override
  Future<void> clear() => _serial(() async {
    await _storage.remove(accessTokenKey);
    await _storage.remove(refreshTokenKey);
    await _storage.remove(sessionKindKey);
  });

  Future<void> _writePair(String accessToken, String refreshToken) async {
    // Refresh token first — see [AuthTokenStore.save] for why the ordering
    // is part of the contract and not an implementation detail.
    await _storage.setString(refreshTokenKey, refreshToken);
    await _storage.setString(accessTokenKey, accessToken);
  }
}
