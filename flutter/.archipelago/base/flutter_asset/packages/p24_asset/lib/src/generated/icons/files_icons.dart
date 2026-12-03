import 'package:asset_core/asset_core.dart';

/// Auto-generated icon assets.
///
/// Generated from: assets/icons/files
enum P24FilesIcons(
  /// The asset filename.
  final String filename,
) implements P24IconAsset {
  atom('atom.svg'),
  awardBadge('award-badge.svg'),
  awardMedal('award-medal.svg'),
  bookOpen('book-open.svg'),
  box('box.svg'),
  briefcase('briefcase.svg'),
  clipboard('clipboard.svg'),
  compass('compass.svg'),
  fileCheck('file-check.svg'),
  fileDownload('file-download.svg'),
  fileGraph('file-graph.svg'),
  fileHeart('file-heart.svg'),
  fileHistory('file-history.svg'),
  fileLines('file-lines.svg'),
  fileMinus('file-minus.svg'),
  filePlus('file-plus.svg'),
  fileQuestion('file-question.svg'),
  fileSearch('file-search.svg'),
  fileX('file-x.svg'),
  file('file.svg'),
  folderCheck('folder-check.svg'),
  folderClosed('folder-closed.svg'),
  folderDownload('folder-download.svg'),
  folderLock('folder-lock.svg'),
  folderMinus('folder-minus.svg'),
  folderPlus('folder-plus.svg'),
  folderQuestion('folder-question.svg'),
  folderSearch('folder-search.svg'),
  folderX('folder-x.svg'),
  folder('folder.svg'),
  graduationHat('graduation-hat.svg'),
  newspaper('newspaper.svg'),
  paperclip('paperclip.svg'),
  trophy('trophy.svg');

  static const _basePath = 'assets/icons/files';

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
