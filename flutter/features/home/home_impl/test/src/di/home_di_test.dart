import 'dart:async';

import 'package:auth_api/auth_api.dart';
import 'package:dependencies/di.dart' show GetIt, GetItHelper;
import 'package:feature_sdk/feature_sdk.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:home_api/home_api.dart';
import 'package:home_impl/src/di/home_container.dart';
import 'package:home_impl/src/di/home_global_module.dart';
import 'package:home_impl/src/home_manifest.dart';

void main() {
  setUp(FeatureSDKRegistry.instance.clear);
  tearDown(FeatureSDKRegistry.instance.clear);

  test('the global module registers the manifest and a lazy SDK', () {
    final root = GetIt.asNewInstance();
    HomeImplGlobalModule().init(GetItHelper(root));

    expect(FeatureSDKRegistry.instance.manifests.single, isA<HomeManifest>());
    expect(root.checkLazySingletonInstanceExists<HomeSDK>(), isFalse);
    root<HomeSDK>();
    expect(root.checkLazySingletonInstanceExists<HomeSDK>(), isTrue);
  });

  test('the container resolves only what it registers or imports', () async {
    // Duration stands in for a root type home does not import.
    final root = GetIt.asNewInstance()..registerSingleton(Duration.zero);
    final lease = FeatureContainer(
      'home',
      root: root,
      build: buildHomeContainer,
    ).acquire();
    await lease.ready;

    expect(lease.get<Duration>, throwsStateError);

    await lease.release();
  });

  test(
    'the container builds from its imports and empties on release',
    () async {
      // A root with only the types home_imports.dart forwards.
      final root = GetIt.asNewInstance()
        ..registerSingleton<IdentityService>(_FakeIdentityService())
        ..registerSingleton<AuthSDK>(_FakeAuthSDK());
      late GetIt child;
      final container = FeatureContainer(
        'home',
        root: root,
        build: (c, r) => buildHomeContainer(child = c, r),
      );
      final lease = container.acquire();
      await lease.ready;

      // Builds the singletons the container owns, then resolves every
      // registration (factories too), so a missing import throws here.
      final owned = child.findAll<Object>(instantiateLazySingletons: true);
      child.findAll<Object>(
        instantiateLazySingletons: true,
        callFactories: true,
      );

      await lease.release();

      expect(container.debugSnapshot().built, isFalse);
      expect(child.findAll<Object>(), isEmpty);
      // A closable singleton the container owns needs `dispose:`.
      expect(
        [
          for (final o in owned)
            if (o is StreamController && !o.isClosed) o.runtimeType,
        ],
        isEmpty,
        reason: 'Register these with `dispose:` so the teardown closes them.',
      );
    },
  );

  test("the container forwards the root's AuthSDK", () async {
    final auth = _FakeAuthSDK();
    final root = GetIt.asNewInstance()
      ..registerSingleton<IdentityService>(_FakeIdentityService())
      ..registerSingleton<AuthSDK>(auth);
    final lease = FeatureContainer(
      'home',
      root: root,
      build: buildHomeContainer,
    ).acquire();
    await lease.ready;

    expect(lease.get<AuthSDK>(), same(auth));

    await lease.release();
  });
}

class _FakeAuthSDK() implements AuthSDK {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeIdentityService implements IdentityService {
  @override
  Stream<ShopAnnouncement> get announcements => const Stream.empty();
  @override
  Future<ShopAnnouncement?> initialAnnouncement() async => null;
  @override
  Future<bool> syncNotifications({bool requestPermission = false}) async =>
      false;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
