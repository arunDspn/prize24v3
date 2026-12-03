import 'package:material_ui/material_ui.dart';
import 'package:p24_ui_kit/src/foundations/colors/p24_color_foundation.dart';

/// Outline/border color variants for the design system.
@immutable
class const P24OutlineColors({
  required final Color main,
  required final Color strong,
  required final Color subtle,
  required final Color focus,
}) {
  factory light() => const P24OutlineColors(
    main: P24ColorFoundation.outlineMain,
    strong: P24ColorFoundation.outlineStrong,
    subtle: P24ColorFoundation.outlineSubtle,
    focus: P24ColorFoundation.outlineFocus,
  );

  factory dark() => const P24OutlineColors(
    main: P24ColorFoundation.outlineMainDark,
    strong: P24ColorFoundation.outlineStrongDark,
    subtle: P24ColorFoundation.outlineSubtleDark,
    focus: P24ColorFoundation.outlineFocusDark,
  );

  P24OutlineColors copyWith({
    Color? main,
    Color? strong,
    Color? subtle,
    Color? focus,
  }) => P24OutlineColors(
    main: main ?? this.main,
    strong: strong ?? this.strong,
    subtle: subtle ?? this.subtle,
    focus: focus ?? this.focus,
  );

  P24OutlineColors lerp(P24OutlineColors? other, double t) {
    if (other == null) return this;
    return P24OutlineColors(
      main: Color.lerp(main, other.main, t) ?? main,
      strong: Color.lerp(strong, other.strong, t) ?? strong,
      subtle: Color.lerp(subtle, other.subtle, t) ?? subtle,
      focus: Color.lerp(focus, other.focus, t) ?? focus,
    );
  }
}
