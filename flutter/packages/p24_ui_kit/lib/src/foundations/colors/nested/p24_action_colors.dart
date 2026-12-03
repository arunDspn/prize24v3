import 'package:material_ui/material_ui.dart';
import 'package:p24_ui_kit/src/foundations/colors/p24_color_foundation.dart';
import 'package:p24_ui_kit/src/foundations/colors/p24_color_token.dart';

/// Action button state colors.
@immutable
class const P24ActionStateColors({
  required final Color active,
  required final Color hover,
  required final Color disabled,

  /// Text, icon and border color for outlined, text and ghost buttons, which
  /// sit on the page background instead of on a filled surface. Null means
  /// [active] (and [hover] while hovered), which suits families whose fill
  /// tone already clears contrast. The dark theme sets a light tone because
  /// [active] is a fill tone that fails contrast on a dark background.
  final Color? content,
}) {
  P24ActionStateColors copyWith({
    Color? active,
    Color? hover,
    Color? disabled,
    Color? content,
  }) => P24ActionStateColors(
    active: active ?? this.active,
    hover: hover ?? this.hover,
    disabled: disabled ?? this.disabled,
    content: content ?? this.content,
  );

  P24ActionStateColors lerp(P24ActionStateColors? other, double t) {
    if (other == null) return this;
    return P24ActionStateColors(
      active: Color.lerp(active, other.active, t) ?? active,
      hover: Color.lerp(hover, other.hover, t) ?? hover,
      disabled: Color.lerp(disabled, other.disabled, t) ?? disabled,
      content: Color.lerp(content, other.content, t),
    );
  }
}

/// Action color variants for buttons and interactive elements.
@immutable
class const P24ActionColors({
  required final P24ActionStateColors primary,
  required final P24ActionStateColors secondary,
  required final P24ActionStateColors destructive,
  required final P24ActionStateColors success,
}) {
  /// Light theme action colors. `content` is the 700 tone (800 for success)
  /// for the families whose fill tone (600) is under 4.5:1 as text on the page.
  factory light() => const P24ActionColors(
    primary: P24ActionStateColors(
      active: P24ColorFoundation.actionPrimary,
      hover: P24ColorFoundation.actionPrimaryHover,
      disabled: P24ColorFoundation.actionPrimaryDisabled,
    ),
    secondary: P24ActionStateColors(
      active: P24ColorFoundation.actionSecondary,
      hover: P24ColorFoundation.actionSecondaryHover,
      disabled: P24ColorFoundation.actionSecondaryDisabled,
      content: P24ColorToken.secondary700,
    ),
    destructive: P24ActionStateColors(
      active: P24ColorFoundation.actionDestructive,
      hover: P24ColorFoundation.actionDestructiveHover,
      disabled: P24ColorFoundation.actionDestructiveDisabled,
      content: P24ColorToken.error700,
    ),
    success: P24ActionStateColors(
      active: P24ColorFoundation.actionSuccess,
      hover: P24ColorFoundation.actionSuccessHover,
      disabled: P24ColorFoundation.actionSuccessDisabled,
      content: P24ColorToken.success800,
    ),
  );

  /// Dark theme action colors. `primary.active` stays at primary600 (6.3:1
  /// on white); the other families step one tier darker for white-text
  /// contrast, hover brightens, disabled sinks toward the background. `content`
  /// is the 300 tone of each family: outlined, text and ghost buttons draw
  /// their text and border in it, since the fill tones measure 2.2-4.5:1 on
  /// the dark page background.
  factory dark() => const P24ActionColors(
    primary: P24ActionStateColors(
      active: P24ColorToken.primary600,
      hover: P24ColorToken.primary500,
      disabled: P24ColorToken.primary800,
      content: P24ColorToken.primary300,
    ),
    secondary: P24ActionStateColors(
      active: P24ColorToken.secondary700,
      hover: P24ColorToken.secondary600,
      disabled: P24ColorToken.secondary900,
      content: P24ColorToken.secondary300,
    ),
    destructive: P24ActionStateColors(
      active: P24ColorToken.error700,
      hover: P24ColorToken.error600,
      disabled: P24ColorToken.error900,
      content: P24ColorToken.error300,
    ),
    success: P24ActionStateColors(
      active: P24ColorToken.success700,
      hover: P24ColorToken.success600,
      disabled: P24ColorToken.success900,
      content: P24ColorToken.success300,
    ),
  );

  P24ActionColors copyWith({
    P24ActionStateColors? primary,
    P24ActionStateColors? secondary,
    P24ActionStateColors? destructive,
    P24ActionStateColors? success,
  }) => P24ActionColors(
    primary: primary ?? this.primary,
    secondary: secondary ?? this.secondary,
    destructive: destructive ?? this.destructive,
    success: success ?? this.success,
  );

  P24ActionColors lerp(P24ActionColors? other, double t) {
    if (other == null) return this;
    return P24ActionColors(
      primary: primary.lerp(other.primary, t),
      secondary: secondary.lerp(other.secondary, t),
      destructive: destructive.lerp(other.destructive, t),
      success: success.lerp(other.success, t),
    );
  }
}
