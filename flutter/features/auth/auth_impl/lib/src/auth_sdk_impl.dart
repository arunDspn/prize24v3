import 'dart:async';

import 'package:auth_api/auth_api.dart';
import 'package:auth_impl/src/data/repositories/login_repository.dart';
import 'package:auth_impl/src/data/session_refresher.dart';
import 'package:auth_impl/src/di/auth_global_module.dart'
    show AuthImplGlobalModule;
import 'package:auth_impl/src/domain/usecases/delete_account_usecase.dart';
import 'package:auth_impl/src/presentation/auth_shell_page.dart'
    show AuthShellPage;
import 'package:auth_impl/src/router/auth_router.dart';
import 'package:dependencies/auto_route.dart';
import 'package:feature_sdk/feature_sdk.dart';
import 'package:flutter/widgets.dart';
import 'package:router_registry/router_registry.dart';

/// Implementation of [AuthSDK].
///
/// Owns the app's answer to "do we hold a session", and nothing else: it
/// exposes no tokens and it does not navigate.
///
/// ## Dependency Injection Strategy
///
/// The auth feature uses a **dual-GetIt pattern**:
///
/// - **Global (manual):** this SDK and the [LoginRepository] behind it are
///   both registered globally by [AuthImplGlobalModule]. The repository
///   lives in the global scope deliberately. It used to live in the
///   feature's *local* scope, wired into this SDK by a
///   `setRepository`/`setUseCases` call documented as happening in
///   [AuthShellPage]'s `initState` -- except nothing ever called either
///   setter, so refresh could never succeed at all, and `deleteAccount` and
///   the optional sign-in methods returned a hardcoded failure in every
///   generated project. Even had the setters been called, refresh is an
///   app-lifetime concern driven by the network layer, which runs long
///   before and long after any auth screen: a 401 on a cold start of a
///   signed-in user would still have found nothing wired.
///
/// - **Local (generated):** the presentation-layer use cases
///   ([AuthShellPage]'s login/register screens) are still auto-generated via
///   `@InjectableInit()` and registered in auth's `FeatureContainer`, built
///   by the shell's first lease and torn down after the last release. Those
///   genuinely are screen-scoped.
///
/// The repository arrives as a **provider** (`LoginRepository Function()`),
/// not an instance: resolving it during global registration would close a DI
/// cycle (repository -> HTTP client -> auth interceptor -> this SDK).
/// Deferring the lookup breaks the cycle without reintroducing a
/// late-binding setter, and is guaranteed to resolve the first time a 401
/// arrives.
///
/// ## Replacing the login/register screens with a different backend
///
/// [LoginRepository] is not scoped to the generated login/register UI the
/// way [AuthShellPage] is — it is this SDK's actual data layer, registered
/// globally, and [deleteAccount] depends on it. A project that swaps in a
/// different backend (a different auth flow, not just a reskin of the
/// existing screens) and deletes `login_repository.dart` /
/// `login_repository_impl.dart` / their datasource wholesale must also
/// repoint [deleteAccount]'s call site (`_deleteAccountUseCase` below) at
/// their own repository — deleting the chain without doing so leaves this
/// SDK's `deleteAccount()` referencing types that no longer exist. See
/// Archipelago-fg2y for the full rationale on why this is documentation
/// rather than a generated seam: there is no other brick-owned "real"
/// repository interface to move it to without inventing one speculatively.
class AuthSDKImpl._(
  final LoginRepository Function() _repository,
  final SessionRefresher _refresher,
) implements AuthSDK, InitialPathProvider {
  /// Factory that self-registers with FeatureSDKRegistry.
  ///
  /// [repository] is a *provider*, resolved on first use -- see the class
  /// doc for why it is not an instance.
  factory create({
    required LoginRepository Function() repository,
    SessionRefresher? refresher,
  }) {
    final sdk = AuthSDKImpl._(
      repository,
      refresher ?? SessionRefresher(repository),
    );

    // Self-register for auto-discovery.
    FeatureSDKRegistry.instance.register(sdk);

    return sdk;
  }

  final _statusController = StreamController<AuthStatus>.broadcast();
  final _eventListeners = <AuthEventListener>[];

  AuthStatus _currentStatus = AuthStatus.unknown;

  /// The in-flight 401 handling, shared by every concurrent caller.
  ///
  /// The previous implementation used a plain `bool _isRefreshingToken` and
  /// returned `false` to every caller that lost the race -- turning a benign
  /// burst of parallel 401s (the normal case when an access token lapses)
  /// into a spurious sign-out. Waiters now join the *same* attempt, and
  /// because the consequences of that attempt live inside this future they
  /// fire exactly once however many callers there are.
  Future<bool>? _inFlightRefresh;

  /// Counts session changes (sign-in, guest sign-in, sign-out). A refresh
  /// that started under an earlier value belongs to a session that is gone,
  /// and its result is dropped.
  int _sessionEpoch = 0;

  // Use cases are constructed from the repository provider on demand. They
  // are `const`-constructible wrappers with no state of their own, so this
  // costs nothing and removes the null-checked, never-wired fields that made
  // every one of these operations an unconditional failure.
  DeleteAccountUseCase get _deleteAccountUseCase =>
      DeleteAccountUseCase(repo: _repository());

  //============================================================
  // INITIALIZATION (from FeatureSDK)
  //============================================================

  @override
  bool get isEnabled => true;

  @override
  InitialPathClaim get initialPathClaim => InitialPathClaim(
    priority: 20,
    resolve: () => isAuthenticated ? null : '/auth',
  );

  @override
  Map<PageIdentifier, PageConfig> get pageConfigurations => const {};

  @override
  void registerRoutes(RouteRegistry registry) {
    registry.register([
      AutoRoute(
        page: AuthShellRoute.page,
        path: '/auth',
        children: [
          AutoRoute(page: LoginRoute.page, path: 'login', initial: true),
          AutoRoute(page: RegisterRoute.page, path: 'register'),
        ],
      ),
    ]);
  }

  @override
  Future<void> initialize() async {
    // Resolve the persisted session locally, without a network call. A cold
    // start that assumed `unauthenticated` would flash the sign-in screen at
    // every already-signed-in user. Optimistic on purpose: the server is the
    // authority, and the first 401 corrects us through the refresh path
    // below -- which now works from this moment on, with no screen mounted.
    final epoch = _sessionEpoch;
    final status = await _storedStatus();
    if (epoch == _sessionEpoch) _updateStatus(status);
  }

  @override
  Future<void> dispose() async {
    await _statusController.close();
    _eventListeners.clear();
  }

  @override
  Future<void> launch(BuildContext context) async => requireAuthentication();

  //============================================================
  // STATE
  //============================================================

  @override
  Stream<AuthStatus> get statusStream => _statusController.stream;

  @override
  AuthStatus get currentStatus => _currentStatus;

  @override
  bool get isAuthenticated => _currentStatus == AuthStatus.authenticated;

  //============================================================
  // ENTRY POINT
  //============================================================

  @override
  void requireAuthentication() {
    // Deliberately no navigation. This used to be
    // `launchAuthFlow(BuildContext)`, which called
    // `context.router.replaceAll([AuthShellRoute()])` -- bypassing every
    // `AuthGuard` a project installed, and wiping the back stack behind the
    // router's back. Publish the state; `AuthGuard` places the user.
    if (isAuthenticated) {
      _updateStatus(AuthStatus.unauthenticated);
      return;
    }
    // Already gated: re-emit so a subscriber that attached after the last
    // transition still observes the current value (the stream is broadcast
    // and does not replay).
    _statusController.add(_currentStatus);
  }

  //============================================================
  // LIFECYCLE EVENTS
  //============================================================

  @override
  VoidCallback addAuthEventListener(AuthEventListener listener) {
    _eventListeners.add(listener);
    return () => _eventListeners.remove(listener);
  }

  //============================================================
  // ACTIONS
  //============================================================

  @override
  void loginSuccess({String? userId}) {
    _sessionEpoch++;
    _updateStatus(AuthStatus.authenticated);
    _notifyListeners(AuthLoginEvent(userId: userId));
  }

  @override
  Future<void> logout({
    LogoutReason reason = LogoutReason.userInitiated,
  }) async {
    // Discard the session's credentials first: no bearer material may
    // outlive the session it belonged to. Previously `logout` only flipped a
    // status field, so a signed-out install kept a usable refresh token in
    // secure storage indefinitely.
    _sessionEpoch++;
    await _repository().logout();

    _updateStatus(AuthStatus.unauthenticated);
    _notifyListeners(AuthLogoutEvent(reason: reason));
  }

  @override
  Future<bool> handleAuthenticationFailed({
    required int statusCode,
    String? endpoint,
  }) {
    // The refresh request answering 401 on its own failure modes (expired or
    // rejected refresh token -- exactly when it is most likely) would
    // otherwise re-enter here and join the single flight it is already
    // inside, waiting for itself forever. Answer immediately instead.
    if (SessionRefresher.isReentrantCall) return Future<bool>.value(false);

    // Emitted per failing request, outside the single flight: N requests
    // really did fail, and a listener counting them should see N. Only the
    // *consequences* of the shared refresh are de-duplicated.
    _notifyListeners(
      AuthenticationFailedEvent(statusCode: statusCode, endpoint: endpoint),
    );

    final existing = _inFlightRefresh;
    if (existing != null) return existing;

    final attempt = _refreshAndReact();
    _inFlightRefresh = attempt;

    return attempt.whenComplete(() {
      if (identical(_inFlightRefresh, attempt)) _inFlightRefresh = null;
    });
  }

  //============================================================
  // ACCOUNT MANAGEMENT
  //============================================================

  @override
  Future<bool> deleteAccount() async {
    final result = await _deleteAccountUseCase();

    return await result.fold((failure) => false, (success) async {
      if (success) {
        await logout(reason: LogoutReason.accountDeleted);
      }
      return success;
    });
  }

  //============================================================
  // PRIVATE
  //============================================================

  /// The status the persisted session stands for, read without a network
  /// call.
  Future<AuthStatus> _storedStatus() async {
    final repository = _repository();
    if (!await repository.hasSession()) return AuthStatus.unauthenticated;
    return AuthStatus.authenticated;
  }

  void _updateStatus(AuthStatus status) {
    _currentStatus = status;
    _statusController.add(status);
  }

  void _notifyListeners(AuthEvent event) {
    for (final listener in _eventListeners) {
      listener(event);
    }
  }

  /// Runs one refresh attempt and applies its consequences.
  ///
  /// Only ever invoked by the single-flight in [handleAuthenticationFailed],
  /// so everything emitted here happens exactly once per attempt.
  Future<bool> _refreshAndReact() async {
    final epoch = _sessionEpoch;
    final outcome = await _refresher.refresh();
    // The user signed out or signed in again while this ran. A stale answer
    // touches neither the status nor the listeners.
    if (epoch != _sessionEpoch) return false;

    switch (outcome) {
      case RefreshSucceeded():
        // The stored kind, not always `authenticated`: a guest stays a guest.
        final status = await _storedStatus();
        if (epoch != _sessionEpoch) return false;
        _updateStatus(status);
        return true;

      case RefreshFailed(:final error, :final signsOut):
        _notifyListeners(TokenRefreshFailedEvent(error: error));
        if (signsOut) {
          await logout(reason: LogoutReason.sessionExpired);
        }
        return false;
    }
  }
}
