import 'package:auth_api/auth_api.dart';
import 'package:auth_impl/src/auth_sdk_impl.dart';
import 'package:auth_impl/src/data/auth_session_token_provider.dart';
import 'package:auth_impl/src/data/store/secure_auth_token_store.dart';
import 'package:feature_sdk/feature_sdk.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:network_sdk_api/network_sdk_api.dart';

import '../../support/fakes.dart';

/// Proves the auth half of the seam the network SDK plugs into: that
/// `AuthTokenProvider`, resolved by the transport, really reaches the SDK's
/// refresh lifecycle and the persisted token pair.
///
/// Before this existed, `AuthSDK.handleAuthenticationFailed` was fully
/// implemented, single-flight and tested — and nothing anywhere called it,
/// so a generated app never refreshed a lapsed access token and never sent a
/// bearer.
void main() {
  late InMemoryAppStorage storage;
  late SecureAuthTokenStore tokenStore;
  late FakeLoginRepository repository;
  late AuthSDKImpl sdk;
  late AuthSessionTokenProvider provider;

  setUp(() async {
    // The provider reads through the *real* store over an in-memory storage,
    // so the key handling under test is the shipped one.
    storage = InMemoryAppStorage();
    tokenStore = SecureAuthTokenStore(FakeStorageProvider(storage));
    await tokenStore.save(accessToken: 'access-0', refreshToken: 'refresh-0');

    repository = FakeLoginRepository();

    FeatureSDKRegistry.instance.clear();
    sdk = AuthSDKImpl.create(repository: () => repository);

    // Exactly the shape AuthImplGlobalModule registers: the store by
    // instance, the SDK by provider.
    provider = AuthSessionTokenProvider(tokenStore, () => sdk);
  });

  tearDown(() async {
    await sdk.dispose();
    FeatureSDKRegistry.instance.clear();
  });

  group('accessToken', () {
    test('reads the persisted bearer', () async {
      expect(await provider.accessToken, 'access-0');
    });

    test('answers null once the session is cleared, so a signed-out app '
        'stops attaching bearer material', () async {
      await tokenStore.clear();
      expect(await provider.accessToken, isNull);
    });

    test('picks up a rotated token without being re-created', () async {
      await tokenStore.save(accessToken: 'access-1', refreshToken: 'refresh-1');
      expect(await provider.accessToken, 'access-1');
    });
  });

  group('onUnauthorized', () {
    test('drives a real refresh and reports that the request may be '
        'replayed', () async {
      final renewed = await provider.onUnauthorized(
        statusCode: 401,
        endpoint: '/profile',
      );

      expect(renewed, isTrue);
      expect(repository.refreshCallCount, 1);
      expect(sdk.currentStatus, AuthStatus.authenticated);
    });

    test(
      'reports the failing endpoint through AuthenticationFailedEvent',
      () async {
        final events = <AuthEvent>[];
        sdk.addAuthEventListener(events.add);

        await provider.onUnauthorized(statusCode: 401, endpoint: '/orders');

        expect(
          events.whereType<AuthenticationFailedEvent>().single,
          isA<AuthenticationFailedEvent>()
              .having((e) => e.statusCode, 'statusCode', 401)
              .having((e) => e.endpoint, 'endpoint', '/orders'),
        );
      },
    );

    test('answers false and signs the session out when the refresh is '
        'terminal', () async {
      repository.onRefresh = () async => false;

      final renewed = await provider.onUnauthorized(statusCode: 401);

      expect(renewed, isFalse);
      expect(repository.logoutCallCount, 1);
      expect(sdk.currentStatus, AuthStatus.unauthenticated);
    });

    test(
      'collapses a burst of concurrent 401s into a single refresh',
      () async {
        final results = await Future.wait(
          List.generate(
            10,
            (i) => provider.onUnauthorized(statusCode: 401, endpoint: '/r$i'),
          ),
        );

        expect(results, everyElement(isTrue));
        expect(repository.refreshCallCount, 1);
      },
    );
  });

  group('re-entrancy: the refresh request itself receiving a 401', () {
    test('answers false immediately instead of joining the flight it is '
        'already inside, and starts no second refresh', () async {
      // Simulates the transport-level exemption having been forgotten: the
      // refresh call itself 401s and the interceptor calls back in.
      var reentrantResult = true;

      repository.onRefresh = () async {
        reentrantResult = await provider.onUnauthorized(
          statusCode: 401,
          endpoint: '/auth/refresh',
        );
        return false;
      };

      final renewed = await provider
          .onUnauthorized(statusCode: 401, endpoint: '/profile')
          .timeout(
            const Duration(seconds: 2),
            onTimeout: () => fail(
              'onUnauthorized deadlocked: the refresh request re-entered the '
              'single flight it was already inside.',
            ),
          );

      expect(renewed, isFalse);
      expect(reentrantResult, isFalse);
      // The re-entrant call answered from the zone marker; it never reached
      // the repository a second time.
      expect(repository.refreshCallCount, 1);
    });
  });

  group('the seam itself', () {
    test('is an AuthTokenProvider, so the transport never names the auth '
        'feature', () {
      expect(provider, isA<AuthTokenProvider>());
    });
  });
}
