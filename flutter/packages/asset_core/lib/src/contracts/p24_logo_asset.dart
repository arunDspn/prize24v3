import 'package:asset_core/src/p24_asset.dart';
import 'package:asset_core/src/p24_asset_category.dart';
import 'package:asset_core/src/p24_asset_type.dart';

/// Contract for logo assets.
abstract interface class P24LogoAsset() implements P24Asset {
  static const double sizeSmall = 32.0;
  static const double sizeMedium = 48.0;
  static const double sizeLarge = 64.0;
  static const List<P24AssetType> supportedTypes = [
    P24AssetType.svg,
    P24AssetType.raster,
  ];
  static const P24AssetCategory category = P24AssetCategory.logo;
}
