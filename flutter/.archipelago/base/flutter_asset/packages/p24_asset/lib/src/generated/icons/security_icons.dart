import 'package:asset_core/asset_core.dart';

/// Auto-generated icon assets.
///
/// Generated from: assets/icons/security
enum P24SecurityIcons(
  /// The asset filename.
  final String filename,
) implements P24IconAsset {
  biometric('biometric.svg'),
  faceId('face-id.svg'),
  fingerprint('fingerprint.svg'),
  key('key.svg'),
  lockKeyholeCircle('lock-keyhole-circle.svg'),
  lockUnlocked('lock-unlocked.svg'),
  lock('lock.svg'),
  passcodeLock('passcode-lock.svg'),
  passcodeTyping('passcode-typing.svg'),
  passcode('passcode.svg'),
  scan('scan.svg'),
  shieldDollar('shield-dollar.svg'),
  shieldOff('shield-off.svg'),
  shieldOn('shield-on.svg'),
  shieldPlus('shield-plus.svg'),
  shieldTick('shield-tick.svg'),
  shieldZap('shield-zap.svg');

  static const _basePath = 'assets/icons/security';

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
