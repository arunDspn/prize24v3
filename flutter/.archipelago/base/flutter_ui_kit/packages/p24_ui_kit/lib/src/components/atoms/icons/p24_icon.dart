import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:p24_asset/p24_asset.dart';
import 'package:p24_ui_kit/src/components/atoms/assets/p24_asset_widget.dart';

/// A unified icon widget that renders either Flutter [IconData] or
/// [P24IconAsset] from the design system.
///
/// This provides a consistent API for rendering icons regardless of source:
/// ```dart
/// // Using Flutter IconData
/// P24Icon(icon: Icons.search, size: 24)
///
/// // Using design system asset
/// P24Icon(asset: P24ActionsIcons.search, size: 24)
///
/// // Named constructors for clarity
/// P24Icon.data(Icons.search, size: 24)
/// P24Icon.asset(P24ActionsIcons.search, size: 24)
/// ```
class P24Icon extends StatelessWidget {
  /// Creates an [P24Icon] with either [icon] or [asset].
  ///
  /// Exactly one of [icon] or [asset] must be provided.
  const new({
    this.icon,
    this.asset,
    this.size = 24,
    this.color,
    this.semanticLabel,
    super.key,
  }) : assert(
         (icon != null) != (asset != null),
         'Exactly one of icon or asset must be provided',
       );

  /// Creates an [P24Icon] from Flutter [IconData].
  const new data(
    IconData this.icon, {
    this.size = 24,
    this.color,
    this.semanticLabel,
    super.key,
  }) : asset = null;

  /// Creates an [P24Icon] from design system [P24IconAsset].
  const new asset(
    P24IconAsset this.asset, {
    this.size = 24,
    this.color,
    this.semanticLabel,
    super.key,
  }) : icon = null;

  /// The Flutter icon data to display.
  final IconData? icon;

  /// The design system icon asset to display.
  final P24IconAsset? asset;

  /// The size of the icon (width and height).
  final double size;

  /// The color to apply to the icon.
  final Color? color;

  /// Semantic label for accessibility.
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    if (icon case final iconData?) {
      return Icon(
        iconData,
        size: size,
        color: color,
        semanticLabel: semanticLabel,
      );
    }

    if (asset case final iconAsset?) {
      return P24AssetWidget.icon(
        iconAsset,
        size: size,
        color: color,
        semanticLabel: semanticLabel,
      );
    }

    // This should never happen due to assertion
    return SizedBox.square(dimension: size);
  }

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(DiagnosticsProperty<IconData?>('icon', icon))
      ..add(DiagnosticsProperty<P24IconAsset?>('asset', asset))
      ..add(DoubleProperty('size', size))
      ..add(ColorProperty('color', color))
      ..add(StringProperty('semanticLabel', semanticLabel));
  }
}
