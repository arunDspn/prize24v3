import 'dart:async';

import 'package:auth_api/src/auth_sdk.dart';
import 'package:dependencies/auto_route.dart';

/// Blocks entry to a route unless the user is authenticated, redirecting to
/// the auth flow otherwise.
///
/// ## Why the guard, and not the SDK, does the redirecting
///
/// [AuthSDK] used to expose `launchAuthFlow(BuildContext)`, which called
/// `context.router.replaceAll([AuthShellRoute()])` from inside feature code.
/// That bypassed any guard a project installed — the guard never got asked,
/// and the back stack was wiped without the router's involvement. The SDK
/// now only publishes state ([AuthSDK.requireAuthentication]); this guard is
/// the single authority on *where* a gated user lands.
///
/// ## Installing it
///
/// `RouteRegistry.register` passes `AutoRoute`s through to the app router
/// untouched, so a feature attaches the guard to the routes it wants gated
/// in its own `registerRoutes`:
///
/// ```dart
/// @override
/// void registerRoutes(RouteRegistry registry) {
///   final authGuard = AuthGuard(GetIt.I<AuthSDK>());
///
///   registry.register([
///     AutoRoute(page: HomeRoute.page, path: '/home', guards: [authGuard]),
///   ]);
/// }
/// ```
///
/// It lives in `auth_api` rather than `auth_impl` deliberately: a feature
/// that gates on auth already depends on the contract package, and must not
/// be made to depend on the implementation just to protect a route.
///
/// This is defence in depth rather than the primary gate — `AuthSDK`'s
/// `InitialPathClaim` already keeps an unauthenticated user from *launching*
/// into a protected route. The guard covers what the claim cannot: a deep
/// link into a protected route while the app is already running, and a
/// session that expires mid-session.
class AuthGuard(final AuthSDK _authSDK) extends AutoRouteGuard {
  /// The path `AuthSDKImpl.registerRoutes` mounts the auth shell at.
  ///
  /// Redirection is by **path**, not by `PageRouteInfo`: a gated feature
  /// cannot name `AuthShellRoute` without depending on `auth_impl`, which
  /// is exactly the coupling this package exists to avoid.
  static const authPath = '/auth';

  @override
  void onNavigation(NavigationResolver resolver, StackRouter router) {
    if (_authSDK.isAuthenticated) {
      resolver.next();
      return;
    }

    // Publish the gate so anything subscribed to statusStream observes it.
    _authSDK.requireAuthentication();

    resolver.next(false);
    unawaited(router.navigatePath(authPath));
  }
}
