import 'package:material_ui/material_ui.dart';
import 'package:p24_ui_kit/src/foundations/themes/extensions/p24_color_extension.dart';
import 'package:p24_ui_kit/src/foundations/themes/extensions/p24_radius_extension.dart';
import 'package:p24_ui_kit/src/foundations/themes/extensions/p24_shadow_extension.dart';
import 'package:p24_ui_kit/src/foundations/themes/extensions/p24_spacing_extension.dart';

/// Card variant types with style mappings.
enum P24CardVariant() {
  /// Elevated card with shadow.
  elevated,

  /// Filled card with background color.
  filled,

  /// Outlined card with border.
  outlined;

  /// Returns the background color for this variant.
  Color backgroundColor(P24ColorExtension colors) => switch (this) {
    P24CardVariant.elevated => colors.background.card,
    P24CardVariant.filled => colors.background.cardSecondary,
    P24CardVariant.outlined => colors.background.card,
  };

  /// Returns the box shadow for this variant.
  List<BoxShadow>? boxShadow(P24ShadowExtension shadow) => switch (this) {
    P24CardVariant.elevated => shadow.sm,
    P24CardVariant.filled => null,
    P24CardVariant.outlined => null,
  };

  /// Returns the border for this variant.
  Border? border(P24ColorExtension colors) => switch (this) {
    P24CardVariant.elevated => null,
    P24CardVariant.filled => null,
    P24CardVariant.outlined => Border.all(color: colors.outline.main),
  };

  /// Builds the complete BoxDecoration for this variant.
  BoxDecoration decoration(
    P24ColorExtension colors,
    P24ShadowExtension shadow,
    BorderRadiusGeometry borderRadius,
  ) => BoxDecoration(
    color: backgroundColor(colors),
    borderRadius: borderRadius,
    boxShadow: boxShadow(shadow),
    border: border(colors),
  );

  /// Returns true if this variant has a shadow.
  bool get hasElevation => this == P24CardVariant.elevated;

  /// Returns true if this variant has a border.
  bool get hasBorder => this == P24CardVariant.outlined;
}

/// Card size presets with dimension mappings.
enum P24CardSize() {
  /// Small card with minimal padding.
  sm,

  /// Medium card with standard padding.
  md,

  /// Large card with generous padding.
  lg;

  /// Returns the default padding for this size.
  EdgeInsetsGeometry padding(P24SpacingExtension spacing) => switch (this) {
    P24CardSize.sm => spacing.insets.allSm,
    P24CardSize.md => spacing.insets.allMd,
    P24CardSize.lg => spacing.insets.allLg,
  };

  /// Returns the border radius for this size.
  BorderRadius borderRadius(P24RadiusExtension radius) => switch (this) {
    P24CardSize.sm => radius.border.sm,
    P24CardSize.md => radius.border.md,
    P24CardSize.lg => radius.border.lg,
  };
}
