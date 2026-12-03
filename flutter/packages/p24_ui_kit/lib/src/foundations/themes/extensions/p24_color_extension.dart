import 'package:material_ui/material_ui.dart';
import 'package:p24_ui_kit/src/foundations/colors/color_contrast.dart';
import 'package:p24_ui_kit/src/foundations/colors/nested/p24_action_colors.dart';
import 'package:p24_ui_kit/src/foundations/colors/nested/p24_background_colors.dart';
import 'package:p24_ui_kit/src/foundations/colors/nested/p24_foreground_colors.dart';
import 'package:p24_ui_kit/src/foundations/colors/nested/p24_outline_colors.dart';
import 'package:p24_ui_kit/src/foundations/colors/p24_color_foundation.dart';

/// Color theme extension for the design system.
@immutable
class const P24ColorExtension._({
  required final P24ForegroundColors foreground,
  required final P24BackgroundColors background,
  required final P24ActionColors action,
  required final P24OutlineColors outline,
  required final Color overlay,
}) extends ThemeExtension<P24ColorExtension> {
  factory light() => P24ColorExtension._(
    foreground: P24ForegroundColors.light(),
    background: P24BackgroundColors.light(),
    action: P24ActionColors.light(),
    outline: P24OutlineColors.light(),
    overlay: P24ColorFoundation.overlay,
  );

  factory dark() => P24ColorExtension._(
    foreground: P24ForegroundColors.dark(),
    background: P24BackgroundColors.dark(),
    action: P24ActionColors.dark(),
    outline: P24OutlineColors.dark(),
    overlay: P24ColorFoundation.overlayDark,
  );

  /// A readable foreground for a [background] only known at runtime (brand,
  /// API or user-chosen colours). Keeps [preferred] (default
  /// [P24ForegroundColors.main]) when it reaches 4.5:1, else black or white,
  /// whichever contrasts more. Static screens keep explicit tokens.
  Color onColor(Color background, {Color? preferred}) {
    final fg = preferred ?? foreground.main;
    if (contrastRatio(fg, background) >= 4.5) return fg;
    const black = Color(0xFF000000);
    const white = Color(0xFFFFFFFF);
    return contrastRatio(black, background) >= contrastRatio(white, background)
        ? black
        : white;
  }

  @override
  ThemeExtension<P24ColorExtension> copyWith({
    P24ForegroundColors? foreground,
    P24BackgroundColors? background,
    P24ActionColors? action,
    P24OutlineColors? outline,
    Color? overlay,
  }) => P24ColorExtension._(
    foreground: foreground ?? this.foreground,
    background: background ?? this.background,
    action: action ?? this.action,
    outline: outline ?? this.outline,
    overlay: overlay ?? this.overlay,
  );

  @override
  ThemeExtension<P24ColorExtension> lerp(
    covariant ThemeExtension<P24ColorExtension>? other,
    double t,
  ) {
    if (other is! P24ColorExtension) return this;
    return P24ColorExtension._(
      foreground: foreground.lerp(other.foreground, t),
      background: background.lerp(other.background, t),
      action: action.lerp(other.action, t),
      outline: outline.lerp(other.outline, t),
      overlay: Color.lerp(overlay, other.overlay, t) ?? overlay,
    );
  }
}
