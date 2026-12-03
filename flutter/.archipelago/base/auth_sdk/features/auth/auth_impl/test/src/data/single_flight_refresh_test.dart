import 'dart:async';

import 'package:auth_api/auth_api.dart';
import 'package:auth_impl/src/auth_sdk_impl.dart';
import 'package:feature_sdk/feature_sdk.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fakes.dart';

/// The regression suite for the auth refresh lifecycle.
///
/// Covers the two defects that made refresh unusable in every generated
/// project: it could never succeed at all (the repository was wired by a
/// setter nothing called, from a screen that may never mount), and
/// concurrent 401s each ran their own failure path, turning one real failure
/// into several.
void main() {
  late FakeLoginRepository repository;
  late AuthSDKImpl sdk;

  setUp(() {
    repository = FakeLoginRepository();

    FeatureSDKRegistry.instance.clear();

    // One dependency, supplied exactly as the global DI module supplies it:
    // a provider, resolved on first use. No setter is called anywhere.
    sdk = AuthSDKImpl.create(repository: () => repository);
  });

  tearDown(() async {
    await sdk.dispose();
    FeatureSDKRegistry.instance.clear();
  });

  group('refresh before any screen has mounted', () {
    test('a 401 raised before AuthShellPage ever mounts still performs a real '
        'refresh and re-authenticates', () async {
      // Nothing has mounted, no local DI scope has been pushed, no setter
      // has been called. This is the exact state a cold start of a
      // signed-in user is in when its first authenticated request 401s --
      // and the state in which the old implementation returned `false`
      // without attempting anything, signing the user out.
      expect(sdk.currentStatus, AuthStatus.unknown);

      final refreshed = await sdk.handleAuthenticationFailed(
        statusCode: 401,
        endpoint: '/me',
      );

      expect(refreshed, isTrue);
      expect(repository.refreshCallCount, 1);
      expect(sdk.currentStatus, AuthStatus.authenticated);
    });

    test(
      'initialize() restores a persisted session without a network call',
      () async {
        await sdk.initialize();

        expect(sdk.currentStatus, AuthStatus.authenticated);
        expect(repository.refreshCallCount, 0);
      },
    );

    test(
      'initialize() reports unauthenticated when there is no session',
      () async {
        repository.session = false;

        await sdk.initialize();

        expect(sdk.currentStatus, AuthStatus.unauthenticated);
      },
    );
  });

  group('single flight', () {
    test('10 concurrent 401s produce exactly one refresh call', () async {
      final gate = Completer<void>();
      repository.onRefresh = () async {
        // Hold the attempt open so all ten callers are genuinely in flight
        // at the same time; without this the first could complete before the
        // tenth starts and the test would pass for the wrong reason.
        await gate.future;
        return true;
      };

      final results = Future.wait(
        List.generate(
          10,
          (i) => sdk.handleAuthenticationFailed(
            statusCode: 401,
            endpoint: '/resource/$i',
          ),
        ),
      );
      await Future<void>.delayed(Duration.zero);
      gate.complete();

      expect(await results, everyElement(isTrue));
      expect(repository.refreshCallCount, 1);
    });

    test('every waiter observes the same FAILED refresh, and the session is '
        'torn down exactly once', () async {
      final gate = Completer<void>();
      repository.onRefresh = () async {
        await gate.future;
        return false;
      };

      sdk.loginSuccess(userId: 'u1');

      final events = <AuthEvent>[];
      sdk.addAuthEventListener(events.add);

      final results = Future.wait(
        List.generate(
          10,
          (i) => sdk.handleAuthenticationFailed(
            statusCode: 401,
            endpoint: '/resource/$i',
          ),
        ),
      );
      await Future<void>.delayed(Duration.zero);
      gate.complete();

      // The old implementation returned `false` to the nine losers of the
      // race regardless of the real outcome; every caller now sees the
      // same real answer.
      expect(await results, everyElement(isFalse));
      expect(repository.refreshCallCount, 1);

      // The consequences live inside the shared attempt, so they happen
      // once no matter how many callers there were.
      expect(events.whereType<TokenRefreshFailedEvent>(), hasLength(1));
      expect(events.whereType<AuthLogoutEvent>(), hasLength(1));
      expect(
        events.whereType<AuthLogoutEvent>().single.reason,
        LogoutReason.sessionExpired,
      );
      expect(repository.logoutCallCount, 1);
      expect(sdk.currentStatus, AuthStatus.unauthenticated);

      // AuthenticationFailedEvent is per failing request, deliberately:
      // ten requests really did fail.
      expect(events.whereType<AuthenticationFailedEvent>(), hasLength(10));
    });

    test(
      'a later 401 starts a NEW refresh once the first has settled',
      () async {
        await sdk.handleAuthenticationFailed(statusCode: 401);
        await sdk.handleAuthenticationFailed(statusCode: 401);

        // Single-flight collapses *concurrent* attempts; it must not memoize
        // one refresh forever, or a genuinely stale token could never
        // recover.
        expect(repository.refreshCallCount, 2);
      },
    );

    test(
      'a throwing refresh is reported and signs out, and never escapes',
      () async {
        repository.onRefresh = () async => throw StateError('boom');

        final events = <AuthEvent>[];
        sdk.addAuthEventListener(events.add);

        final refreshed = await sdk.handleAuthenticationFailed(statusCode: 401);

        expect(refreshed, isFalse);
        expect(
          events.whereType<TokenRefreshFailedEvent>().single.error,
          isA<StateError>(),
        );
        expect(sdk.currentStatus, AuthStatus.unauthenticated);
      },
    );
  });

  group('re-entrancy', () {
    test('a 401 raised by the refresh request itself does not deadlock the '
        'in-flight refresh', () async {
      // The failure path a wired interceptor makes reachable: the refresh
      // endpoint answers 401 on its own failure modes (expired/rejected
      // refresh token -- exactly when it is most likely), the interceptor
      // calls handleAuthenticationFailed, and that joins the single flight
      // it is already inside. Without the re-entrancy guard this awaits
      // itself forever.
      var reentrantResult = true;
      repository.onRefresh = () async {
        reentrantResult = await sdk.handleAuthenticationFailed(
          statusCode: 401,
          endpoint: '/auth/refresh',
        );
        return false;
      };

      final refreshed = await sdk
          .handleAuthenticationFailed(statusCode: 401)
          .timeout(const Duration(seconds: 5));

      expect(refreshed, isFalse);
      expect(reentrantResult, isFalse);
      // The re-entrant call answered immediately instead of starting a
      // second attempt.
      expect(repository.refreshCallCount, 1);
      expect(sdk.currentStatus, AuthStatus.unauthenticated);
    });
  });

  group('logout', () {
    test('discards the session credentials, not just the status', () async {
      sdk.loginSuccess(userId: 'u1');

      await sdk.logout();

      expect(repository.logoutCallCount, 1);
      expect(sdk.currentStatus, AuthStatus.unauthenticated);
      expect(sdk.isAuthenticated, isFalse);
    });
  });

  group('requireAuthentication', () {
    test('publishes the gate and never navigates', () async {
      sdk.loginSuccess(userId: 'u1');

      final statuses = <AuthStatus>[];
      sdk.statusStream.listen(statuses.add);

      // Takes no BuildContext at all: the replacement for launchAuthFlow
      // cannot reach the router even in principle, so it cannot bypass a
      // route guard.
      sdk.requireAuthentication();
      await Future<void>.delayed(Duration.zero);

      expect(sdk.currentStatus, AuthStatus.unauthenticated);
      expect(statuses, [AuthStatus.unauthenticated]);
    });
  });
}
