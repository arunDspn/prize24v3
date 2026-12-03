import 'package:auth_impl/src/data/datasources/login_remote_datasource.dart';
import 'package:auth_impl/src/data/models/login_result.dart';
import 'package:auth_impl/src/data/store/auth_token_store.dart';
import 'package:auth_impl/src/di/auth_global_module.dart'
    show AuthImplGlobalModule;
import 'package:network_sdk_api/network_sdk_api.dart';

/// Implementation of [LoginRemoteDataSource] backed by a REST API.
///
/// Registered **globally** by [AuthImplGlobalModule], not in the feature's
/// local scope. Token refresh is an app-lifetime concern driven by the
/// network layer, which runs long before and long after any auth screen; a
/// datasource that only exists while a screen is mounted cannot serve it.
///
/// Speaks the vendor-agnostic [HttpClient] port rather than a concrete
/// transport, so this datasource is unaffected by the project's
/// `networkLibrary` choice -- both `network_sdk_dio` and `network_sdk_http`
/// register an [HttpClient] implementation.
///
/// Every token write goes through [AuthTokenStore], which is the single
/// owner of the storage keys and of rotation ordering. This class never
/// names a storage key, and never writes one half of a pair: two
/// uncoordinated writers is how a rotated refresh token gets lost against a
/// rotate-on-every-use backend.
///
/// ## Why the session endpoints are auth-exempt
///
/// Every request that *establishes* or *renews* the session is marked
/// [AuthExemptRequest], so the transport neither attaches a bearer to it nor
/// treats its `401` as a lapsed session:
///
/// - A `401` from `/auth/login` means "wrong password". Refreshing on it
///   would find no refresh token, fail terminally, and sign the user out --
///   so a mistyped password would emit a session-expired event.
/// - A `401` from `/auth/refresh` (an expired or rejected refresh token,
///   which is exactly when it is most likely) would re-enter the single
///   flight it is already inside. `SessionRefresher`'s zone marker also
///   defends that case, but only that one, and it cannot express "do not
///   attach a stale bearer" at all.
///
/// `DELETE /auth/account` is deliberately **not** exempt: it is an ordinary
/// authenticated request, and a `401` on it should refresh and retry like
/// any other.
class LoginRemoteDataSourceImpl(
  final HttpClient _client,
  final AuthTokenStore _tokenStore,
) implements LoginRemoteDataSource {
  @override
  Future<LoginResult> login(String email, String password) async {
    final response = await _client.post(
      '/auth/login',
      body: {'email': email, 'password': password},
      options: AuthExemptRequest.options,
    );
    final data = response.dataAsMap!;
    await _persistSession(data);
    return LoginResult(
      userId: data['user_id'] as String,
      token: data['access_token'] as String,
    );
  }

  @override
  Future<LoginResult> register(String email, String password) async {
    final response = await _client.post(
      '/auth/register',
      body: {'email': email, 'password': password},
      options: AuthExemptRequest.options,
    );
    final data = response.dataAsMap!;
    await _persistSession(data);
    return LoginResult(
      userId: data['user_id'] as String,
      token: data['access_token'] as String,
    );
  }

  @override
  Future<bool> hasSession() async => (await _tokenStore.read()).canRefresh;

  @override
  Future<void> logout() => _tokenStore.clear();

  @override
  Future<bool> refreshToken() async {
    final stored = await _tokenStore.read();
    // Nothing to present: a definite "no session", not a transient failure,
    // so don't burn a network round trip discovering that.
    if (!stored.canRefresh) return false;

    try {
      final response = await _client.post(
        '/auth/refresh',
        body: {'refresh_token': stored.refreshToken},
        options: AuthExemptRequest.options,
      );
      final data = response.dataAsMap!;
      final accessToken = data['access_token'] as String?;
      final refreshToken = data['refresh_token'] as String?;
      if (accessToken == null || refreshToken == null) return false;

      // `rotate`, not `save`: it writes nothing when the user signed out or
      // signed in again while the request was in flight.
      return await _tokenStore.rotate(
        presented: stored.refreshToken!,
        accessToken: accessToken,
        refreshToken: refreshToken,
      );
    } on Object {
      return false;
    }
  }

  @override
  Future<bool> deleteAccount() async {
    await _client.delete('/auth/account');
    return true;
  }

  /// Persists the token pair from a sign-in response, and whether the
  /// session it starts is a [guest] one.
  ///
  /// A response that carries only an access token leaves nothing to renew
  /// with, so the pair is cleared rather than half-written -- a stale
  /// refresh token surviving a fresh sign-in is exactly the corruption the
  /// single-owner rule exists to prevent.
  Future<void> _persistSession(
    Map<String, dynamic> data, {
    bool guest = false,
  }) async {
    final accessToken = data['access_token'] as String?;
    final refreshToken = data['refresh_token'] as String?;

    if (accessToken == null || refreshToken == null) {
      await _tokenStore.clear();
      return;
    }

    await _tokenStore.save(
      accessToken: accessToken,
      refreshToken: refreshToken,
      guest: guest,
    );
  }
}
