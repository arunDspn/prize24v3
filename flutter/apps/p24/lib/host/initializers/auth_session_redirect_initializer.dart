import 'dart:async';

import 'package:auth_api/auth_api.dart';
import 'package:dependencies/auto_route.dart';
import 'package:p24/di/injector.dart';
import 'package:p24/host/initializers/initializer.dart';

/// Leaves the auth shell once the user is signed in.
///
/// [AuthSDK] publishes [AuthStatus] and never navigates, and [AuthGuard] only
/// sends a signed-out user towards the shell. Nothing else moves a user off
/// the login page after a successful sign-in, so the host does it here: when
/// the session becomes authenticated while the router is under
/// [AuthGuard.authPath], replace the shell with [initialPath].
///
/// A pending deeplink navigates on its own. Whichever of the two runs second
/// finds the router already off the shell, or lands on the deeplink last.
class AuthSessionRedirectInitializer({
  required final StackRouter router,
  required final String Function() initialPath,
  final AuthSDK? authSDK,
}) extends Initializer {
  @override
  bool get canRunInParallel => true;

  @override
  InitializerCriticality get criticality => InitializerCriticality.degradable;

  StreamSubscription<AuthStatus>? _subscription;

  @override
  Future<InitializerResult> initialize() async {
    try {
      final sdk = authSDK ?? getIt<AuthSDK>();
      _subscription = sdk.statusStream.listen((_) {
        if (sdk.isAuthenticated) {
          _leaveAuthShell();
        } else if (sdk.currentStatus == AuthStatus.unauthenticated &&
            !router.currentPath.startsWith(AuthGuard.authPath)) {
          unawaited(
            router.replacePath(AuthGuard.authPath).catchError((_) => null),
          );
        }
      });
      return const InitializerResult.success();
    } catch (e) {
      return InitializerResult.failure(e);
    }
  }

  void _leaveAuthShell() {
    if (!router.currentPath.startsWith(AuthGuard.authPath)) return;
    final target = initialPath();
    // A claim that still points at the shell would loop.
    if (target.startsWith(AuthGuard.authPath)) return;
    // Fire-and-forget; a failed navigation leaves the user where they are.
    unawaited(router.replacePath(target).catchError((_) => null));
  }

  @override
  Future<bool> dispose() async {
    // Not awaited: cancelling a broadcast subscription needs no wait, and a
    // widget test's fake-async zone never completes the returned future.
    unawaited(_subscription?.cancel());
    return true;
  }
}
