import 'package:asset_core/asset_core.dart';

/// Auto-generated icon assets.
///
/// Generated from: assets/icons/arrows
enum P24ArrowsIcons(
  /// The asset filename.
  final String filename,
) implements P24IconAsset {
  alignBottom('align-bottom.svg'),
  alignLeft('align-left.svg'),
  alignRight('align-right.svg'),
  alignTop('align-top.svg'),
  arrowCircleDownLeft('arrow-circle-down-left.svg'),
  arrowCircleDownRight('arrow-circle-down-right.svg'),
  arrowCircleDown('arrow-circle-down.svg'),
  arrowCircleLeft('arrow-circle-left.svg'),
  arrowCircleRight('arrow-circle-right.svg'),
  arrowCircleUpLeft('arrow-circle-up-left.svg'),
  arrowCircleUpRight('arrow-circle-up-right.svg'),
  arrowCircleUp('arrow-circle-up.svg'),
  arrowDownLeft('arrow-down-left.svg'),
  arrowDownRight('arrow-down-right.svg'),
  arrowDown('arrow-down.svg'),
  arrowLeft('arrow-left.svg'),
  arrowRight('arrow-right.svg'),
  arrowUpLeft('arrow-up-left.svg'),
  arrowUpRight('arrow-up-right.svg'),
  arrowUp('arrow-up.svg'),
  chevronDownDouble('chevron-down-double.svg'),
  chevronDown('chevron-down.svg'),
  chevronLeftDouble('chevron-left-double.svg'),
  chevronLeft('chevron-left.svg'),
  chevronRightDouble('chevron-right-double.svg'),
  chevronRight('chevron-right.svg'),
  chevronSelectorHorizontal('chevron-selector-horizontal.svg'),
  chevronSelectorVertical('chevron-selector-vertical.svg'),
  chevronUpDouble('chevron-up-double.svg'),
  chevronUp('chevron-up.svg'),
  expand('expand.svg'),
  minimize('minimize.svg'),
  refreshDouble('refresh-double.svg'),
  refresh('refresh.svg'),
  switchHorizontalAlt('switch-horizontal-alt.svg'),
  switchHorizontal('switch-horizontal.svg'),
  switchVerticalAlt('switch-vertical-alt.svg'),
  switchVertical('switch-vertical.svg'),
  trendDown('trend-down.svg'),
  trendUp('trend-up.svg');

  static const _basePath = 'assets/icons/arrows';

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
