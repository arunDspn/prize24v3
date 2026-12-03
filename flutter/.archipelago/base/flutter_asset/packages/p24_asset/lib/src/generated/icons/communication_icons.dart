import 'package:asset_core/asset_core.dart';

/// Auto-generated icon assets.
///
/// Generated from: assets/icons/communication
enum P24CommunicationIcons(
  /// The asset filename.
  final String filename,
) implements P24IconAsset {
  annotationAlert('annotation-alert.svg'),
  annotationCheck('annotation-check.svg'),
  annotationDots('annotation-dots.svg'),
  annotationHeart('annotation-heart.svg'),
  annotationInfo('annotation-info.svg'),
  annotationPlus('annotation-plus.svg'),
  annotationQuestion('annotation-question.svg'),
  annotationX('annotation-x.svg'),
  annotation('annotation.svg'),
  headphones('headphones.svg'),
  mailClosed('mail-closed.svg'),
  mailOpen('mail-open.svg'),
  messageAlertCircle('message-alert-circle.svg'),
  messageChatCircle('message-chat-circle.svg'),
  messageCheckCircle('message-check-circle.svg'),
  messageCircle('message-circle.svg'),
  messageDotsCircle('message-dots-circle.svg'),
  messageNotificationCircle('message-notification-circle.svg'),
  messagePlusCircle('message-plus-circle.svg'),
  messageQuestionCircle('message-question-circle.svg'),
  messageSmileCircle('message-smile-circle.svg'),
  messageTextCircle('message-text-circle.svg'),
  phoneCall('phone-call.svg'),
  phoneHangUp('phone-hang-up.svg'),
  phone('phone.svg'),
  send('send.svg');

  static const _basePath = 'assets/icons/communication';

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
