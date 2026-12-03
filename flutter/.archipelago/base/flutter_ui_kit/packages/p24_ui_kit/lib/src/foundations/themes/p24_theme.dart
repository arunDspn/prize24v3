import 'package:material_ui/material_ui.dart';
import 'package:p24_ui_kit/src/foundations/colors/p24_color_token.dart';
import 'package:p24_ui_kit/src/foundations/themes/extensions/p24_asset_extension.dart';
import 'package:p24_ui_kit/src/foundations/themes/extensions/p24_color_extension.dart';
import 'package:p24_ui_kit/src/foundations/themes/extensions/p24_radius_extension.dart';
import 'package:p24_ui_kit/src/foundations/themes/extensions/p24_shadow_extension.dart';
import 'package:p24_ui_kit/src/foundations/themes/extensions/p24_spacing_extension.dart';
import 'package:p24_ui_kit/src/foundations/themes/extensions/p24_typography_extension.dart';
import 'package:p24_ui_kit/src/foundations/typography/p24_font_family.dart';

/// Main theme factory for the design system.
///
/// Dynamic Color / Material You (deriving the palette from the user's OS
/// wallpaper via `dynamic_color`/`ColorScheme.fromSeed`) is an intentional
/// non-goal here: [light]/[dark] always produce the fixed, brand-driven
/// Indigo palette from `P24ColorToken`/`P24ColorFoundation`. This keeps the
/// generated app's visual identity consistent and predictable across
/// devices/OS versions rather than user-wallpaper-dependent — revisit if a
/// future project explicitly wants per-device theming.
///
/// Creates complete [ThemeData] instances with all custom extensions:
/// - `P24ColorExtension` - Semantic colors
/// - `P24TypographyExtension` - Text styles
/// - `P24ShadowExtension` - Elevation shadows
/// - `P24SpacingExtension` - Spacing scale
/// - `P24RadiusExtension` - Border radius scale
/// - `P24AssetExtension` - Asset collections (icons, logos, animations)
///
/// Usage:
/// ```dart
/// MaterialApp(
///   theme: P24Theme.light(),
///   darkTheme: P24Theme.dark(),
/// )
/// ```
///
/// Usage with custom fonts (useful for testing):
/// ```dart
/// final customFonts = P24FontFamily(
///   bodyFontFamily: 'CustomFont',
///   headingFontFamily: 'CustomFont',
/// );
/// MaterialApp(
///   theme: P24Theme.light(fontFamily: customFonts),
///   darkTheme: P24Theme.dark(fontFamily: customFonts),
/// )
/// ```
abstract final class P24Theme() {
  /// Creates the light theme.
  ///
  /// Optionally pass [fontFamily] to override the default Google Fonts.
  /// This is useful for testing when you want to use locally loaded fonts.
  static ThemeData light({P24FontFamily? fontFamily}) {
    final fonts = fontFamily ?? const P24FontFamily();
    final colorExtension = P24ColorExtension.light();
    final typographyExtension = P24TypographyExtension.standard(
      fontFamily: fonts,
    );
    final shadowExtension = P24ShadowExtension.light();
    final spacingExtension = P24SpacingExtension.standard();
    final radiusExtension = P24RadiusExtension.standard();
    final assetExtension = P24AssetExtension.instance();

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      fontFamily: fonts.isUsingCustomFonts ? fonts.bodyFontFamily : null,
      colorScheme: ColorScheme.light(
        // Primary
        primary: colorExtension.action.primary.active,
        primaryContainer: P24ColorToken.primary100,
        onPrimaryContainer: P24ColorToken.primary900,

        // Secondary (Cyan)
        secondary: P24ColorToken.secondary600,
        secondaryContainer: P24ColorToken.secondary100,
        onSecondaryContainer: P24ColorToken.secondary900,

        // Tertiary (Amber)
        tertiary: P24ColorToken.tertiary600,
        tertiaryContainer: P24ColorToken.tertiary100,
        onTertiaryContainer: P24ColorToken.tertiary900,

        // Error
        error: colorExtension.action.destructive.active,
        errorContainer: P24ColorToken.error100,
        onErrorContainer: P24ColorToken.error900,

        // Surface
        surface: colorExtension.background.main,
        onSurface: colorExtension.foreground.main,
        onSurfaceVariant: colorExtension.foreground.subtle,
        surfaceContainerHighest: colorExtension.background.strong,
        surfaceContainerHigh: colorExtension.background.cardSecondary,
        surfaceContainerLow: colorExtension.background.subtle,
        surfaceContainer: colorExtension.background.card,

        // Inverse
        inverseSurface: colorExtension.background.inverse,
        onInverseSurface: colorExtension.foreground.inverse,
        inversePrimary: P24ColorToken.primary300,

        // Outline
        outline: colorExtension.outline.main,
        outlineVariant: colorExtension.outline.subtle,

        // Misc
        shadow: P24ColorToken.black,
        scrim: P24ColorToken.black,
      ),
      textTheme: fonts.applyToTextTheme(_buildTextTheme(typographyExtension)),
      scaffoldBackgroundColor: colorExtension.background.main,
      cardColor: colorExtension.background.card,
      dividerColor: colorExtension.outline.main,
      appBarTheme: AppBarTheme(
        backgroundColor: colorExtension.background.subtle,
        foregroundColor: colorExtension.foreground.main,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: colorExtension.action.primary.active,
          foregroundColor: P24ColorToken.white,
          disabledBackgroundColor: colorExtension.action.primary.disabled,
          disabledForegroundColor: P24ColorToken.white.withValues(alpha: 0.7),
          textStyle: typographyExtension.button.regular,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radiusExtension.md),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: colorExtension.action.primary.active,
          disabledForegroundColor: colorExtension.action.primary.disabled,
          textStyle: typographyExtension.button.regular,
          side: BorderSide(color: colorExtension.outline.main),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radiusExtension.md),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: colorExtension.action.primary.active,
          disabledForegroundColor: colorExtension.action.primary.disabled,
          textStyle: typographyExtension.button.regular,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radiusExtension.md),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: colorExtension.background.subtle,
        hintStyle: typographyExtension.body.regular.copyWith(
          color: colorExtension.foreground.muted,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusExtension.md),
          borderSide: BorderSide(color: colorExtension.outline.main),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusExtension.md),
          borderSide: BorderSide(color: colorExtension.outline.main),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusExtension.md),
          borderSide: BorderSide(color: colorExtension.outline.focus, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusExtension.md),
          borderSide: BorderSide(
            color: colorExtension.action.destructive.active,
          ),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusExtension.md),
          borderSide: BorderSide(
            color: colorExtension.action.destructive.active,
            width: 2,
          ),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 12,
        ),
      ),
      cardTheme: CardThemeData(
        color: colorExtension.background.card,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusExtension.lg),
          side: BorderSide(color: colorExtension.outline.subtle),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: colorExtension.background.subtle,
        selectedColor: P24ColorToken.primary100,
        disabledColor: colorExtension.background.strong,
        // A component labelStyle replaces Material's default instead of
        // merging, so without a color the label renders white.
        labelStyle: typographyExtension.label.captionMedium.copyWith(
          color: WidgetStateColor.resolveWith(
            (states) => states.contains(WidgetState.selected)
                ? P24ColorToken.primary900
                : colorExtension.foreground.main,
          ),
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusExtension.full),
        ),
        side: BorderSide(color: colorExtension.outline.subtle),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: colorExtension.background.card,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusExtension.xl),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: colorExtension.background.card,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(radiusExtension.xl),
          ),
        ),
      ),
      dividerTheme: DividerThemeData(
        color: colorExtension.outline.subtle,
        thickness: 1,
      ),
      extensions: [
        colorExtension,
        typographyExtension,
        shadowExtension,
        spacingExtension,
        radiusExtension,
        assetExtension,
      ],
    );
  }

  /// Creates the dark theme.
  ///
  /// Optionally pass [fontFamily] to override the default Google Fonts.
  /// This is useful for testing when you want to use locally loaded fonts.
  static ThemeData dark({P24FontFamily? fontFamily}) {
    final fonts = fontFamily ?? const P24FontFamily();
    final colorExtension = P24ColorExtension.dark();
    final typographyExtension = P24TypographyExtension.standard(
      fontFamily: fonts,
    );
    final shadowExtension = P24ShadowExtension.dark();
    final spacingExtension = P24SpacingExtension.standard();
    final radiusExtension = P24RadiusExtension.standard();
    final assetExtension = P24AssetExtension.instance();

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      fontFamily: fonts.isUsingCustomFonts ? fonts.bodyFontFamily : null,
      colorScheme: ColorScheme.dark(
        // Primary
        primary: P24ColorToken.primary400,
        onPrimary: P24ColorToken.primary950,
        primaryContainer: P24ColorToken.primary800,
        onPrimaryContainer: P24ColorToken.primary100,

        // Secondary (Cyan)
        secondary: P24ColorToken.secondary400,
        onSecondary: P24ColorToken.secondary950,
        secondaryContainer: P24ColorToken.secondary800,
        onSecondaryContainer: P24ColorToken.secondary100,

        // Tertiary (Amber)
        tertiary: P24ColorToken.tertiary400,
        onTertiary: P24ColorToken.tertiary950,
        tertiaryContainer: P24ColorToken.tertiary800,
        onTertiaryContainer: P24ColorToken.tertiary100,

        // Error
        error: P24ColorToken.error400,
        onError: P24ColorToken.error950,
        errorContainer: P24ColorToken.error800,
        onErrorContainer: P24ColorToken.error100,

        // Surface
        surface: colorExtension.background.main,
        onSurface: colorExtension.foreground.main,
        onSurfaceVariant: colorExtension.foreground.subtle,
        surfaceContainerHighest: colorExtension.background.strong,
        surfaceContainerHigh: colorExtension.background.cardSecondary,
        surfaceContainerLow: colorExtension.background.subtle,
        surfaceContainer: colorExtension.background.card,

        // Inverse
        inverseSurface: colorExtension.background.inverse,
        onInverseSurface: colorExtension.foreground.inverse,
        inversePrimary: P24ColorToken.primary600,

        // Outline
        outline: colorExtension.outline.main,
        outlineVariant: colorExtension.outline.subtle,

        // Misc
        shadow: P24ColorToken.black,
        scrim: P24ColorToken.black,
      ),
      textTheme: fonts.applyToTextTheme(_buildTextTheme(typographyExtension)),
      scaffoldBackgroundColor: colorExtension.background.main,
      cardColor: colorExtension.background.card,
      dividerColor: colorExtension.outline.main,
      appBarTheme: AppBarTheme(
        backgroundColor: colorExtension.background.subtle,
        foregroundColor: colorExtension.foreground.main,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: colorExtension.action.primary.active,
          foregroundColor: P24ColorToken.white,
          disabledBackgroundColor: colorExtension.action.primary.disabled,
          disabledForegroundColor: P24ColorToken.white.withValues(alpha: 0.7),
          textStyle: typographyExtension.button.regular,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radiusExtension.md),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: P24ColorToken.primary400,
          disabledForegroundColor: colorExtension.action.primary.disabled,
          textStyle: typographyExtension.button.regular,
          side: BorderSide(color: colorExtension.outline.main),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radiusExtension.md),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: P24ColorToken.primary400,
          disabledForegroundColor: colorExtension.action.primary.disabled,
          textStyle: typographyExtension.button.regular,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radiusExtension.md),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: colorExtension.background.subtle,
        hintStyle: typographyExtension.body.regular.copyWith(
          color: colorExtension.foreground.muted,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusExtension.md),
          borderSide: BorderSide(color: colorExtension.outline.main),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusExtension.md),
          borderSide: BorderSide(color: colorExtension.outline.main),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusExtension.md),
          borderSide: BorderSide(color: colorExtension.outline.focus, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusExtension.md),
          borderSide: BorderSide(
            color: colorExtension.action.destructive.active,
          ),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusExtension.md),
          borderSide: BorderSide(
            color: colorExtension.action.destructive.active,
            width: 2,
          ),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 12,
        ),
      ),
      cardTheme: CardThemeData(
        color: colorExtension.background.card,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusExtension.lg),
          side: BorderSide(color: colorExtension.outline.subtle),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: colorExtension.background.subtle,
        selectedColor: P24ColorToken.primary800,
        disabledColor: colorExtension.background.strong,
        // A component labelStyle replaces Material's default instead of
        // merging, so without a color the label renders white.
        labelStyle: typographyExtension.label.captionMedium.copyWith(
          color: WidgetStateColor.resolveWith(
            (states) => states.contains(WidgetState.selected)
                ? P24ColorToken.primary100
                : colorExtension.foreground.main,
          ),
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusExtension.full),
        ),
        side: BorderSide(color: colorExtension.outline.subtle),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: colorExtension.background.card,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusExtension.xl),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: colorExtension.background.card,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(radiusExtension.xl),
          ),
        ),
      ),
      dividerTheme: DividerThemeData(
        color: colorExtension.outline.subtle,
        thickness: 1,
      ),
      extensions: [
        colorExtension,
        typographyExtension,
        shadowExtension,
        spacingExtension,
        radiusExtension,
        assetExtension,
      ],
    );
  }

  /// Builds a `TextTheme` from our typography extension tokens.
  ///
  /// Maps our design system typography to Material's TextTheme:
  /// - displayLarge/Medium/Small -> display.large/medium/small
  /// - headlineLarge/Medium/Small -> heading.h1/h2/h3
  /// - titleLarge/Medium/Small -> heading.h4/h5/h6
  /// - bodyLarge/Medium/Small -> body.large/regular/small
  /// - labelLarge/Medium/Small -> button.regular/label.caption/label.overline
  static TextTheme _buildTextTheme(P24TypographyExtension typography) =>
      TextTheme(
        // Display styles
        displayLarge: typography.display.large,
        displayMedium: typography.display.medium,
        displaySmall: typography.display.small,

        // Headline styles (h1-h3)
        headlineLarge: typography.heading.h1,
        headlineMedium: typography.heading.h2,
        headlineSmall: typography.heading.h3,

        // Title styles (h4-h6)
        titleLarge: typography.heading.h4,
        titleMedium: typography.heading.h5,
        titleSmall: typography.heading.h6,

        // Body styles
        bodyLarge: typography.body.large,
        bodyMedium: typography.body.regular,
        bodySmall: typography.body.small,

        // Label styles
        labelLarge: typography.button.regular,
        labelMedium: typography.label.caption,
        labelSmall: typography.label.overline,
      );
}
