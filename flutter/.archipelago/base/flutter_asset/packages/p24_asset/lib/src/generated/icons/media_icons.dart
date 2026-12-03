import 'package:asset_core/asset_core.dart';

/// Auto-generated icon assets.
///
/// Generated from: assets/icons/media
enum P24MediaIcons(
  /// The asset filename.
  final String filename,
) implements P24IconAsset {
  cameraOff('camera-off.svg'),
  camera('camera.svg'),
  fastBackward('fast-backward.svg'),
  fastForward('fast-forward.svg'),
  flashOff('flash-off.svg'),
  flash('flash.svg'),
  imageCheck('image-check.svg'),
  imagePlus('image-plus.svg'),
  imageUserPlus('image-user-plus.svg'),
  imageUserX('image-user-x.svg'),
  imageUser('image-user.svg'),
  imageX('image-x.svg'),
  image('image.svg'),
  laptop('laptop.svg'),
  lightbulb('lightbulb.svg'),
  microphoneOff('microphone-off.svg'),
  microphone('microphone.svg'),
  monitor('monitor.svg'),
  pauseCircle('pause-circle.svg'),
  playCircle('play-circle.svg'),
  play('play.svg'),
  recording('recording.svg'),
  repeat('repeat.svg'),
  shuffle('shuffle.svg'),
  signal('signal.svg'),
  stopCircle('stop-circle.svg'),
  stop('stop.svg'),
  tablet('tablet.svg'),
  videoRecorderOff('video-recorder-off.svg'),
  videoRecorder('video-recorder.svg'),
  volumeMax('volume-max.svg'),
  volumeMin('volume-min.svg'),
  volumeMinus('volume-minus.svg'),
  volumeMute('volume-mute.svg'),
  volumePlus('volume-plus.svg'),
  wifiOff('wifi-off.svg'),
  wifi('wifi.svg');

  static const _basePath = 'assets/icons/media';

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
