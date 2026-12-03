import 'package:flutter/foundation.dart';
import 'package:p24_ui_kit/src/components/atoms/display/p24_countdown_timer.dart'
    show P24CountdownTimer;

/// Controller for [P24CountdownTimer] that provides pause, resume,
/// and reset capabilities.
///
/// ```dart
/// final controller = P24CountdownController();
///
/// // In widget tree
/// P24CountdownTimer.duration(
///   duration: Duration(minutes: 5),
///   controller: controller,
/// )
///
/// // Control
/// controller.pause();
/// controller.resume();
/// controller.reset();
/// ```
class P24CountdownController() extends ChangeNotifier {
  _P24CountdownControllerCallback? _callback;

  bool _isPaused = false;

  /// Whether the countdown is currently paused.
  bool get isPaused => _isPaused;

  /// Pauses the countdown timer.
  void pause() {
    _isPaused = true;
    _callback?.onPause();
    notifyListeners();
  }

  /// Resumes the countdown timer.
  void resume() {
    _isPaused = false;
    _callback?.onResume();
    notifyListeners();
  }

  /// Resets the countdown timer to the original duration.
  void reset() {
    _isPaused = false;
    _callback?.onReset();
    notifyListeners();
  }

  /// Starts the countdown timer manually.
  void start() {
    _isPaused = false;
    _callback?.onStart();
    notifyListeners();
  }
}

/// Internal callback interface for the countdown controller.
abstract class _P24CountdownControllerCallback() {
  void onPause();
  void onResume();
  void onReset();
  void onStart();
}

/// Mixin for widget state to implement controller callbacks.
mixin P24CountdownControllerMixin implements _P24CountdownControllerCallback {
  /// Attaches the controller to this widget.
  void attachController(P24CountdownController? controller) {
    controller?._callback = this;
  }

  /// Detaches the controller from this widget.
  void detachController(P24CountdownController? controller) {
    controller?._callback = null;
  }
}
