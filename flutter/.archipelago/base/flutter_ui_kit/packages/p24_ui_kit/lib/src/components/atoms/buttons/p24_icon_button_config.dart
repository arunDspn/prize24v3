import 'package:material_ui/material_ui.dart';
import 'package:p24_ui_kit/src/foundations/themes/extensions/p24_color_extension.dart';
import 'package:p24_ui_kit/src/foundations/themes/extensions/p24_radius_extension.dart';

/// Icon button variant types with color mappings.
enum P24IconButtonVariant() {
  /// Filled icon button with primary color.
  filled,

  /// Filled icon button with tonal/secondary color.
  filledTonal,

  /// Outlined icon button with border.
  outlined,

  /// Standard icon button without background.
  standard;

  /// Returns the background color based on widget states.
  Color resolveBackgroundColor(
    Set<WidgetState> states,
    P24ColorExtension colors, {
    required bool isSelected,
  }) {
    if (isSelected) {
      if (states.contains(WidgetState.disabled)) {
        return colors.action.primary.disabled;
      }
      if (states.contains(WidgetState.pressed) ||
          states.contains(WidgetState.hovered)) {
        return colors.action.primary.hover;
      }
      return colors.action.primary.active;
    }

    if (states.contains(WidgetState.disabled)) {
      return switch (this) {
        P24IconButtonVariant.filled => colors.action.primary.disabled,
        P24IconButtonVariant.filledTonal => colors.action.secondary.disabled,
        P24IconButtonVariant.outlined ||
        P24IconButtonVariant.standard => Colors.transparent,
      };
    }

    if (states.contains(WidgetState.pressed)) {
      return switch (this) {
        P24IconButtonVariant.filled => colors.action.primary.hover,
        P24IconButtonVariant.filledTonal => colors.action.secondary.hover,
        P24IconButtonVariant.outlined || P24IconButtonVariant.standard =>
          colors.action.primary.active.withValues(alpha: 0.1),
      };
    }

    if (states.contains(WidgetState.hovered)) {
      return switch (this) {
        P24IconButtonVariant.filled => colors.action.primary.hover,
        P24IconButtonVariant.filledTonal => colors.action.secondary.hover,
        P24IconButtonVariant.outlined || P24IconButtonVariant.standard =>
          colors.action.primary.active.withValues(alpha: 0.05),
      };
    }

    return switch (this) {
      P24IconButtonVariant.filled => colors.action.primary.active,
      P24IconButtonVariant.filledTonal => colors.action.secondary.active,
      P24IconButtonVariant.outlined ||
      P24IconButtonVariant.standard => Colors.transparent,
    };
  }

  /// Returns the foreground (icon) color based on widget states.
  Color resolveForegroundColor(
    Set<WidgetState> states,
    P24ColorExtension colors, {
    required bool isSelected,
  }) {
    if (isSelected) {
      if (states.contains(WidgetState.disabled)) {
        return colors.foreground.disabled;
      }
      return colors.foreground.inverse;
    }

    if (states.contains(WidgetState.disabled)) {
      return colors.foreground.disabled;
    }

    if (states.contains(WidgetState.pressed) ||
        states.contains(WidgetState.hovered)) {
      return switch (this) {
        P24IconButtonVariant.filled => colors.foreground.inverse,
        P24IconButtonVariant.filledTonal => colors.foreground.main,
        P24IconButtonVariant.outlined ||
        P24IconButtonVariant.standard => colors.action.primary.hover,
      };
    }

    return switch (this) {
      P24IconButtonVariant.filled => colors.foreground.inverse,
      P24IconButtonVariant.filledTonal => colors.foreground.main,
      P24IconButtonVariant.outlined ||
      P24IconButtonVariant.standard => colors.foreground.main,
    };
  }

  /// Returns the border color based on widget states.
  Color? resolveBorderColor(Set<WidgetState> states, P24ColorExtension colors) {
    if (!isOutlined) return null;

    if (states.contains(WidgetState.disabled)) {
      return colors.outline.subtle;
    }

    if (states.contains(WidgetState.pressed) ||
        states.contains(WidgetState.hovered)) {
      return colors.action.primary.hover;
    }

    return colors.outline.main;
  }

  /// Returns the default background color (active state).
  Color backgroundColor(P24ColorExtension colors, {required bool isSelected}) =>
      resolveBackgroundColor({}, colors, isSelected: isSelected);

  /// Returns the default foreground color (active state).
  Color foregroundColor(P24ColorExtension colors, {required bool isSelected}) =>
      resolveForegroundColor({}, colors, isSelected: isSelected);

  /// Returns true if this variant uses a filled style.
  bool get isFilled => switch (this) {
    P24IconButtonVariant.filled || P24IconButtonVariant.filledTonal => true,
    P24IconButtonVariant.outlined || P24IconButtonVariant.standard => false,
  };

  /// Returns true if this variant uses an outlined style.
  bool get isOutlined => this == P24IconButtonVariant.outlined;
}

/// Icon button size presets with dimension mappings.
enum P24IconButtonSize({
  /// Button container size.
  required final double buttonSize,

  /// Icon size within the button.
  required final double iconSize,
}) {
  /// Small icon button (32px).
  sm(buttonSize: 32, iconSize: 16),

  /// Medium icon button (40px).
  md(buttonSize: 40, iconSize: 24),

  /// Large icon button (48px).
  lg(buttonSize: 48, iconSize: 28);

  /// Returns the border radius for this size.
  BorderRadius borderRadius(P24RadiusExtension radius) => switch (this) {
    P24IconButtonSize.sm => radius.border.sm,
    P24IconButtonSize.md => radius.border.md,
    P24IconButtonSize.lg => radius.border.lg,
  };
}
