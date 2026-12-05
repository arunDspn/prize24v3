import 'dart:async';

import 'package:auth_api/auth_api.dart';
import 'package:auth_impl/src/auth_sdk_impl.dart';
import 'package:auth_impl/src/data/firebase_identity_service.dart';
import 'package:auth_impl/src/data/repositories/firebase_login_repository.dart';
import 'package:auth_impl/src/data/repositories/login_repository.dart';
import 'package:dependencies/di.dart';

/// Auth stays eager because it restores the session before route selection.
class AuthImplGlobalModule() extends MicroPackageModule {
  @override
  FutureOr<void> init(GetItHelper gh) {
    final getIt = gh.getIt;
    getIt
      // di-global: shared server-validated identity for auth and role-aware home.
      ..registerLazySingleton<IdentityService>(
        FirebaseIdentityService.new,
        dispose: (identity) => identity.dispose(),
      )
      // di-global: generated AuthSDK session lifecycle uses this adapter.
      ..registerLazySingleton<LoginRepository>(
        () => FirebaseLoginRepository(getIt<IdentityService>()),
      )
      ..registerSingleton<AuthSDK>(
        AuthSDKImpl.create(repository: getIt.get<LoginRepository>),
      );
  }
}
