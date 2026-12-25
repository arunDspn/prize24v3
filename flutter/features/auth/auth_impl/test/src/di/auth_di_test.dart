import 'dart:async';

import 'package:auth_api/auth_api.dart';
import 'package:auth_impl/src/data/repositories/login_repository.dart';
import 'package:auth_impl/src/di/auth_container.dart';
import 'package:auth_impl/src/domain/usecases/login_usecase.dart';
import 'package:dependencies/di.dart' show GetIt;
import 'package:feature_sdk/feature_sdk.dart';
import 'package:flutter_test/flutter_test.dart';

/// A root holding only the types `auth_imports.dart` forwards.
GetIt _rootWithImports({AuthSDK? auth, LoginRepository? repository}) =>
    GetIt.asNewInstance()
      ..registerSingleton<IdentityService>(_FakeIdentityService())
      ..registerSingleton<AuthSDK>(auth ?? _FakeAuthSDK())
      ..registerSingleton<LoginRepository>(
        repository ?? _FakeLoginRepository(),
      );

void main() {
  test('the container resolves only what it registers or imports', () async {
    // Duration stands in for a root type auth does not import.
    final root = _rootWithImports()..registerSingleton(Duration.zero);
    final lease = FeatureContainer(
      'auth',
      root: root,
      build: buildAuthContainer,
    ).acquire();
    await lease.ready;

    expect(lease.get<Duration>, throwsStateError);

    await lease.release();
  });

  test(
    'the container builds from its imports and empties on release',
    () async {
      late GetIt child;
      final container = FeatureContainer(
        'auth',
        root: _rootWithImports(),
        build: (c, r) => buildAuthContainer(child = c, r),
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

  test("the container forwards the root's AuthSDK and repository", () async {
    final auth = _FakeAuthSDK();
    final repository = _FakeLoginRepository();
    final lease = FeatureContainer(
      'auth',
      root: _rootWithImports(auth: auth, repository: repository),
      build: buildAuthContainer,
    ).acquire();
    await lease.ready;

    expect(lease.get<AuthSDK>(), same(auth));
    expect(lease.get<LoginRepository>(), same(repository));
    expect(lease.get<LoginUseCase>(), isA<LoginUseCase>());

    await lease.release();
  });
}

class _FakeAuthSDK() implements AuthSDK {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeLoginRepository() implements LoginRepository {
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
