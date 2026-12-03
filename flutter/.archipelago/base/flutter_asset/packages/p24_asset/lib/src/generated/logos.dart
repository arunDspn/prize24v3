import 'package:asset_core/asset_core.dart';

/// Auto-generated logo assets.
///
/// Generated from: assets/logos
enum P24Logos(
  /// The asset filename.
  final String filename, {

  /// The type of this asset.
  required final P24AssetType type,
  final String? _darkFilename,
}) implements P24LogoAsset {
  appLogo(
    'app_logo.svg',
    type: P24AssetType.svg,
    darkFilename: 'app_logo_dark.svg',
  );

  static const _basePath = 'assets/logos';

  /// The full asset path.
  String get path => '$_basePath/$filename';

  /// The dark theme variant path, if any.
  String? get darkPath =>
      _darkFilename != null ? '$_basePath/$_darkFilename' : null;

  @override
  P24AssetData get data => P24AssetData.logo(
    path: path,
    type: type,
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
}
