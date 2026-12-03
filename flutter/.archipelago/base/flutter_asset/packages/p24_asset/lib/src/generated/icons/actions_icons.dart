import 'package:asset_core/asset_core.dart';

/// Auto-generated icon assets.
///
/// Generated from: assets/icons/actions
enum P24ActionsIcons(
  /// The asset filename.
  final String filename,
) implements P24IconAsset {
  copy('copy.svg'),
  downloadCloud('download-cloud.svg'),
  download('download.svg'),
  editPencil('edit-pencil.svg'),
  eyeOff('eye-off.svg'),
  eye('eye.svg'),
  filterFunnel('filter-funnel.svg'),
  flagReport('flag-report.svg'),
  heartCircle('heart-circle.svg'),
  heartHand('heart-hand.svg'),
  heart('heart.svg'),
  hearts('hearts.svg'),
  linkBroken('link-broken.svg'),
  linkExternal('link-external.svg'),
  link('link.svg'),
  logIn('log-in.svg'),
  logOut('log-out.svg'),
  menuGrid('menu-grid.svg'),
  menu('menu.svg'),
  pin('pin.svg'),
  save('save.svg'),
  search('search.svg'),
  settingsCog('settings-cog.svg'),
  settings('settings.svg'),
  shareAlt('share-alt.svg'),
  share('share.svg'),
  speedometer('speedometer.svg'),
  starFilled('star-filled.svg'),
  star('star.svg'),
  target('target.svg'),
  translate('translate.svg'),
  trash('trash.svg'),
  uploadCloud('upload-cloud.svg'),
  upload('upload.svg'),
  zoomIn('zoom-in.svg'),
  zoomOut('zoom-out.svg');

  static const _basePath = 'assets/icons/actions';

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
