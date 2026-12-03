import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:p24_ui_kit/p24_ui_kit.dart';

/// Font family for test environments that uses locally loaded fonts.
///
/// Use this to avoid Google Fonts network fetching in golden tests.
/// The font names must match those declared in `test/fonts/` via pubspec.yaml.
const testFontFamily = P24FontFamily(
  bodyFontFamily: 'Plus Jakarta Sans',
  headingFontFamily: 'Plus Jakarta Sans',
  monoFontFamily: 'JetBrains Mono',
);

/// Test wrapper that provides app theming for golden tests.
///
/// Wraps widgets with [MaterialApp] and applies either light or dark theme
/// using [P24Theme].
///
/// By default, uses [testFontFamily] to avoid Google Fonts network fetching
/// and ensure text renders correctly in golden tests.
class const AppComponentTestWrapper({
  /// The widget to wrap with theme.
  required final Widget child,

  /// Whether to use dark mode theme.
  final bool isDarkMode = false,

  /// Optional custom font family.
  ///
  /// Defaults to [testFontFamily] which uses locally loaded fonts
  /// from `test/fonts/` to avoid Google Fonts network fetching.
  final P24FontFamily fontFamily = testFontFamily,
  super.key,
}) extends StatelessWidget {
  /// Creates an [AppComponentTestWrapper].
  this;

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'P24 UI Kit Test',
    theme: isDarkMode
        ? P24Theme.dark(fontFamily: fontFamily)
        : P24Theme.light(fontFamily: fontFamily),
    debugShowCheckedModeBanner: false,
    home: child,
  );

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(DiagnosticsProperty<bool>('isDarkMode', isDarkMode))
      ..add(DiagnosticsProperty<P24FontFamily>('fontFamily', fontFamily));
  }
}

/// Convenience function to build a themed test wrapper.
///
/// Provides backward compatibility with foundation tests that use a
/// function-based approach.
Widget buildTestWrapper({
  required Widget child,
  Brightness brightness = Brightness.light,
}) => AppComponentTestWrapper(
  isDarkMode: brightness == Brightness.dark,
  child: child,
);
