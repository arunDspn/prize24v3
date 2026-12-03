import 'package:asset_core/src/p24_asset.dart';
import 'package:asset_core/src/p24_asset_category.dart';
import 'package:asset_core/src/p24_asset_type.dart';

/// Contract for animation assets.
abstract interface class P24AnimationAsset() implements P24Asset {
  static const double sizeSmall = 80.0;
  static const double sizeMedium = 120.0;
  static const double sizeLarge = 200.0;
  static const List<P24AssetType> supportedTypes = [P24AssetType.lottie];
  static const P24AssetCategory category = P24AssetCategory.animation;
  bool get shouldRepeat => false;
  bool get shouldAutoPlay => true;
}
