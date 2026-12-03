import 'package:material_ui/material_ui.dart';
import 'package:p24_ui_kit/src/foundations/colors/p24_color_foundation.dart';

/// Foreground color variants for the design system.
@immutable
class const P24ForegroundColors({
  required final Color main,
  required final Color subtle,
  required final Color muted,
  required final Color disabled,
  required final Color inverse,
  required final Color success,
  required final Color warning,
  required final Color error,
  required final Color info,
  required final Color primary,
}) {
  factory light() => const P24ForegroundColors(
    main: P24ColorFoundation.foregroundMain,
    subtle: P24ColorFoundation.foregroundSubtle,
    muted: P24ColorFoundation.foregroundMuted,
    disabled: P24ColorFoundation.foregroundDisabled,
    inverse: P24ColorFoundation.foregroundInverse,
    success: P24ColorFoundation.foregroundSuccess,
    warning: P24ColorFoundation.foregroundWarning,
    error: P24ColorFoundation.foregroundError,
    info: P24ColorFoundation.foregroundInfo,
    primary: P24ColorFoundation.foregroundPrimary,
  );

  factory dark() => const P24ForegroundColors(
    main: P24ColorFoundation.foregroundMainDark,
    subtle: P24ColorFoundation.foregroundSubtleDark,
    muted: P24ColorFoundation.foregroundMutedDark,
    disabled: P24ColorFoundation.foregroundDisabledDark,
    inverse: P24ColorFoundation.foregroundInverseDark,
    success: P24ColorFoundation.foregroundSuccessDark,
    warning: P24ColorFoundation.foregroundWarningDark,
    error: P24ColorFoundation.foregroundErrorDark,
    info: P24ColorFoundation.foregroundInfoDark,
    primary: P24ColorFoundation.foregroundPrimaryDark,
  );

  P24ForegroundColors copyWith({
    Color? main,
    Color? subtle,
    Color? muted,
    Color? disabled,
    Color? inverse,
    Color? success,
    Color? warning,
    Color? error,
    Color? info,
    Color? primary,
  }) => P24ForegroundColors(
    main: main ?? this.main,
    subtle: subtle ?? this.subtle,
    muted: muted ?? this.muted,
    disabled: disabled ?? this.disabled,
    inverse: inverse ?? this.inverse,
    success: success ?? this.success,
    warning: warning ?? this.warning,
    error: error ?? this.error,
    info: info ?? this.info,
    primary: primary ?? this.primary,
  );

  P24ForegroundColors lerp(P24ForegroundColors? other, double t) {
    if (other == null) return this;
    return P24ForegroundColors(
      main: Color.lerp(main, other.main, t) ?? main,
      subtle: Color.lerp(subtle, other.subtle, t) ?? subtle,
      muted: Color.lerp(muted, other.muted, t) ?? muted,
      disabled: Color.lerp(disabled, other.disabled, t) ?? disabled,
      inverse: Color.lerp(inverse, other.inverse, t) ?? inverse,
      success: Color.lerp(success, other.success, t) ?? success,
      warning: Color.lerp(warning, other.warning, t) ?? warning,
      error: Color.lerp(error, other.error, t) ?? error,
      info: Color.lerp(info, other.info, t) ?? info,
      primary: Color.lerp(primary, other.primary, t) ?? primary,
    );
  }
}
