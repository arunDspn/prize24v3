import 'package:dependencies/auto_route.dart';
import 'package:feature_sdk/feature_sdk.dart';
import 'package:home_impl/src/router/home_router.dart';
import 'package:router_registry/router_registry.dart';

/// Home's boot-time declaration: its routes and its fallback claim on the
/// app's initial path.
///
/// Const and dependency-free. What home does lives in `HomeSDKImpl`, a lazy
/// singleton behind `HomeSDK`, so declaring `/home` costs one route
/// descriptor at startup and entering home is what builds home.
class const HomeManifest()
    extends FeatureManifest
    implements InitialPathProvider {
  @override
  InitialPathClaim get initialPathClaim =>
      InitialPathClaim(priority: 100, resolve: () => '/home');

  @override
  void registerRoutes(RouteRegistry registry) {
    registry.register([
      AutoRoute(
        page: HomeShellRoute.page,
        path: '/home',
        children: [
          AutoRoute(page: HomeRoute.page, path: '', initial: true),
          AutoRoute(page: ProfileRoute.page, path: 'profile'),
          AutoRoute(page: ProgressRoute.page, path: 'visits'),
          AutoRoute(page: RewardsRoute.page, path: 'rewards'),
          AutoRoute(page: FollowingRoute.page, path: 'following'),
          AutoRoute(
            page: ShopMessagingRoute.page,
            path: 'shops/:shopId/messaging',
          ),
          AutoRoute(
            page: BroadcastComposerRoute.page,
            path: 'shops/:shopId/broadcast',
          ),
          AutoRoute(page: AuditRoute.page, path: 'audit'),
          AutoRoute(page: GiftPickerRoute.page, path: 'shops/:shopId/gifts'),
          AutoRoute(
            page: GiftShopRoute.page,
            path: 'libraries/:libraryId/buckets/:bucketId/shops',
          ),
          AutoRoute(page: CheckInRoute.page, path: 'shops/:shopId/check-in'),
          AutoRoute(page: SettingsRoute.page, path: 'settings'),
          AutoRoute(page: CatalogRoute.page, path: 'catalog/:section'),
          AutoRoute(
            page: AddStaffScannerRoute.page,
            path: 'shops/:shopId/add-staff',
          ),
        ],
      ),
    ]);
  }
}
