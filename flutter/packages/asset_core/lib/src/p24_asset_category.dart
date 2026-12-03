/// Defines the category/purpose of an asset.
enum P24AssetCategory() {
  animation,
  icon,
  illustration,
  logo,
}

extension P24AssetCategoryExtension on P24AssetCategory {
  String get directoryName => switch (this) {
    P24AssetCategory.animation => 'animations',
    P24AssetCategory.icon => 'icons',
    P24AssetCategory.illustration => 'illustrations',
    P24AssetCategory.logo => 'logos',
  };

  bool get defaultColorOverride => switch (this) {
    P24AssetCategory.animation => false,
    P24AssetCategory.icon => true,
    P24AssetCategory.illustration => false,
    P24AssetCategory.logo => false,
  };
}
