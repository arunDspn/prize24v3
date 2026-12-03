import 'package:auth_impl/src/data/repositories/login_repository.dart';
import 'package:auth_impl/src/di/injector.config.dart';
import 'package:dependencies/di.dart';

/// Local dependency injection for auth_impl package.
///
/// Annotated classes (the presentation-layer use cases) are registered into
/// auth's own container (`auth_container.dart`), never the app root.
///
/// [LoginRepository] is a root registration made by `AuthImplGlobalModule`,
/// because token refresh must work with no screen mounted, and
/// `auth_imports.dart` forwards it into the container.
/// `ignoreUnregisteredTypes` tells the generator so, instead of warning on
/// every build that a type it can't see locally is missing.
@InjectableInit(
  initializerName: r'$initAuthLocalDI',
  asExtension: false,
  ignoreUnregisteredTypes: [LoginRepository],
)
void initAuthLocalDI(GetIt getIt) => $initAuthLocalDI(getIt);
