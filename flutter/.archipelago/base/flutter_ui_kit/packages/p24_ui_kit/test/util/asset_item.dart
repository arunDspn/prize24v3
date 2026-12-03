import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:p24_asset/p24_asset.dart';
import 'package:p24_ui_kit/p24_ui_kit.dart';

/// A widget that displays an asset with its name label below.
class const AssetItem({
  required final P24Asset asset,
  super.key,
  final double size = 24,
  final Color? color,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final isIcon = asset is P24IconAsset;
    final isAnimation = asset is P24AnimationAsset;
    final isLogo = asset is P24LogoAsset;

    return SizedBox(
      width: size + 40,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: size,
            height: size,
            child: isIcon
                ? P24AssetWidget.icon(
                    asset as P24IconAsset,
                    size: size,
                    color: color,
                  )
                : isAnimation
                ? P24AssetWidget.animation(
                    asset as P24AnimationAsset,
                    size: size,
                    animate: false,
                  )
                : isLogo
                ? P24AssetWidget.logo(
                    asset as P24LogoAsset,
                    width: size,
                    height: size,
                  )
                : P24AssetWidget(asset, width: size, height: size),
          ),
          const SizedBox(height: 4),
          Text(
            _label,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 8),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  String get _label => asset.toString().split('.').last;

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties.add(DiagnosticsProperty<P24Asset>('asset', asset));
    properties.add(DoubleProperty('size', size));
    properties.add(ColorProperty('color', color));
  }
}
