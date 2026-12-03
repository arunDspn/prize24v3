/// {@template locale_core}
/// Internationalization (i18n) and localization (l10n) package for
/// P24.
///
/// This package provides type-safe translations, pluralization rules, and other
/// localization utilities to support multiple languages in the application.
/// {@endtemplate}
library;

export 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
export 'package:slang_flutter/slang_flutter.dart';

export 'src/persistence/persistence.dart';
export 'src/translations/translations.g.dart';
export 'src/utils/utils.dart';
