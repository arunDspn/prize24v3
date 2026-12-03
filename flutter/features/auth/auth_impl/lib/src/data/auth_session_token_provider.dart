import 'package:auth_api/auth_api.dart';
import 'package:auth_impl/src/data/store/auth_token_store.dart';
import 'package:auth_impl/src/di/auth_global_module.dart'
    show AuthImplGlobalModule;
import 'package:network_sdk_api/network_sdk_api.dart';

/// The auth feature's answer to the transport layer's [AuthTokenProvider]
/// port.
///
/// This is the ignition for the whole refresh lifecycle. Everything behind
/// [AuthSDK.handleAuthenticationFailed] — the single flight, the token
/// rotation, the sign-out on terminal failure — was fully implemented and
/// tested but unreachable, because nothing in a generated project ever
/// called it. This class, plus its registration in [AuthImplGlobalModule]
/// and the interceptor the network SDK installs, is what connects it to a
/// real `401`.
///
/// ## Why the SDK arrives as a provider
///
/// `LoginRepository -> HttpClient -> AuthTokenProvider -> AuthSDK ->
/// LoginRepository` is a dependency cycle. It is cut in the same place, and
/// the same way, as `AuthSDKImpl` cuts its own edge: the dependency is a
/// *provider* resolved on first use rather than an instance resolved at
/// registration. Unlike a late-binding setter, that is guaranteed to be
/// available the first time a `401` arrives — including on a cold start,
/// before any screen has mounted.
///
/// ## Why it delegates rather than reimplements
///
/// [onUnauthorized] is a one-line delegation on purpose. The transport must
/// not learn that a session is renewed by presenting a refresh token, nor
/// that concurrent failures collapse into one attempt. It asks "can I try
/// again?"; the SDK owns every part of the answer.
class AuthSessionTokenProvider(
  final AuthTokenStore _tokenStore,

  /// Resolved on first use — see the class doc for why this is not an
  /// [AuthSDK] instance.
  final AuthSDK Function() _sdk,
) implements AuthTokenProvider {
  @override
  Future<String?> get accessToken => _tokenStore.readAccessToken();

  @override
  Future<bool> onUnauthorized({required int statusCode, String? endpoint}) =>
      _sdk().handleAuthenticationFailed(
        statusCode: statusCode,
        endpoint: endpoint,
      );
}
