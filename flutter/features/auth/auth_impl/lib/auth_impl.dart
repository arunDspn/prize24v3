/// Auth feature implementation.
///
/// Contains the SDK implementation, router configuration, and UI for
/// authentication flows (login, register, etc.).
library;

export 'src/auth_sdk_impl.dart';
// Export the manual global module for ExternalModule in main app.
export 'src/di/auth_global_module.dart' show AuthImplGlobalModule;
