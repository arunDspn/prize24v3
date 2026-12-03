import 'package:material_ui/material_ui.dart';
import 'package:p24_ui_kit/src/foundations/shadows/p24_shadow_foundation.dart';

/// Shadow theme extension for the design system.
@immutable
class const P24ShadowExtension._({
  required final List<BoxShadow> none,
  required final List<BoxShadow> xs,
  required final List<BoxShadow> sm,
  required final List<BoxShadow> md,
  required final List<BoxShadow> lg,
  required final List<BoxShadow> xl,
  required final List<BoxShadow> xl2,
}) extends ThemeExtension<P24ShadowExtension> {
  factory light() => const P24ShadowExtension._(
    none: P24ShadowFoundation.none,
    xs: P24ShadowFoundation.xs,
    sm: P24ShadowFoundation.sm,
    md: P24ShadowFoundation.md,
    lg: P24ShadowFoundation.lg,
    xl: P24ShadowFoundation.xl,
    xl2: P24ShadowFoundation.xl2,
  );

  factory dark() => const P24ShadowExtension._(
    none: P24ShadowFoundation.none,
    xs: P24ShadowFoundation.xsDark,
    sm: P24ShadowFoundation.smDark,
    md: P24ShadowFoundation.mdDark,
    lg: P24ShadowFoundation.lgDark,
    xl: P24ShadowFoundation.xlDark,
    xl2: P24ShadowFoundation.xl2Dark,
  );

  @override
  ThemeExtension<P24ShadowExtension> copyWith({
    List<BoxShadow>? none,
    List<BoxShadow>? xs,
    List<BoxShadow>? sm,
    List<BoxShadow>? md,
    List<BoxShadow>? lg,
    List<BoxShadow>? xl,
    List<BoxShadow>? xl2,
  }) => P24ShadowExtension._(
    none: none ?? this.none,
    xs: xs ?? this.xs,
    sm: sm ?? this.sm,
    md: md ?? this.md,
    lg: lg ?? this.lg,
    xl: xl ?? this.xl,
    xl2: xl2 ?? this.xl2,
  );

  @override
  ThemeExtension<P24ShadowExtension> lerp(
    covariant ThemeExtension<P24ShadowExtension>? other,
    double t,
  ) {
    if (other is! P24ShadowExtension) return this;
    return P24ShadowExtension._(
      none: BoxShadow.lerpList(none, other.none, t) ?? none,
      xs: BoxShadow.lerpList(xs, other.xs, t) ?? xs,
      sm: BoxShadow.lerpList(sm, other.sm, t) ?? sm,
      md: BoxShadow.lerpList(md, other.md, t) ?? md,
      lg: BoxShadow.lerpList(lg, other.lg, t) ?? lg,
      xl: BoxShadow.lerpList(xl, other.xl, t) ?? xl,
      xl2: BoxShadow.lerpList(xl2, other.xl2, t) ?? xl2,
    );
  }
}
