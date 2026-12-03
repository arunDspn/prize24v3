import 'dart:async';

import 'package:app_utilities/app_utilities.dart';
import 'package:feature_sdk/feature_sdk.dart';
import 'package:p24/di/injector.dart';
import 'package:p24/host/initializers/initializer.dart';
import 'package:p24/host/services/deeplink_service.dart';
import 'package:p24/router/app_router.dart';

/// Whether a deeplink to [path] must wait for sign-in.
///
/// True when the page that owns [path] requires auth, or when no page in
/// [configs] claims it (an unknown path is treated as protected). A `:name`
/// segment in a `deeplinkPath` template matches any single segment.
bool deeplinkRequiresSignIn(String path, Iterable<PageConfig> configs) {
  final segments = _segments(path);
  for (final config in configs) {
    final template = _segments(config.deeplinkPath);
    if (template.length != segments.length) continue;
    var matches = true;
    for (var i = 0; i < template.length; i++) {
      if (!template[i].startsWith(':') && template[i] != segments[i]) {
        matches = false;
        break;
      }
    }
    if (matches) return config.requiresAuth;
  }
  return true;
}

List<String> _segments(String path) =>
    path.split('/').where((s) => s.isNotEmpty).toList();

/// Listens to `DeeplinkService` and navigates via [AppRouter].
///
/// Without `isAuthenticated` and `authChanges` every link navigates at once.
/// With them, a link whose page requires auth (or whose path no page claims)
/// is held while signed out and flushed when `authChanges` fires and the user
/// is authenticated. One link is held; a later one replaces it.
///
/// `deeplinkService` and `pageConfigs` default to the DI container and
/// `FeatureSDKRegistry`; tests inject doubles.
class DeeplinkInitializer({
  required final AppRouter _router,
  final bool Function()? _isAuthenticated,
  final Stream<Object?> Function()? _authChanges,
  final DeeplinkService? _deeplinkService,
  final Iterable<PageConfig> Function()? _pageConfigs,
}) extends Initializer {
  @override
  bool get canRunInParallel => true;

  @override
  InitializerCriticality get criticality => InitializerCriticality.degradable;

  StreamSubscription<Uri>? _linkSub;
  StreamSubscription<Object?>? _authSub;
  Uri? _pending;

  @override
  Future<InitializerResult> initialize() async {
    try {
      final service = _deeplinkService ?? getIt<DeeplinkService>();
      _linkSub = service.unifiedStream.listen(
        _onLink,
        onError: (Object e, StackTrace _) => _report('stream error: $e'),
      );
      final authChanges = _authChanges;
      if (authChanges != null) {
        _authSub = authChanges().listen(
          (_) => _flush(),
          onError: (Object e, StackTrace _) => _report('auth stream error: $e'),
        );
      }
      return const InitializerResult.success();
    } catch (e) {
      return InitializerResult.failure(e);
    }
  }

  bool get _gated => _isAuthenticated != null && _authChanges != null;

  void _onLink(Uri uri) {
    try {
      if (_gated && !_isAuthenticated!() && _mustWait(uri)) {
        _pending = uri;
        return;
      }
      _navigate(uri);
    } catch (e) {
      _report('link $uri dropped: $e');
    }
  }

  bool _mustWait(Uri uri) {
    final configs =
        _pageConfigs?.call() ??
        FeatureSDKRegistry.instance.enabledPageConfigurations.values;
    return deeplinkRequiresSignIn(uri.path, configs);
  }

  void _flush() {
    try {
      final pending = _pending;
      if (pending == null || !_isAuthenticated!()) return;
      _pending = null;
      // After the other sign-in listeners: the host's redirect off the auth
      // shell must be issued first, so the held link is the last navigation.
      Timer.run(() => _navigate(pending));
    } catch (e) {
      _report('held link dropped: $e');
    }
  }

  void _navigate(Uri uri) {
    final path = uri.path.startsWith('/') ? uri.path : '/${uri.path}';
    final target = uri.hasQuery ? '$path?${uri.query}' : path;
    unawaited(
      _router
          .navigatePath(target)
          .catchError(
            (Object e) => _report('navigation to $target failed: $e'),
          ),
    );
  }

  void _report(String message) {
    if (!getIt.isRegistered<Log>()) return;
    getIt<Log>().consoleLazy(
      () => '[DeeplinkInitializer] $message',
      type: LogType.error,
    );
  }

  @override
  Future<bool> dispose() async {
    // Not awaited: cancelling a broadcast subscription needs no wait, and a
    // widget test's fake-async zone never completes the returned future.
    unawaited(_linkSub?.cancel());
    unawaited(_authSub?.cancel());
    return true;
  }
}
