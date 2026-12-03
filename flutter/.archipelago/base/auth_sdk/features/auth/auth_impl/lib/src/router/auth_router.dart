import 'package:auth_impl/src/presentation/auth_shell_page.dart';
import 'package:auth_impl/src/presentation/login/login_page.dart';

import 'package:auth_impl/src/presentation/register/register_page.dart';
import 'package:dependencies/auto_route.dart';

part 'auth_router.gr.dart';

/// Router configuration for auth feature.
@AutoRouterConfig()
class AuthRouter() extends RootStackRouter {
  @override
  List<AutoRoute> get routes => [
    AutoRoute(
      page: AuthShellRoute.page,
      path: '/auth',
      children: [
        AutoRoute(page: LoginRoute.page, path: 'login', initial: true),
        AutoRoute(page: RegisterRoute.page, path: 'register'),
      ],
    ),
  ];
}
