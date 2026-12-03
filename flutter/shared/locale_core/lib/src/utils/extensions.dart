import 'package:locale_core/locale_core.dart';
import 'package:material_ui/material_ui.dart';

/// Localization-related extensions on [BuildContext].
extension LocaleExtension on BuildContext {
  /// The thousand separator for the current locale.
  String get thousandSeparator => switch (LocaleSettings.currentLocale) {
    P24Locale.id => '.',
    P24Locale.en => ',',
  };

  /// The decimal separator for the current locale.
  String get decimalSeparator => switch (LocaleSettings.currentLocale) {
    P24Locale.id => ',',
    P24Locale.en => '.',
  };
}
