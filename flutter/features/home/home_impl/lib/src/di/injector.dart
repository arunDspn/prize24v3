import 'package:dependencies/di.dart';
import 'package:home_impl/src/di/injector.config.dart';

/// Local dependency injection for home_impl package.
///
/// Annotated classes are registered into home's own container
/// (`home_container.dart`), never the app root. A constructor parameter of a
/// root type must be forwarded in `home_imports.dart`.
@InjectableInit(initializerName: r'$initHomeLocalDI', asExtension: false)
void initHomeLocalDI(GetIt getIt) => $initHomeLocalDI(getIt);
