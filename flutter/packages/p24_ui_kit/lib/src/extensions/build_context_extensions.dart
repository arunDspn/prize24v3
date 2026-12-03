import 'package:material_ui/material_ui.dart';
import 'package:p24_ui_kit/src/foundations/themes/extensions/p24_asset_extension.dart';
import 'package:p24_ui_kit/src/foundations/themes/extensions/p24_color_extension.dart';
import 'package:p24_ui_kit/src/foundations/themes/extensions/p24_radius_extension.dart';
import 'package:p24_ui_kit/src/foundations/themes/extensions/p24_shadow_extension.dart';
import 'package:p24_ui_kit/src/foundations/themes/extensions/p24_spacing_extension.dart';
import 'package:p24_ui_kit/src/foundations/themes/extensions/p24_typography_extension.dart';

/// Extension on [BuildContext] for easy access to theme extensions.
extension P24ThemeContextExtension on BuildContext {
  P24ColorExtension get colors =>
      Theme.of(this).extension<P24ColorExtension>()!;
  P24ColorExtension? get colorsOrNull =>
      Theme.of(this).extension<P24ColorExtension>();
  P24TypographyExtension get typography =>
      Theme.of(this).extension<P24TypographyExtension>()!;
  P24TypographyExtension? get typographyOrNull =>
      Theme.of(this).extension<P24TypographyExtension>();
  P24SpacingExtension get spacing =>
      Theme.of(this).extension<P24SpacingExtension>()!;
  P24SpacingExtension? get spacingOrNull =>
      Theme.of(this).extension<P24SpacingExtension>();
  P24RadiusExtension get radius =>
      Theme.of(this).extension<P24RadiusExtension>()!;
  P24RadiusExtension? get radiusOrNull =>
      Theme.of(this).extension<P24RadiusExtension>();
  P24ShadowExtension get shadow =>
      Theme.of(this).extension<P24ShadowExtension>()!;
  P24ShadowExtension? get shadowOrNull =>
      Theme.of(this).extension<P24ShadowExtension>();
  P24AssetExtension get assets =>
      Theme.of(this).extension<P24AssetExtension>()!;
  P24AssetExtension? get assetsOrNull =>
      Theme.of(this).extension<P24AssetExtension>();
  bool get isDarkMode => Theme.of(this).brightness == Brightness.dark;
  bool get isLightMode => Theme.of(this).brightness == Brightness.light;
}
