import 'dart:async';

import 'package:auth_api/auth_api.dart';
import 'package:auth_impl/src/auth_sdk_impl.dart';
import 'package:auth_impl/src/data/auth_session_token_provider.dart';
import 'package:auth_impl/src/data/datasources/login_remote_datasource.dart';
import 'package:auth_impl/src/data/datasources/login_remote_datasource_impl.dart';
import 'package:auth_impl/src/data/repositories/login_repository.dart';
import 'package:auth_impl/src/data/repositories/login_repository_impl.dart';
import 'package:auth_impl/src/data/store/auth_token_store.dart';
import 'package:auth_impl/src/data/store/secure_auth_token_store.dart';
import 'package:dependencies/di.dart';
import 'package:network_sdk_api/network_sdk_api.dart';
import 'package:storage_sdk_api/storage_sdk_api.dart';

/// Manual global module for auth_impl package.
///
/// Registers the app-wide auth surface: the [AuthSDK], the [LoginRepository]
/// and datasource behind it, the [AuthTokenStore] that owns the
/// persisted token keys, and the [AuthTokenProvider] the transport
/// layer resolves to attach a bearer and to recover from a `401`.
///
/// That last registration is what makes the refresh lifecycle *reachable*.
/// The SDK's `handleAuthenticationFailed` was fully implemented and tested
/// but nothing ever called it, so a generated app never refreshed a lapsed
/// token and never attached a bearer unless the project author wrote an
/// interceptor by hand.
///
/// The repository lives **here**, in the global scope, rather than in the
/// feature's local scope. Token refresh is driven by the network layer,
/// which runs long before and long after any auth screen; a repository that
/// only exists while `AuthShellPage` is mounted cannot serve it. The
/// previous design wired the repository from that page's `initState` via a
/// setter nothing ever called, so refresh could never succeed in any
/// generated project.
///
/// For the presentation-layer use cases (which genuinely are screen-scoped),
/// see `authContainer`.
///
/// Usage in main app:
/// ```dart
/// @InjectableInit(
///   externalPackageModulesBefore: [
///     ExternalModule(AuthImplGlobalModule),
///   ],
/// )
/// ```
class AuthImplGlobalModule() extends MicroPackageModule {
  @override
  FutureOr<void> init(GetItHelper gh) {
    final getIt = GetIt.instance;

    getIt
      // di-global: token refresh reads it with no auth screen mounted.
      ..registerLazySingleton<AuthTokenStore>(
        () => SecureAuthTokenStore(getIt<StorageProvider>()),
      )
      // di-global: backs the global LoginRepository below.
      ..registerLazySingleton<LoginRemoteDataSource>(
        () => LoginRemoteDataSourceImpl(
          getIt<HttpClient>(),
          getIt<AuthTokenStore>(),
        ),
      )
      // di-global: token refresh runs with no auth screen mounted.
      ..registerLazySingleton<LoginRepository>(
        () => LoginRepositoryImpl(getIt<LoginRemoteDataSource>()),
      )
      // The transport layer's view of the session. The network SDK's client
      // resolves this optionally and lazily, so registering it here is what
      // arms the bearer-attachment and 401-refresh path for every request
      // the app makes -- with no hand-written interceptor.
      //
      // Must be LAZY, and must take the SDK as a provider: the SDK is
      // registered below, and `LoginRepository -> HttpClient ->
      // AuthTokenProvider -> AuthSDK -> LoginRepository` is a cycle that
      // only deferred resolution breaks.
      // di-global: port the network layer resolves.
      ..registerLazySingleton<AuthTokenProvider>(
        () => AuthSessionTokenProvider(
          getIt<AuthTokenStore>(),
          getIt.get<AuthSDK>,
        ),
      );

    // Use eager singleton registration because the SDK self-registers
    // with FeatureSDKRegistry during create(). gh.singleton()/registerSingleton
    // are eager; never gh.lazySingleton()/@LazySingleton, which defers
    // creation until first access, after the pre-launch sweep has already
    // read the registry.
    //
    // The repository is passed as a *provider*, not an instance: resolving
    // it here would build the HTTP client, whose auth interceptor needs this
    // very SDK. Deferring the lookup breaks that cycle without a
    // late-binding setter, and unlike a setter it is guaranteed to resolve
    // the first time a 401 arrives.
    getIt.registerSingleton<AuthSDK>(
      AuthSDKImpl.create(repository: getIt.get<LoginRepository>),
    );
  }
}
