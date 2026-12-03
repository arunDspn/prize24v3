import 'package:asset_core/asset_core.dart';

/// Auto-generated icon assets.
///
/// Generated from: assets/icons/essentials
enum P24EssentialsIcons(
  /// The asset filename.
  final String filename,
) implements P24IconAsset {
  checkCircle('check-circle.svg'),
  checkVerified('check-verified.svg'),
  check('check.svg'),
  dot('dot.svg'),
  dotsGrid('dots-grid.svg'),
  dotsHorizontal('dots-horizontal.svg'),
  dotsVertical('dots-vertical.svg'),
  doubleDot('double-dot.svg'),
  drag('drag.svg'),
  helpCircle('help-circle.svg'),
  infoCircle('info-circle.svg'),
  magicWand('magic-wand.svg'),
  minusCircle('minus-circle.svg'),
  minus('minus.svg'),
  plusCircle('plus-circle.svg'),
  plus('plus.svg'),
  slashCircle('slash-circle.svg'),
  xCircle('x-circle.svg'),
  xClose('x-close.svg'),
  xSmall('x-small.svg'),
  zapFast('zap-fast.svg'),
  zapOff('zap-off.svg'),
  zap('zap.svg');

  static const _basePath = 'assets/icons/essentials';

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
