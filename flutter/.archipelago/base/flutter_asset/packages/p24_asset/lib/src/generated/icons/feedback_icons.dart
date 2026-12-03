import 'package:asset_core/asset_core.dart';

/// Auto-generated icon assets.
///
/// Generated from: assets/icons/feedback
enum P24FeedbackIcons(
  /// The asset filename.
  final String filename,
) implements P24IconAsset {
  alertCircle('alert-circle.svg'),
  alertOctagon('alert-octagon.svg'),
  alertTriangle('alert-triangle.svg'),
  announcementMegaphone('announcement-megaphone.svg'),
  dislikeThumbsUp('dislike-thumbs-up.svg'),
  likeThumbsDown('like-thumbs-down.svg'),
  notificationBellOff('notification-bell-off.svg'),
  notificationBellRinging('notification-bell-ringing.svg'),
  notificationBell('notification-bell.svg');

  static const _basePath = 'assets/icons/feedback';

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
