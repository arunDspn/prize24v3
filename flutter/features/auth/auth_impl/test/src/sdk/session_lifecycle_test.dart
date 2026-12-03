import 'dart:async';

import 'package:auth_api/auth_api.dart';
import 'package:auth_impl/src/auth_sdk_impl.dart';
import 'package:feature_sdk/feature_sdk.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../support/fakes.dart';

/// Session kind across restart and refresh, and a refresh that outlives the
/// session it started in.
void main() {
  late FakeLoginRepository repository;
  late AuthSDKImpl sdk;

  AuthSDKImpl newSdk() {
    FeatureSDKRegistry.instance.clear();
    return AuthSDKImpl.create(repository: () => repository);
  }

  /// A new SDK over the same stored session: what an app restart looks like.
  Future<void> restart() async {
    await sdk.dispose();
    sdk = newSdk();
    await sdk.initialize();
  }

  setUp(() {
    repository = FakeLoginRepository(session: false);
    sdk = newSdk();
  });

  tearDown(() async {
    await sdk.dispose();
    FeatureSDKRegistry.instance.clear();
  });

  group('session kind', () {
    test('a full session restores as authenticated', () async {
      await repository.login('a@b.c', 'pw');
      sdk.loginSuccess(userId: 'user_1');

      await restart();

      expect(sdk.currentStatus, AuthStatus.authenticated);
    });
  });

  group('a refresh that outlives its session', () {
    late Completer<bool> response;

    setUp(() async {
      await repository.login('a@b.c', 'pw');
      sdk.loginSuccess(userId: 'user_1');

      response = Completer<bool>();
      repository.onRefresh = () => response.future;
    });

    test('sign-out during the refresh stays signed out', () async {
      final refresh = sdk.handleAuthenticationFailed(statusCode: 401);
      await sdk.logout();

      final events = <AuthEvent>[];
      sdk.addAuthEventListener(events.add);
      response.complete(true);

      expect(await refresh, isFalse);
      expect(sdk.currentStatus, AuthStatus.unauthenticated);
      expect(repository.session, isFalse);
      expect(events, isEmpty);
    });

    test('sign-in during the refresh keeps the new session', () async {
      final refresh = sdk.handleAuthenticationFailed(statusCode: 401);
      await sdk.logout();
      await repository.login('c@d.e', 'pw');
      sdk.loginSuccess(userId: 'user_2');

      final events = <AuthEvent>[];
      sdk.addAuthEventListener(events.add);
      // The stale request fails: it must not sign the new session out.
      response.complete(false);

      expect(await refresh, isFalse);
      expect(sdk.currentStatus, AuthStatus.authenticated);
      expect(repository.session, isTrue);
      expect(events, isEmpty);
    });
  });
}
