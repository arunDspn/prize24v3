import 'package:asset_core/src/p24_asset.dart';
import 'package:asset_core/src/p24_asset_category.dart';
import 'package:asset_core/src/p24_asset_type.dart';

/// Contract for illustration assets.
abstract interface class P24IllustrationAsset() implements P24Asset {
  static const double sizeSmall = 120.0;
  static const double sizeMedium = 200.0;
  static const double sizeLarge = 300.0;
  static const List<P24AssetType> supportedTypes = [
    P24AssetType.svg,
    P24AssetType.raster,
  ];
  static const P24AssetCategory category = P24AssetCategory.illustration;
}
