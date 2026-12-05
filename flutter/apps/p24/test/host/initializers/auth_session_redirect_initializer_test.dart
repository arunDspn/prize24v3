import 'dart:async';

import 'package:auth_api/auth_api.dart';
import 'package:dependencies/auto_route.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:p24/host/initializers/auth_session_redirect_initializer.dart';

const _authPage = PageInfo('AuthPage', builder: _authBuilder);
const _homePage = PageInfo('HomePage', builder: _homeBuilder);

Widget _authBuilder(RouteData<dynamic> _) => const Text('LOGIN PAGE');
Widget _homeBuilder(RouteData<dynamic> _) => const Text('HOME PAGE');

class _TestRouter() extends RootStackRouter {
  @override
  List<AutoRoute> get routes => [
    AutoRoute(page: _authPage, path: '/auth'),
    AutoRoute(page: _homePage, path: '/home'),
  ];
}

/// Only the two members the initializer reads.
class _FakeAuthSDK() implements AuthSDK {
  final controller = StreamController<AuthStatus>.broadcast();
  bool authenticated = false;

  @override
  Stream<AuthStatus> get statusStream => controller.stream;

  @override
  bool get isAuthenticated => authenticated;

  @override
  AuthStatus get currentStatus =>
      authenticated ? AuthStatus.authenticated : AuthStatus.unauthenticated;

  void signIn() {
    authenticated = true;
    controller.add(AuthStatus.authenticated);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// pumpAndSettle never returns while the page transition is mid-flight under
/// the router's replace, so advance time in fixed steps instead.
Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 6; i++) {
    await tester.pump(const Duration(milliseconds: 250));
  }
}

void main() {
  late _TestRouter router;
  late _FakeAuthSDK auth;

  Future<AuthSessionRedirectInitializer> pumpAt(
    WidgetTester tester,
    String path, {
    String Function()? initialPath,
  }) async {
    await tester.pumpWidget(
      MaterialApp.router(
        routerConfig: router.config(
          deepLinkBuilder: (_) => DeepLink.path(path),
        ),
      ),
    );
    await _settle(tester);
    final initializer = AuthSessionRedirectInitializer(
      router: router,
      initialPath: initialPath ?? () => '/home',
      authSDK: auth,
    );
    await initializer.initialize();
    return initializer;
  }

  setUp(() {
    router = _TestRouter();
    auth = _FakeAuthSDK();
  });

  // Not awaited: close() completes on a timer the fake-async zone never runs.
  tearDown(() {
    unawaited(auth.controller.close());
  });

  testWidgets('leaves the auth shell for the initial path after sign-in', (
    tester,
  ) async {
    final initializer = await pumpAt(tester, '/auth');
    expect(find.text('LOGIN PAGE'), findsOneWidget);

    auth.signIn();
    await _settle(tester);
    expect(find.text('HOME PAGE'), findsOneWidget);
    expect(find.text('LOGIN PAGE'), findsNothing);
    await initializer.dispose();
  });

  testWidgets('does not move a user who is already past the auth shell', (
    tester,
  ) async {
    final initializer = await pumpAt(
      tester,
      '/home',
      initialPath: () => fail('initial path must not be resolved'),
    );

    auth.signIn();
    await _settle(tester);

    expect(find.text('HOME PAGE'), findsOneWidget);
    await initializer.dispose();
  });

  testWidgets('stays put while the status change is not authenticated', (
    tester,
  ) async {
    final initializer = await pumpAt(tester, '/auth');

    auth.controller.add(AuthStatus.unauthenticated);
    await _settle(tester);

    expect(find.text('LOGIN PAGE'), findsOneWidget);
    await initializer.dispose();
  });

  testWidgets('ignores an initial path that points back at the auth shell', (
    tester,
  ) async {
    final initializer = await pumpAt(
      tester,
      '/auth',
      initialPath: () => '/auth',
    );

    auth.signIn();
    await _settle(tester);

    expect(find.text('LOGIN PAGE'), findsOneWidget);
    await initializer.dispose();
  });

  testWidgets('sign-out removes protected page from navigation', (
    tester,
  ) async {
    final initializer = await pumpAt(tester, '/home');
    auth.authenticated = false;
    auth.controller.add(AuthStatus.unauthenticated);
    await _settle(tester);
    expect(find.text('LOGIN PAGE'), findsOneWidget);
    expect(find.text('HOME PAGE'), findsNothing);
    await initializer.dispose();
  });

  testWidgets('stops listening once disposed', (tester) async {
    final initializer = await pumpAt(tester, '/auth');
    await initializer.dispose();

    auth.signIn();
    await _settle(tester);

    expect(find.text('LOGIN PAGE'), findsOneWidget);
  });
}
