import 'package:auth_api/auth_api.dart';
import 'package:dependencies/di.dart';

/// The app-root types the home feature uses.
///
/// The only file in home that reads [root]. Home's container never falls
/// back to the root, so a type that is not forwarded here (and not
/// registered by home itself) cannot be resolved. Each line forwards one
/// type; the root keeps ownership of the instance:
/// ```dart
/// child.registerFactory<HttpClient>(() => root<HttpClient>());
/// ```
void importHomeGlobals(GetIt child, GetIt root) {
  // The dashboard's logout button.
  child
    ..registerFactory<AuthSDK>(() => root<AuthSDK>())
    ..registerFactory<IdentityService>(() => root<IdentityService>());
}
