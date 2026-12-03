/// Defines the rendering type of an asset.
enum P24AssetType() {
  lottie,
  raster,
  svg,
}

extension P24AssetTypeExtension on P24AssetType {
  List<String> get extensions => switch (this) {
    P24AssetType.lottie => ['.json', '.lottie'],
    P24AssetType.raster => ['.png', '.jpg', '.jpeg', '.webp'],
    P24AssetType.svg => ['.svg'],
  };

  bool get supportsColorOverride => switch (this) {
    P24AssetType.lottie => false,
    P24AssetType.raster => true,
    P24AssetType.svg => true,
  };

  bool get supportsAnimation => this == P24AssetType.lottie;
  bool get isSvg => this == P24AssetType.svg;
  bool get isLottie => this == P24AssetType.lottie;
  bool get isRaster => this == P24AssetType.raster;

  String get fileExtension => switch (this) {
    P24AssetType.lottie => '.json',
    P24AssetType.raster => '.png',
    P24AssetType.svg => '.svg',
  };

  static P24AssetType fromPath(String path) {
    final lowerPath = path.toLowerCase();
    if (lowerPath.endsWith('.json') || lowerPath.endsWith('.lottie')) {
      return P24AssetType.lottie;
    }
    if (lowerPath.endsWith('.svg')) return P24AssetType.svg;
    if (lowerPath.endsWith('.png') ||
        lowerPath.endsWith('.jpg') ||
        lowerPath.endsWith('.jpeg') ||
        lowerPath.endsWith('.webp')) {
      return P24AssetType.raster;
    }
    throw ArgumentError('Unknown asset type for path: $path');
  }
}
