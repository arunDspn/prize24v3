import 'package:dependencies/auto_route.dart';
import 'package:flutter/widgets.dart';
import 'package:home_api/home_api.dart';
import 'package:home_impl/src/router/home_router.dart';

/// Implementation of [HomeSDK].
///
/// Registered as a lazy singleton by `HomeImplGlobalModule`, so it does not
/// exist until something resolves [HomeSDK]. Home's routes are declared by
/// `HomeManifest`, which is what the host reads at boot.
class HomeSDKImpl() implements HomeSDK {
  @override
  Future<void> launch(BuildContext context) => goToHome(context);

  @override
  Future<void> goToHome(BuildContext context) async {
    // Replace all routes with home so there's no back stack.
    await context.router.replaceAll([const HomeShellRoute()]);
  }

  @override
  Future<void> goToSection(BuildContext context, String sectionId) async {
    switch (sectionId) {
      case 'profile':
        await context.router.push(const ProfileRoute());
      case 'settings':
        await context.router.push(const SettingsRoute());
    }
  }
}
