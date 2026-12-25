import 'dart:async';

import 'package:auth_api/auth_api.dart';
import 'package:dependencies/auto_route.dart';
import 'package:dependencies/state.dart';
import 'package:feature_sdk/feature_sdk.dart';
import 'package:home_impl/src/di/home_container.dart';
import 'package:home_impl/src/domain/catalog_service.dart';
import 'package:home_impl/src/domain/loyalty_service.dart';
import 'package:home_impl/src/l10n/home_translations.g.dart';
import 'package:home_impl/src/presentation/identity/bloc/identity_cubit.dart';
import 'package:home_impl/src/router/home_router.dart';
import 'package:locale_core/locale_core.dart' as app_l10n;
import 'package:material_ui/material_ui.dart';

/// Shell page for home feature.
///
/// This serves as the container for nested home routes (dashboard, profile,
/// settings) and holds a lease on home's container for their lifetime.
///
/// ## Dependency Injection
///
/// The shell takes a lease on [homeContainer] in `initState` and releases it
/// in `dispose`. The container is built by the first lease and torn down
/// after the last release (ADR-039). `HomeSDK` itself is a lazy singleton in
/// the app root, registered by `HomeImplGlobalModule`. The child pages get
/// what they need from outside home through [HomeScope], filled from the
/// lease.
///
/// ## Scoped Localization
///
/// The shell syncs the home-specific locale with the global locale via slang.
@RoutePage()
class const HomeShellPage({super.key}) extends StatefulWidget {
  @override
  State<HomeShellPage> createState() => _HomeShellPageState();
}

class _HomeShellPageState()
    extends State<HomeShellPage>
    with WidgetsBindingObserver {
  IdentityService? _identity;
  StreamSubscription<IdentitySession?>? _roleChanges;
  StreamSubscription<ShopAnnouncement>? _announcements;
  IdentityRole? _lastRole;

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(_identity?.refresh().catchError((Object _) {}));
    }
  }

  /// Whether the container and the initial locale are ready.
  final _isReady = ValueNotifier<bool>(false);

  late final FeatureLease _lease;

  /// The last synced locale to avoid redundant loads.
  HomeLocale? _lastSyncedLocale;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _lease = homeContainer.acquire();
    // Build the content only once the container is ready.
    unawaited(
      _lease.ready.then((_) => _syncLocale()).catchError(_reportContainerError),
    );
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    unawaited(_roleChanges?.cancel());
    unawaited(_announcements?.cancel());
    _isReady.dispose();
    // The container is torn down after the last lease is released.
    unawaited(_lease.release().catchError(_reportContainerError));
    super.dispose();
  }

  /// Sync the home feature's locale with the global locale.
  ///
  /// Maps the global app locale to [HomeLocale] and sets
  /// the home-scoped translations accordingly.
  Future<void> _syncLocale() async {
    if (!mounted) return;
    if (_identity == null) {
      final identity = _lease.get<IdentityService>();
      _identity = identity;
      _lastRole = identity.current?.role;
      _announcements = identity.announcements.listen(
        (message) => unawaited(_showAnnouncement(message)),
      );
      _roleChanges = identity.changes.listen((session) {
        if (session == null) return;
        final previous = _lastRole;
        _lastRole = session.role;
        if (mounted && previous != null && previous != session.role) {
          // Replace the entire feature route so old role pages leave the stack.
          unawaited(
            context.router.root
                .replaceAll([
                  HomeShellRoute(children: [const HomeRoute()]),
                ])
                .catchError((_) => null),
          );
        }
      });
    }
    final appLocale = app_l10n.LocaleSettings.currentLocale;

    // Map global locale to home feature locale by language tag
    final homeLocale = HomeLocale.values.firstWhere(
      (l) => l.languageTag == appLocale.languageTag,
      orElse: () => HomeLocale.en,
    );

    if (_lastSyncedLocale == homeLocale) return;
    _lastSyncedLocale = homeLocale;

    await LocaleSettings.setLocale(homeLocale);

    if (mounted) {
      final firstReady = !_isReady.value;
      _isReady.value = true;
      if (firstReady) {
        WidgetsBinding.instance.addPostFrameCallback((_) async {
          if (!mounted) return;
          final message = await _identity?.initialAnnouncement();
          if (message != null && mounted) await _showAnnouncement(message);
        });
      }
    }
  }

  Future<void> _showAnnouncement(ShopAnnouncement message) async {
    final actor = _identity?.current;
    if (!mounted ||
        actor?.role != IdentityRole.customer ||
        actor?.marketingEnabled != true) {
      return;
    }
    try {
      final result = await _lease.get<LoyaltyService>().page({
        'section': 'announcementEligibility',
        'shopId': message.shopId,
        'broadcastId': message.broadcastId,
      });
      if (!mounted ||
          result['allowed'] != true ||
          _identity?.current != actor) {
        return;
      }
      final title = result['title'] as String;
      final body = result['body'] as String;
      if (message.opened) {
        await showDialog<void>(
          context: context,
          builder: (_) => _AnnouncementDialog(
            title: title,
            body: body,
            closeLabel: MaterialLocalizations.of(context).closeButtonLabel,
          ),
        );
      } else {
        ScaffoldMessenger.maybeOf(context)?.showSnackBar(
          SnackBar(
            content: Text(
              '$title\n$body',
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        );
      }
    } on Exception {
      // Announcements are public, but foreground display requires current eligibility.
    }
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<bool>(
    valueListenable: _isReady,
    builder: (context, isReady, _) => AnimatedSwitcher(
      duration: const Duration(milliseconds: 300),
      switchInCurve: Curves.easeOut,
      switchOutCurve: Curves.easeIn,
      child: isReady
          ? TranslationProvider(
              child: Builder(
                builder: (context) {
                  _syncLocale();
                  return HomeScope(
                    authSDK: _lease.get<AuthSDK>(),
                    catalog: _lease.get<CatalogService>(),
                    loyalty: _lease.get<LoyaltyService>(),
                    child: BlocProvider(
                      create: (_) =>
                          IdentityCubit(_lease.get<IdentityService>()),
                      child: const AutoRouter(),
                    ),
                  );
                },
              ),
            )
          : const Scaffold(
              key: ValueKey('loading'),
              body: Center(child: CircularProgressIndicator()),
            ),
    ),
  );
}

/// What home's child pages need from outside the feature.
///
/// [HomeShellPage] provides it above the nested router, from its container
/// lease, so the pages never read GetIt.
class const HomeScope({
  /// Logs the user out from the dashboard.
  required final AuthSDK authSDK,
  required final CatalogService catalog,
  required final LoyaltyService loyalty,
  required super.child,
  super.key,
}) extends InheritedWidget {
  /// The [HomeScope] above [context]. Only home's child routes have one.
  static HomeScope of(BuildContext context) =>
      context.getInheritedWidgetOfExactType<HomeScope>()!;

  @override
  bool updateShouldNotify(HomeScope oldWidget) =>
      authSDK != oldWidget.authSDK ||
      catalog != oldWidget.catalog ||
      loyalty != oldWidget.loyalty;
}

/// Routes a container build or teardown failure to `FlutterError.onError`
/// (and so to monitoring) instead of leaving it an unhandled async error.
void _reportContainerError(Object error, StackTrace stack) =>
    FlutterError.reportError(
      FlutterErrorDetails(exception: error, stack: stack, library: 'home_impl'),
    );

class const _AnnouncementDialog({
  required final String title,
  required final String body,
  required final String closeLabel,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => AlertDialog(
    scrollable: true,
    title: Text(title),
    content: Text(body),
    actions: [
      TextButton(
        onPressed: () => Navigator.of(context).pop(),
        child: Text(closeLabel),
      ),
    ],
  );
}
