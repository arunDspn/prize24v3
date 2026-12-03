import 'package:material_ui/material_ui.dart';
import 'package:p24_ui_kit/src/foundations/themes/extensions/p24_color_extension.dart';
import 'package:p24_ui_kit/src/foundations/themes/extensions/p24_radius_extension.dart';
import 'package:p24_ui_kit/src/foundations/themes/extensions/p24_spacing_extension.dart';
import 'package:p24_ui_kit/src/foundations/themes/extensions/p24_typography_extension.dart';

/// Input field variant types with style mappings.
enum P24TextFieldVariant() {
  /// Bordered input with full border.
  bordered,

  /// Underlined input with bottom border only.
  underlined,

  /// Ghost input with no visible border in any state.
  ghost;

  /// Returns the border radius for this variant.
  BorderRadius borderRadius(P24RadiusExtension radius) => switch (this) {
    P24TextFieldVariant.bordered => radius.border.md,
    P24TextFieldVariant.underlined => BorderRadius.zero,
    P24TextFieldVariant.ghost => radius.border.sm,
  };

  /// Returns the input border based on state.
  InputBorder resolveBorder({
    required P24RadiusExtension radius,
    required Color color,
    required bool isFocused,
  }) {
    final borderRadius = this.borderRadius(radius);

    return switch (this) {
      P24TextFieldVariant.bordered => OutlineInputBorder(
        borderRadius: borderRadius,
        borderSide: BorderSide(color: color),
      ),
      P24TextFieldVariant.underlined => UnderlineInputBorder(
        borderSide: BorderSide(color: color),
      ),
      P24TextFieldVariant.ghost => OutlineInputBorder(
        borderRadius: borderRadius,
        borderSide: BorderSide.none,
      ),
    };
  }

  /// Whether this variant should show fill color only when focused.
  bool get showFillOnFocusOnly => this == P24TextFieldVariant.ghost;
}

/// Input field size presets with dimension mappings.
enum P24TextFieldSize({
  /// The height of the input field.
  required final double height,
}) {
  /// Small input (40px height).
  sm(height: 40),

  /// Medium input (48px height).
  md(height: 48),

  /// Large input (56px height).
  lg(height: 56);

  /// Returns the content padding for this size.
  EdgeInsetsGeometry contentPadding(P24SpacingExtension spacing) =>
      switch (this) {
        P24TextFieldSize.sm => EdgeInsets.symmetric(
          horizontal: spacing.sm,
          vertical: spacing.xs,
        ),
        P24TextFieldSize.md => EdgeInsets.symmetric(
          horizontal: spacing.md,
          vertical: spacing.sm,
        ),
        P24TextFieldSize.lg => EdgeInsets.symmetric(
          horizontal: spacing.lg,
          vertical: spacing.md,
        ),
      };

  /// Returns the text style for this size.
  TextStyle textStyle(P24TypographyExtension typography) => switch (this) {
    P24TextFieldSize.sm => typography.body.small,
    P24TextFieldSize.md => typography.body.regular,
    P24TextFieldSize.lg => typography.body.large,
  };

  /// Returns the icon size for this text field size.
  double get iconSize => switch (this) {
    P24TextFieldSize.sm => 18,
    P24TextFieldSize.md => 20,
    P24TextFieldSize.lg => 24,
  };
}

/// Input field state for resolving colors.
enum P24TextFieldState() {
  /// Normal/idle state.
  normal,

  /// Focused state.
  focused,

  /// Error state.
  error,

  /// Disabled state.
  disabled;

  /// Resolves the border color for this state.
  Color borderColor(P24ColorExtension colors) => switch (this) {
    P24TextFieldState.normal => colors.outline.main,
    P24TextFieldState.focused => colors.action.primary.active,
    P24TextFieldState.error => colors.action.destructive.active,
    P24TextFieldState.disabled => colors.outline.subtle,
  };

  /// Resolves the fill color for this state.
  Color fillColor(P24ColorExtension colors, {required bool isEnabled}) =>
      isEnabled ? colors.background.card : colors.background.cardSecondary;

  /// Resolves the text color for this state.
  Color textColor(P24ColorExtension colors) => switch (this) {
    P24TextFieldState.disabled => colors.foreground.disabled,
    _ => colors.foreground.main,
  };

  /// Resolves the label color for this state.
  Color labelColor(P24ColorExtension colors) => switch (this) {
    P24TextFieldState.error => colors.foreground.error,
    _ => colors.foreground.main,
  };

  /// Resolves the helper/error text color for this state.
  Color helperColor(P24ColorExtension colors) => switch (this) {
    P24TextFieldState.error => colors.foreground.error,
    _ => colors.foreground.subtle,
  };
}
