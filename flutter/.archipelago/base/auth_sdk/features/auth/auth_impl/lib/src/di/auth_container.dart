import 'package:auth_impl/src/di/auth_imports.dart';
import 'package:auth_impl/src/di/injector.dart';
import 'package:dependencies/di.dart';
import 'package:feature_sdk/feature_sdk.dart';

/// Auth's own DI container (ADR-039).
///
/// A child GetIt built when `AuthShellPage` takes the first lease and torn
/// down after the last release. It holds auth's screen-scoped use cases plus
/// the root types forwarded by [importAuthGlobals]. `AuthSDK` and the
/// repository behind it stay in the root: they restore the session and
/// refresh tokens with no auth screen mounted.
final authContainer = FeatureContainer(
  'auth',
  root: GetIt.instance,
  build: buildAuthContainer,
);

/// Fills [child]: the imports first, then the generated local DI.
void buildAuthContainer(GetIt child, GetIt root) {
  importAuthGlobals(child, root);
  initAuthLocalDI(child);
}
