import 'package:material_ui/material_ui.dart';
import 'package:p24_ui_kit/src/foundations/colors/nested/p24_action_colors.dart';
import 'package:p24_ui_kit/src/foundations/colors/p24_color_token.dart';
import 'package:p24_ui_kit/src/foundations/themes/extensions/p24_color_extension.dart';
import 'package:p24_ui_kit/src/foundations/themes/extensions/p24_radius_extension.dart';
import 'package:p24_ui_kit/src/foundations/themes/extensions/p24_spacing_extension.dart';
import 'package:p24_ui_kit/src/foundations/themes/extensions/p24_typography_extension.dart';

/// Button style types.
enum P24ButtonStyle() {
  /// Filled button with solid background.
  filled,

  /// Outlined button with border.
  outlined,

  /// Text-only button without background or border.
  text,

  /// Ghost button — minimal, no background until hovered/pressed.
  ghost,
}

/// Button color variants.
enum P24ButtonColor() {
  /// Primary/brand color.
  primary,

  /// Secondary/neutral color.
  secondary,

  /// Destructive/danger color.
  destructive,

  /// Success color.
  success,
}

/// Extension methods for button styling.
extension P24ButtonStyleX on P24ButtonStyle {
  /// Returns the background color based on widget states and color variant.
  Color resolveBackgroundColor(
    Set<WidgetState> states,
    P24ColorExtension colors,
    P24ButtonColor colorVariant,
  ) {
    final actionColors = _getActionColors(colors, colorVariant);

    if (states.contains(WidgetState.disabled)) {
      return switch (this) {
        P24ButtonStyle.filled => actionColors.disabled,
        P24ButtonStyle.outlined ||
        P24ButtonStyle.text ||
        P24ButtonStyle.ghost => Colors.transparent,
      };
    }

    if (states.contains(WidgetState.pressed)) {
      return switch (this) {
        P24ButtonStyle.filled => actionColors.hover,
        P24ButtonStyle.outlined ||
        P24ButtonStyle.text ||
        P24ButtonStyle.ghost => actionColors.active.withValues(alpha: 0.1),
      };
    }

    if (states.contains(WidgetState.hovered)) {
      return switch (this) {
        P24ButtonStyle.filled => actionColors.hover,
        P24ButtonStyle.outlined ||
        P24ButtonStyle.text ||
        P24ButtonStyle.ghost => actionColors.active.withValues(alpha: 0.05),
      };
    }

    return switch (this) {
      P24ButtonStyle.filled => actionColors.active,
      P24ButtonStyle.outlined ||
      P24ButtonStyle.text ||
      P24ButtonStyle.ghost => Colors.transparent,
    };
  }

  /// Returns the foreground (text/icon) color based on widget states.
  ///
  /// Filled buttons use white text on colored backgrounds.
  /// Outlined, text, and ghost buttons use the action color.
  Color resolveForegroundColor(
    Set<WidgetState> states,
    P24ColorExtension colors,
    P24ButtonColor colorVariant,
  ) {
    final actionColors = _getActionColors(colors, colorVariant);

    if (states.contains(WidgetState.disabled)) {
      return colors.foreground.disabled;
    }

    if (states.contains(WidgetState.pressed) ||
        states.contains(WidgetState.hovered)) {
      return switch (this) {
        P24ButtonStyle.filled => P24ColorToken.white,
        P24ButtonStyle.outlined ||
        P24ButtonStyle.text ||
        P24ButtonStyle.ghost => actionColors.content ?? actionColors.hover,
      };
    }

    return switch (this) {
      P24ButtonStyle.filled => P24ColorToken.white,
      P24ButtonStyle.outlined ||
      P24ButtonStyle.text ||
      P24ButtonStyle.ghost => actionColors.content ?? actionColors.active,
    };
  }

  /// Returns the border color based on widget states.
  Color? resolveBorderColor(
    Set<WidgetState> states,
    P24ColorExtension colors,
    P24ButtonColor colorVariant,
  ) {
    if (this != P24ButtonStyle.outlined) return null;

    final actionColors = _getActionColors(colors, colorVariant);

    if (states.contains(WidgetState.disabled)) {
      return actionColors.disabled;
    }

    if (states.contains(WidgetState.pressed) ||
        states.contains(WidgetState.hovered)) {
      return actionColors.content ?? actionColors.hover;
    }

    return actionColors.content ?? actionColors.active;
  }

  /// Returns the default background color (active state).
  Color backgroundColor(
    P24ColorExtension colors,
    P24ButtonColor colorVariant,
  ) => resolveBackgroundColor({}, colors, colorVariant);

  /// Returns the default foreground color (active state).
  Color foregroundColor(
    P24ColorExtension colors,
    P24ButtonColor colorVariant,
  ) => resolveForegroundColor({}, colors, colorVariant);

  /// Returns true if this style uses a filled appearance.
  bool get isFilled => this == P24ButtonStyle.filled;

  /// Returns true if this style uses an outlined appearance.
  bool get isOutlined => this == P24ButtonStyle.outlined;

  /// Returns true if this style uses a text-only appearance.
  bool get isText => this == P24ButtonStyle.text;

  /// Returns true if this style uses a ghost appearance.
  bool get isGhost => this == P24ButtonStyle.ghost;

  P24ActionStateColors _getActionColors(
    P24ColorExtension colors,
    P24ButtonColor colorVariant,
  ) => switch (colorVariant) {
    P24ButtonColor.primary => colors.action.primary,
    P24ButtonColor.secondary => colors.action.secondary,
    P24ButtonColor.destructive => colors.action.destructive,
    P24ButtonColor.success => colors.action.success,
  };
}

/// Button size presets with dimension mappings.
enum P24ButtonSize({
  /// Minimum height for this size.
  required final double minHeight,

  /// Icon size for this size.
  required final double iconSize,
}) {
  /// Small button (32px height).
  sm(minHeight: 32, iconSize: 16),

  /// Medium button (48px height, the minimum touch target).
  md(minHeight: 48, iconSize: 20),

  /// Large button (56px height).
  lg(minHeight: 56, iconSize: 24);

  /// Returns the padding for this size.
  EdgeInsetsGeometry padding(P24SpacingExtension spacing) => switch (this) {
    P24ButtonSize.sm => spacing.insets.horizontalMd.copyWith(
      top: spacing.xs,
      bottom: spacing.xs,
    ),
    P24ButtonSize.md => spacing.insets.horizontalLg.copyWith(
      top: spacing.sm,
      bottom: spacing.sm,
    ),
    P24ButtonSize.lg => spacing.insets.horizontalXl.copyWith(
      top: spacing.md,
      bottom: spacing.md,
    ),
  };

  /// Returns the border radius for this size.
  BorderRadius borderRadius(P24RadiusExtension radius) => switch (this) {
    P24ButtonSize.sm => radius.border.sm,
    P24ButtonSize.md => radius.border.md,
    P24ButtonSize.lg => radius.border.lg,
  };

  /// Returns the text style for this size (without color).
  TextStyle textStyle(P24TypographyExtension typography) => switch (this) {
    P24ButtonSize.sm => typography.button.small,
    P24ButtonSize.md => typography.button.regular,
    P24ButtonSize.lg => typography.button.large,
  };
}
