import 'package:material_ui/material_ui.dart';
import 'package:p24_ui_kit/src/foundations/colors/p24_color_foundation.dart';

/// Background color variants for the design system.
@immutable
class const P24BackgroundColors({
  required final Color main,
  required final Color subtle,
  required final Color strong,
  required final Color inverse,
  required final Color card,
  required final Color cardSecondary,
  required final Color success,
  required final Color warning,
  required final Color error,
  required final Color info,
}) {
  factory light() => const P24BackgroundColors(
    main: P24ColorFoundation.bgMain,
    subtle: P24ColorFoundation.bgSubtle,
    strong: P24ColorFoundation.bgStrong,
    inverse: P24ColorFoundation.bgInverse,
    card: P24ColorFoundation.bgCard,
    cardSecondary: P24ColorFoundation.bgCardSecondary,
    success: P24ColorFoundation.successBg,
    warning: P24ColorFoundation.warningBg,
    error: P24ColorFoundation.errorBg,
    info: P24ColorFoundation.infoBg,
  );

  factory dark() => const P24BackgroundColors(
    main: P24ColorFoundation.bgMainDark,
    subtle: P24ColorFoundation.bgSubtleDark,
    strong: P24ColorFoundation.bgStrongDark,
    inverse: P24ColorFoundation.bgInverseDark,
    card: P24ColorFoundation.bgCardDark,
    cardSecondary: P24ColorFoundation.bgCardSecondaryDark,
    success: P24ColorFoundation.successBgDark,
    warning: P24ColorFoundation.warningBgDark,
    error: P24ColorFoundation.errorBgDark,
    info: P24ColorFoundation.infoBgDark,
  );

  P24BackgroundColors copyWith({
    Color? main,
    Color? subtle,
    Color? strong,
    Color? inverse,
    Color? card,
    Color? cardSecondary,
    Color? success,
    Color? warning,
    Color? error,
    Color? info,
  }) => P24BackgroundColors(
    main: main ?? this.main,
    subtle: subtle ?? this.subtle,
    strong: strong ?? this.strong,
    inverse: inverse ?? this.inverse,
    card: card ?? this.card,
    cardSecondary: cardSecondary ?? this.cardSecondary,
    success: success ?? this.success,
    warning: warning ?? this.warning,
    error: error ?? this.error,
    info: info ?? this.info,
  );

  P24BackgroundColors lerp(P24BackgroundColors? other, double t) {
    if (other == null) return this;
    return P24BackgroundColors(
      main: Color.lerp(main, other.main, t) ?? main,
      subtle: Color.lerp(subtle, other.subtle, t) ?? subtle,
      strong: Color.lerp(strong, other.strong, t) ?? strong,
      inverse: Color.lerp(inverse, other.inverse, t) ?? inverse,
      card: Color.lerp(card, other.card, t) ?? card,
      cardSecondary:
          Color.lerp(cardSecondary, other.cardSecondary, t) ?? cardSecondary,
      success: Color.lerp(success, other.success, t) ?? success,
      warning: Color.lerp(warning, other.warning, t) ?? warning,
      error: Color.lerp(error, other.error, t) ?? error,
      info: Color.lerp(info, other.info, t) ?? info,
    );
  }
}
