import 'package:material_ui/material_ui.dart';
import 'package:p24_ui_kit/src/foundations/radius/p24_radius_token.dart';

/// Radius theme extension for the design system.
@immutable
class const P24RadiusExtension._({
  required final double none,
  required final double xs,
  required final double sm,
  required final double md,
  required final double lg,
  required final double xl,
  required final double xl2,
  required final double full,
}) extends ThemeExtension<P24RadiusExtension> {
  factory standard() => const P24RadiusExtension._(
    none: P24RadiusToken.none,
    xs: P24RadiusToken.xs,
    sm: P24RadiusToken.sm,
    md: P24RadiusToken.md,
    lg: P24RadiusToken.lg,
    xl: P24RadiusToken.xl,
    xl2: P24RadiusToken.xl2,
    full: P24RadiusToken.full,
  );

  /// Presets read this extension's values, so `copyWith(md: 20)` reaches
  /// every `radius.border.md` reader.
  P24BorderRadiusPresets get border => P24BorderRadiusPresets._(this);
  P24RadiusPresets get circular => P24RadiusPresets._(this);

  @override
  ThemeExtension<P24RadiusExtension> copyWith({
    double? none,
    double? xs,
    double? sm,
    double? md,
    double? lg,
    double? xl,
    double? xl2,
    double? full,
    @Deprecated('Ignored: presets derive from the radius values.')
    P24BorderRadiusPresets? border,
    @Deprecated('Ignored: presets derive from the radius values.')
    P24RadiusPresets? circular,
  }) => P24RadiusExtension._(
    none: none ?? this.none,
    xs: xs ?? this.xs,
    sm: sm ?? this.sm,
    md: md ?? this.md,
    lg: lg ?? this.lg,
    xl: xl ?? this.xl,
    xl2: xl2 ?? this.xl2,
    full: full ?? this.full,
  );

  @override
  ThemeExtension<P24RadiusExtension> lerp(
    covariant ThemeExtension<P24RadiusExtension>? other,
    double t,
  ) {
    if (other is! P24RadiusExtension) return this;
    double l(double a, double b, double t) => a + (b - a) * t;
    return P24RadiusExtension._(
      none: l(none, other.none, t),
      xs: l(xs, other.xs, t),
      sm: l(sm, other.sm, t),
      md: l(md, other.md, t),
      lg: l(lg, other.lg, t),
      xl: l(xl, other.xl, t),
      xl2: l(xl2, other.xl2, t),
      full: l(full, other.full, t),
    );
  }
}

@immutable
class const P24BorderRadiusPresets._(final P24RadiusExtension _radius) {
  BorderRadius get none => BorderRadius.circular(_radius.none);
  BorderRadius get xs => BorderRadius.circular(_radius.xs);
  BorderRadius get sm => BorderRadius.circular(_radius.sm);
  BorderRadius get md => BorderRadius.circular(_radius.md);
  BorderRadius get lg => BorderRadius.circular(_radius.lg);
  BorderRadius get xl => BorderRadius.circular(_radius.xl);
  BorderRadius get xl2 => BorderRadius.circular(_radius.xl2);
  BorderRadius get full => BorderRadius.circular(_radius.full);
}

@immutable
class const P24RadiusPresets._(final P24RadiusExtension _radius) {
  Radius get none => Radius.circular(_radius.none);
  Radius get xs => Radius.circular(_radius.xs);
  Radius get sm => Radius.circular(_radius.sm);
  Radius get md => Radius.circular(_radius.md);
  Radius get lg => Radius.circular(_radius.lg);
  Radius get xl => Radius.circular(_radius.xl);
  Radius get xl2 => Radius.circular(_radius.xl2);
  Radius get full => Radius.circular(_radius.full);
}
