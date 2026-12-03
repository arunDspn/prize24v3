import 'package:asset_core/asset_core.dart';

/// Auto-generated icon assets.
///
/// Generated from: assets/icons/maps
enum P24MapsIcons(
  /// The asset filename.
  final String filename,
) implements P24IconAsset {
  cloud('cloud.svg'),
  compass('compass.svg'),
  darkMoon('dark-moon.svg'),
  globeWeb('globe-web.svg'),
  globe('globe.svg'),
  lightSun('light-sun.svg'),
  mapSquare('map-square.svg'),
  map('map.svg'),
  mark('mark.svg'),
  markerPin('marker-pin.svg'),
  navigationPointerOff('navigation-pointer-off.svg'),
  navigationPointer('navigation-pointer.svg'),
  passport('passport.svg'),
  rocket('rocket.svg'),
  route('route.svg'),
  stars('stars.svg'),
  ticket('ticket.svg'),
  waves('waves.svg');

  static const _basePath = 'assets/icons/maps';

  /// The full asset path.
  String get path => '$_basePath/$filename';

  /// The dark theme variant path, if any.
  String? get darkPath => null;

  @override
  P24AssetData get data => P24AssetData.icon(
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
}
