import 'package:asset_core/asset_core.dart';

/// Auto-generated animation assets.
///
/// Generated from: assets/animations
enum P24Animations(
  /// The asset filename.
  final String filename, {

  /// The type of this asset.
  required final P24AssetType type,
}) implements P24AnimationAsset {
  maintenance('maintenance.json', type: P24AssetType.lottie),
  wifi('wifi.json', type: P24AssetType.lottie);

  static const _basePath = 'assets/animations';

  /// The full asset path.
  String get path => '$_basePath/$filename';

  /// The dark theme variant path, if any.
  String? get darkPath => null;

  @override
  P24AssetData get data => P24AssetData.lottie(
    path: path,
    darkPath: darkPath,
    packageName: 'p24_asset',
  );

  @override
  String get defaultSemanticLabel => _toReadableLabel(name);

  /// Converts camelCase enum name to human-readable label.
  static String _toReadableLabel(String name) {
    if (name.isEmpty) return name;
    final words = name.replaceAllMapped(
      RegExp('([A-Z])'),
      (m) => ' ${m.group(1)}',
    );
    return words.trim().replaceRange(0, 1, words.trim()[0].toUpperCase());
  }

  @override
  bool get shouldRepeat => false;

  @override
  bool get shouldAutoPlay => true;
}
