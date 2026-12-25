import 'package:dependencies/auto_route.dart';
import 'package:home_impl/src/presentation/catalog/catalog_page.dart';
import 'package:home_impl/src/presentation/home/home_page.dart';
import 'package:home_impl/src/presentation/home_shell_page.dart';
import 'package:home_impl/src/presentation/loyalty/check_in_page.dart';
import 'package:home_impl/src/presentation/loyalty/progress_page.dart';
import 'package:home_impl/src/presentation/messaging/audit_page.dart';
import 'package:home_impl/src/presentation/messaging/followers_page.dart';
import 'package:home_impl/src/presentation/profile/profile_page.dart';
import 'package:home_impl/src/presentation/rewards/gift_picker_page.dart';
import 'package:home_impl/src/presentation/rewards/reward_lists.dart';
import 'package:home_impl/src/presentation/settings/settings_page.dart';
import 'package:home_impl/src/presentation/staff/add_staff_scanner_page.dart';

part 'home_router.gr.dart';

/// Router configuration for home feature.
@AutoRouterConfig()
class HomeRouter() extends RootStackRouter {
  @override
  List<AutoRoute> get routes => [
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
  ];
}
