import 'dart:async';

import 'package:app_utilities/app_utilities.dart';
import 'package:dependencies/auto_route.dart';
import 'package:feature_sdk/feature_sdk.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logger/logger.dart' as pkg_logger;
import 'package:p24/di/injector.dart';
import 'package:p24/host/initializers/deeplink_initializer.dart';
import 'package:p24/host/services/deeplink_service.dart';
import 'package:p24/router/app_router.dart';

const _public = PageConfig(deeplinkPath: '/about');
const _protected = PageConfig(deeplinkPath: '/orders/:id', requiresAuth: true);
const _configs = [_public, _protected];

class _FakeRouter() implements AppRouter {
  final paths = <String>[];
  Exception? failWith;

  @override
  Future<dynamic> navigatePath(
    String path, {
    OnNavigationFailure? onFailure,
    bool includePrefixMatches = false,
  }) async {
    paths.add(path);
    if (failWith != null) throw failWith!;
    return null;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeService() implements DeeplinkService {
  final controller = StreamController<Uri>.broadcast();

  @override
  Stream<Uri> get unifiedStream => controller.stream;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

// Two turns: a flushed link navigates one timer after the auth event.
Future<void> _drain() async {
  await Future<void>.delayed(Duration.zero);
  await Future<void>.delayed(Duration.zero);
}

void main() {
  late _FakeRouter router;
  late _FakeService service;
  late StreamController<Object?> auth;
  var signedIn = false;

  Future<DeeplinkInitializer> start({bool gated = true}) async {
    final initializer = DeeplinkInitializer(
      router: router,
      isAuthenticated: gated ? () => signedIn : null,
      authChanges: gated ? () => auth.stream : null,
      deeplinkService: service,
      pageConfigs: () => _configs,
    );
    await initializer.initialize();
    return initializer;
  }

  setUp(() {
    router = _FakeRouter();
    service = _FakeService();
    auth = StreamController<Object?>.broadcast();
    signedIn = false;
    if (getIt.isRegistered<Log>()) getIt.unregister<Log>();
    getIt.registerSingleton<Log>(
      Log(pkg_logger.Logger(level: pkg_logger.Level.off)),
    );
  });

  group('deeplinkRequiresSignIn', () {
    test('matches a literal path using its requiresAuth', () {
      expect(deeplinkRequiresSignIn('/about', _configs), isFalse);
    });

    test('a :name segment matches any single segment', () {
      expect(deeplinkRequiresSignIn('/orders/42', _configs), isTrue);
      expect(deeplinkRequiresSignIn('/orders', _configs), isTrue);
      expect(deeplinkRequiresSignIn('/about/', _configs), isFalse);
    });

    test('an unknown path requires sign-in', () {
      expect(deeplinkRequiresSignIn('/nowhere', _configs), isTrue);
      expect(deeplinkRequiresSignIn('/about/extra', _configs), isTrue);
    });
  });

  group('DeeplinkInitializer', () {
    test('navigates to a public page while signed out', () async {
      await start();
      service.controller.add(Uri.parse('app://host/about'));
      await _drain();
      expect(router.paths, ['/about']);
    });

    test('holds a protected page until sign-in, then flushes', () async {
      await start();
      service.controller.add(Uri.parse('app://host/orders/7'));
      await _drain();
      expect(router.paths, isEmpty);

      auth.add(null); // still signed out
      await _drain();
      expect(router.paths, isEmpty);

      signedIn = true;
      auth.add(null);
      await _drain();
      expect(router.paths, ['/orders/7']);

      auth.add(null);
      await _drain();
      expect(router.paths, hasLength(1));
    });

    test('holds an unknown path until sign-in; the latest link wins', () async {
      await start();
      service.controller
        ..add(Uri.parse('app://host/nowhere'))
        ..add(Uri.parse('app://host/orders/9'));
      await _drain();
      signedIn = true;
      auth.add(null);
      await _drain();
      expect(router.paths, ['/orders/9']);
    });

    test('navigates at once without auth callbacks', () async {
      await start(gated: false);
      service.controller.add(Uri.parse('app://host/orders/7'));
      await _drain();
      expect(router.paths, ['/orders/7']);
    });

    test('keeps the query string', () async {
      await start();
      service.controller.add(Uri.parse('app://host/about?ref=mail&x=1'));
      await _drain();
      expect(router.paths, ['/about?ref=mail&x=1']);
    });

    test('a navigation failure does not throw', () async {
      router.failWith = Exception('boom');
      await start();
      service.controller.add(Uri.parse('app://host/about'));
      await _drain();
      expect(router.paths, ['/about']);
    });

    test('a stream error does not throw and later links still work', () async {
      await start();
      service.controller.addError(StateError('bad'));
      service.controller.add(Uri.parse('app://host/about'));
      await _drain();
      expect(router.paths, ['/about']);
    });

    test('dispose stops listening', () async {
      final initializer = await start();
      await initializer.dispose();
      service.controller.add(Uri.parse('app://host/about'));
      await _drain();
      expect(router.paths, isEmpty);
    });
  });
}
