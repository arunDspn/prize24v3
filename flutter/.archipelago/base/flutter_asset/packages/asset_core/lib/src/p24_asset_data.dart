import 'package:asset_core/src/p24_asset_category.dart';
import 'package:asset_core/src/p24_asset_type.dart';
import 'package:meta/meta.dart';

/// Immutable data class containing all metadata for an asset.
@immutable
final class P24AssetData {
  const new({
    required this.path,
    required this.type,
    required this.category,
    this.darkPath,
    this.colorOverride = false,
    this.packageName,
  });

  const new icon({
    required this.path,
    this.darkPath,
    this.colorOverride = true,
    this.packageName,
  }) : type = P24AssetType.svg,
       category = P24AssetCategory.icon;

  const new illustration({
    required this.path,
    required this.type,
    this.darkPath,
    this.colorOverride = false,
    this.packageName,
  }) : category = P24AssetCategory.illustration;

  const new lottie({required this.path, this.darkPath, this.packageName})
    : type = P24AssetType.lottie,
      category = P24AssetCategory.animation,
      colorOverride = false;

  const new logo({
    required this.path,
    required this.type,
    this.darkPath,
    this.colorOverride = false,
    this.packageName,
  }) : category = P24AssetCategory.logo;

  final String path;
  final String? darkPath;
  final P24AssetType type;
  final P24AssetCategory category;
  final bool colorOverride;
  final String? packageName;

  bool get hasThemeVariant => darkPath != null;

  P24AssetData copyWith({
    String? path,
    String? darkPath,
    P24AssetType? type,
    P24AssetCategory? category,
    bool? colorOverride,
    String? packageName,
  }) => P24AssetData(
    path: path ?? this.path,
    darkPath: darkPath ?? this.darkPath,
    type: type ?? this.type,
    category: category ?? this.category,
    colorOverride: colorOverride ?? this.colorOverride,
    packageName: packageName ?? this.packageName,
  );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is P24AssetData &&
          path == other.path &&
          darkPath == other.darkPath &&
          type == other.type &&
          category == other.category &&
          colorOverride == other.colorOverride &&
          packageName == other.packageName;

  @override
  int get hashCode =>
      Object.hash(path, darkPath, type, category, colorOverride, packageName);
}
