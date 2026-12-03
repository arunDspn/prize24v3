import 'package:asset_core/src/p24_asset.dart';
import 'package:asset_core/src/p24_asset_category.dart';
import 'package:asset_core/src/p24_asset_type.dart';

/// Contract for icon assets.
abstract interface class P24IconAsset() implements P24Asset {
  static const double sizeSmall = 16.0;
  static const double sizeMedium = 24.0;
  static const double sizeLarge = 32.0;
  static const List<P24AssetType> supportedTypes = [P24AssetType.svg];
  static const P24AssetCategory category = P24AssetCategory.icon;
}
