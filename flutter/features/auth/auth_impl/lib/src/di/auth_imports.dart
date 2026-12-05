import 'package:auth_api/auth_api.dart';
import 'package:auth_impl/src/data/repositories/login_repository.dart';
import 'package:dependencies/di.dart';

/// The app-root types the auth feature uses.
///
/// The only file in auth that reads [root]. Auth's container never falls
/// back to the root, so a type that is not forwarded here (and not
/// registered by auth itself) cannot be resolved. Each line forwards one
/// type; the root keeps ownership of the instance.
void importAuthGlobals(GetIt child, GetIt root) {
  child
    // The use cases' repository. Global because token refresh needs it with
    // no auth screen mounted (`AuthImplGlobalModule`).
    ..registerFactory<LoginRepository>(() => root<LoginRepository>())
    // The login state holder reports a successful login to the SDK.
    ..registerFactory<AuthSDK>(() => root<AuthSDK>())
    ..registerFactory<IdentityService>(() => root<IdentityService>());
}
