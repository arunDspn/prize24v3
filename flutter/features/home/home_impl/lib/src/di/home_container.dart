import 'package:dependencies/di.dart';
import 'package:feature_sdk/feature_sdk.dart';
import 'package:home_impl/src/data/firebase_catalog_service.dart';
import 'package:home_impl/src/data/firebase_loyalty_service.dart';
import 'package:home_impl/src/di/home_imports.dart';
import 'package:home_impl/src/di/injector.dart';
import 'package:home_impl/src/domain/catalog_service.dart';
import 'package:home_impl/src/domain/loyalty_service.dart';

/// Home's own DI container (ADR-039).
///
/// A child GetIt built when `HomeShellPage` takes the first lease and torn
/// down after the last release. It holds home's local registrations plus
/// the root types forwarded by [importHomeGlobals].
final homeContainer = FeatureContainer(
  'home',
  root: GetIt.instance,
  build: buildHomeContainer,
);

/// Fills [child]: the imports first, then the generated local DI.
void buildHomeContainer(GetIt child, GetIt root) {
  importHomeGlobals(child, root);
  child.registerLazySingleton<CatalogService>(FirebaseCatalogService.new);
  child.registerLazySingleton<LoyaltyService>(FirebaseLoyaltyService.new);
  initHomeLocalDI(child);
}
