import 'dart:async';

import 'package:auth_api/auth_api.dart' show AuthSDK;
import 'package:auth_impl/src/di/auth_container.dart';
import 'package:auth_impl/src/di/auth_global_module.dart'
    show AuthImplGlobalModule;
import 'package:auth_impl/src/domain/usecases/login_usecase.dart';
import 'package:auth_impl/src/domain/usecases/register_usecase.dart';
import 'package:auth_impl/src/l10n/auth_translations.g.dart';

import 'package:auth_impl/src/presentation/login/bloc/login_bloc.dart';
import 'package:auth_impl/src/presentation/register/bloc/register_bloc.dart';

import 'package:dependencies/auto_route.dart';
import 'package:dependencies/state.dart';
import 'package:feature_sdk/feature_sdk.dart';
import 'package:locale_core/locale_core.dart' as app_l10n;
import 'package:material_ui/material_ui.dart';

/// Shell page for auth feature.
///
/// This serves as the container for nested auth routes (login, register,
/// etc.) and holds a lease on auth's container for their lifetime.
///
/// ## Dependency Injection
///
/// - **Root:** [AuthSDK] and the repository behind it are registered by
///   [AuthImplGlobalModule]. They restore the session and refresh tokens
///   with no auth screen mounted, so they live for the whole app.
///
/// - **Container:** the use cases live in [authContainer]. The shell takes a
///   lease in `initState` and releases it in `dispose`; the container is
///   built by the first lease and torn down after the last release
///   (ADR-039).
///
/// The shell builds the pages' state holders from `_lease.get<T>()` and
/// provides them above the nested router. Pages never read GetIt.
///
/// ## Scoped Localization
///
/// The shell syncs the auth-specific locale with the global locale via slang.
@RoutePage()
class const AuthShellPage({super.key}) extends StatefulWidget {
  @override
  State<AuthShellPage> createState() => _AuthShellPageState();
}

class _AuthShellPageState() extends State<AuthShellPage> {
  /// Whether the container and the initial locale are ready.
  final _isReady = ValueNotifier<bool>(false);

  late final FeatureLease _lease;

  /// The last synced locale to avoid redundant loads.
  AuthLocale? _lastSyncedLocale;

  @override
  void initState() {
    super.initState();
    _lease = authContainer.acquire();
    // Build the content only once the container is ready.
    unawaited(
      _lease.ready.then((_) => _syncLocale()).catchError(_reportContainerError),
    );
  }

  @override
  void dispose() {
    _isReady.dispose();
    // The container is torn down after the last lease is released.
    unawaited(_lease.release().catchError(_reportContainerError));
    super.dispose();
  }

  /// Sync the auth feature's locale with the global locale.
  ///
  /// Maps the global app locale to [AuthLocale] and sets
  /// the auth-scoped translations accordingly.
  Future<void> _syncLocale() async {
    final appLocale = app_l10n.LocaleSettings.currentLocale;

    // Map global locale to auth feature locale by language tag
    final authLocale = AuthLocale.values.firstWhere(
      (l) => l.languageTag == appLocale.languageTag,
      orElse: () => AuthLocale.en,
    );

    if (_lastSyncedLocale == authLocale) return;
    _lastSyncedLocale = authLocale;

    await LocaleSettings.setLocale(authLocale);

    if (mounted) {
      _isReady.value = true;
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

                  // Built on first read; closed by the provider when the
                  // shell goes.
                  return MultiBlocProvider(
                    providers: [
                      BlocProvider(
                        create: (_) => LoginBloc(
                          _lease.get<LoginUseCase>(),
                          _lease.get<AuthSDK>(),
                        ),
                      ),
                      BlocProvider(
                        create: (_) => RegisterBloc(
                          _lease.get<RegisterUseCase>(),
                          _lease.get<AuthSDK>(),
                        ),
                      ),
                    ],
                    child: const AutoRouter(),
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

/// Routes a container build or teardown failure to `FlutterError.onError`
/// (and so to monitoring) instead of leaving it an unhandled async error.
void _reportContainerError(Object error, StackTrace stack) =>
    FlutterError.reportError(
      FlutterErrorDetails(exception: error, stack: stack, library: 'auth_impl'),
    );
