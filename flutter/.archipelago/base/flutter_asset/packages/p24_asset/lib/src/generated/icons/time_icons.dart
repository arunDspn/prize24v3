import 'package:asset_core/asset_core.dart';

/// Auto-generated icon assets.
///
/// Generated from: assets/icons/time
enum P24TimeIcons(
  /// The asset filename.
  final String filename,
) implements P24IconAsset {
  alarmClockOff('alarm-clock-off.svg'),
  alarmClockPlus('alarm-clock-plus.svg'),
  alarmClock('alarm-clock.svg'),
  calendarCheck('calendar-check.svg'),
  calendarHeart('calendar-heart.svg'),
  calendarMinus('calendar-minus.svg'),
  calendarPlus('calendar-plus.svg'),
  calendar('calendar.svg'),
  clockFastForward('clock-fast-forward.svg'),
  clockRefresh('clock-refresh.svg'),
  clockRewind('clock-rewind.svg'),
  clockStopwatch('clock-stopwatch.svg'),
  clock('clock.svg'),
  hourglass('hourglass.svg');

  static const _basePath = 'assets/icons/time';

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
