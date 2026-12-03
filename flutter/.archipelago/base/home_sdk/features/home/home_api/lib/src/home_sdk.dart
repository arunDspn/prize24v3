import 'package:flutter/widgets.dart';

/// Navigation port for the Home feature.
///
/// Other features depend on this, never on `home_impl`. It carries no
/// lifecycle: home's routes are declared by `HomeManifest`, so the
/// implementation is a lazy singleton built the first time something
/// resolves this port.
///
/// A port method that hands data back returns `Future<T?>`, mirroring
/// auto_route's `push<T>()`; `null` means cancelled or dismissed.
///
/// Example usage:
/// ```dart
/// final homeSDK = getIt<HomeSDK>();
///
/// // Navigate to home (replaces entire stack)
/// await homeSDK.goToHome(context);
///
/// // Navigate to a specific section
/// await homeSDK.goToSection(context, 'profile');
/// ```
abstract interface class HomeSDK() {
  /// Enter the home feature.
  Future<void> launch(BuildContext context);

  /// Navigate to the home screen.
  ///
  /// Replaces the entire navigation stack with the home shell route,
  /// ensuring there is no back navigation to previous screens.
  Future<void> goToHome(BuildContext context);

  /// Navigate to a specific section within the home feature.
  ///
  /// Pushes the section route onto the navigation stack.
  /// Supported section IDs: `profile`, `settings`.
  Future<void> goToSection(BuildContext context, String sectionId);
}
