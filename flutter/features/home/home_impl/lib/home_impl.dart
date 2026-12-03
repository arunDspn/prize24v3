/// Home feature implementation.
///
/// Contains the manifest, SDK implementation, router configuration, and UI
/// for home flows (dashboard, profile, settings).
library;

// Export the manual global module for ExternalModule in main app.
export 'src/di/home_global_module.dart' show HomeImplGlobalModule;
export 'src/home_sdk_impl.dart';
