import 'dart:async';

import 'package:haptic_feedback/haptic_feedback.dart';

/// Fires haptic feedback without waiting for it.
///
/// Never throws and never delays the caller: a slow, missing or unmocked
/// haptic channel is swallowed, so a tap or a widget test is not blocked.
void triggerHaptic(HapticsType type) => unawaited(_vibrate(type));

Future<void> _vibrate(HapticsType type) async {
  try {
    if (await Haptics.canVibrate()) {
      await Haptics.vibrate(type);
    }
    // Feedback is best effort; any platform failure must stay silent.
    // ignore: avoid_catches_without_on_clauses
  } catch (_) {}
}
