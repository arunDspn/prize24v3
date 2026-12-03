import 'package:dependencies/auto_route.dart';
import 'package:feature_sdk/feature_sdk.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:router_registry/router_registry.dart';

part 'app_router.gr.dart';

/// Main app router that combines routes from all feature manifests.
///
/// Routes are registered dynamically via the [RouteRegistry] during pre-launch
/// initialization. Each feature manifest registers its routes before the app
/// starts.
///
/// Usage:
/// ```dart
/// MaterialApp.router(
///   routerConfig: getIt<AppRouter>().config(),
/// )
/// ```
@AutoRouterConfig(replaceInRouteName: 'Page,Route')
class AppRouter(final RouteRegistry _registry) extends RootStackRouter {
  @override
  RouteType get defaultRouteType => appRouteType;

  @override
  List<AutoRoute> get routes => [
    // Feature routes registered via RouteRegistry.
    // Initial route is determined by deepLinkBuilder based on app state.
    ..._registry.routes,
  ];

  /// Returns the initial path based on app state.
  ///
  /// Resolved from registered features' [InitialPathClaim]s — the router
  /// knows no feature types. Add a starter feature (or your own) and it
  /// takes part automatically; no router edits needed.
  String get initialPath => FeatureSDKRegistry.instance.resolveInitialPath();
}

/// The default page transition for every route that sets no `type`.
///
/// auto_route 11.2's `RouteType.material()` builds its route from the
/// `material_ui` package, which has its own `Theme` and never sees the app's
/// `ThemeData`, so the transition fades through a light fallback surface in
/// dark mode. This transition is built from `flutter/widgets` and reads the
/// scaffold colour from the app theme instead.
///
/// It follows the Android push: the new page slides in from a quarter of the
/// width while fading in, the page below slides a quarter out. With reduced
/// motion on it is a plain short fade. The system back-gesture preview is not
/// available on this route type.
///
/// iOS and macOS keep the Cupertino route (edge-swipe back included), which
/// paints no foreign fill.
RouteType get appRouteType => switch (defaultTargetPlatform) {
  TargetPlatform.iOS || TargetPlatform.macOS => const RouteType.cupertino(),
  _ => _customRouteType,
};

final _customRouteType = RouteType.custom(
  transitionsBuilder: (context, animation, secondaryAnimation, child) =>
      _AppRouteTransition(
        animation: animation,
        secondaryAnimation: secondaryAnimation,
        child: child,
      ),
  duration: _duration,
  reverseDuration: _duration,
);

const _duration = Duration(milliseconds: 450);

class const _AppRouteTransition({
  required final Animation<double> animation,
  required final Animation<double> secondaryAnimation,
  required final Widget child,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).scaffoldBackgroundColor;
    final surface = ColoredBox(color: color, child: child);

    if (MediaQuery.disableAnimationsOf(context)) {
      // 150 ms of the 450 ms route duration.
      return FadeTransition(
        opacity: animation.drive(CurveTween(curve: const Interval(0, 1 / 3))),
        child: surface,
      );
    }

    const curve = Curves.easeInOutCubicEmphasized;
    final direction = Directionality.of(context);
    // While this page is covered, a fixed backdrop fills the strip its slide
    // uncovers.
    return ListenableBuilder(
      listenable: secondaryAnimation,
      builder: (context, _) => ColoredBox(
        color: secondaryAnimation.value > 0 ? color : const Color(0x00000000),
        child: SlideTransition(
          textDirection: direction,
          position: secondaryAnimation
              .drive(CurveTween(curve: curve))
              .drive(Tween(begin: Offset.zero, end: const Offset(-0.25, 0))),
          child: SlideTransition(
            textDirection: direction,
            position: animation
                .drive(CurveTween(curve: curve))
                .drive(Tween(begin: const Offset(0.25, 0), end: Offset.zero)),
            child: FadeTransition(
              opacity: animation.drive(
                CurveTween(curve: const Interval(0, 0.75)),
              ),
              child: surface,
            ),
          ),
        ),
      ),
    );
  }
}
