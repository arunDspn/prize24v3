import 'dart:async';

import 'package:dependencies/di.dart';
import 'package:feature_sdk/feature_sdk.dart';
import 'package:home_api/home_api.dart';
import 'package:home_impl/src/home_manifest.dart';
import 'package:home_impl/src/home_sdk_impl.dart';

/// Manual global module for home_impl package.
///
/// Registers [HomeManifest] with [FeatureSDKRegistry] so pre-launch can
/// build home's routes, and [HomeSDK] as a lazy singleton, so `HomeSDKImpl`
/// is built only when something resolves the port.
///
/// Usage in main app:
/// ```dart
/// @InjectableInit(
///   externalPackageModulesBefore: [
///     ExternalModule(HomeImplGlobalModule),
///   ],
/// )
/// ```
class HomeImplGlobalModule() extends MicroPackageModule {
  @override
  FutureOr<void> init(GetItHelper gh) {
    FeatureSDKRegistry.instance.register(const HomeManifest());
    gh.lazySingleton<HomeSDK>(HomeSDKImpl.new);
  }
}
