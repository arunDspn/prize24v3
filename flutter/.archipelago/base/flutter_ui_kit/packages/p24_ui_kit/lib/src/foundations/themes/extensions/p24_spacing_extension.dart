import 'package:material_ui/material_ui.dart';
import 'package:p24_ui_kit/src/foundations/spacing/p24_spacing_foundation.dart';
import 'package:p24_ui_kit/src/foundations/spacing/p24_spacing_token.dart';

/// Spacing theme extension for the design system.
@immutable
class const P24SpacingExtension._({
  required final double none,
  required final double xxs,
  required final double xs,
  required final double sm,
  required final double md,
  required final double lg,
  required final double xl,
  required final double xl2,
  required final double xl3,
  required final double xl4,
  required final double xl5,
  required final double xl6,
  required final P24SpacingInsets insets,
}) extends ThemeExtension<P24SpacingExtension> {
  factory standard() => const P24SpacingExtension._(
    none: P24SpacingToken.none,
    xxs: P24SpacingToken.xxs,
    xs: P24SpacingToken.xs,
    sm: P24SpacingToken.sm,
    md: P24SpacingToken.md,
    lg: P24SpacingToken.lg,
    xl: P24SpacingToken.xl,
    xl2: P24SpacingToken.xl2,
    xl3: P24SpacingToken.xl3,
    xl4: P24SpacingToken.xl4,
    xl5: P24SpacingToken.xl5,
    xl6: P24SpacingToken.xl6,
    insets: P24SpacingInsets._(),
  );

  @override
  ThemeExtension<P24SpacingExtension> copyWith({
    double? none,
    double? xxs,
    double? xs,
    double? sm,
    double? md,
    double? lg,
    double? xl,
    double? xl2,
    double? xl3,
    double? xl4,
    double? xl5,
    double? xl6,
    P24SpacingInsets? insets,
  }) => P24SpacingExtension._(
    none: none ?? this.none,
    xxs: xxs ?? this.xxs,
    xs: xs ?? this.xs,
    sm: sm ?? this.sm,
    md: md ?? this.md,
    lg: lg ?? this.lg,
    xl: xl ?? this.xl,
    xl2: xl2 ?? this.xl2,
    xl3: xl3 ?? this.xl3,
    xl4: xl4 ?? this.xl4,
    xl5: xl5 ?? this.xl5,
    xl6: xl6 ?? this.xl6,
    insets: insets ?? this.insets,
  );

  @override
  ThemeExtension<P24SpacingExtension> lerp(
    covariant ThemeExtension<P24SpacingExtension>? other,
    double t,
  ) {
    if (other is! P24SpacingExtension) return this;
    double l(double a, double b, double t) => a + (b - a) * t;
    return P24SpacingExtension._(
      none: l(none, other.none, t),
      xxs: l(xxs, other.xxs, t),
      xs: l(xs, other.xs, t),
      sm: l(sm, other.sm, t),
      md: l(md, other.md, t),
      lg: l(lg, other.lg, t),
      xl: l(xl, other.xl, t),
      xl2: l(xl2, other.xl2, t),
      xl3: l(xl3, other.xl3, t),
      xl4: l(xl4, other.xl4, t),
      xl5: l(xl5, other.xl5, t),
      xl6: l(xl6, other.xl6, t),
      insets: insets,
    );
  }
}

/// Pre-configured EdgeInsets using spacing tokens.
@immutable
class const P24SpacingInsets._() {
  EdgeInsets get allNone => P24SpacingFoundation.allNone;
  EdgeInsets get allXxs => P24SpacingFoundation.allXxs;
  EdgeInsets get allXs => P24SpacingFoundation.allXs;
  EdgeInsets get allSm => P24SpacingFoundation.allSm;
  EdgeInsets get allMd => P24SpacingFoundation.allMd;
  EdgeInsets get allLg => P24SpacingFoundation.allLg;
  EdgeInsets get allXl => P24SpacingFoundation.allXl;
  EdgeInsets get allXl2 => P24SpacingFoundation.allXl2;
  EdgeInsets get allXl3 => P24SpacingFoundation.allXl3;
  EdgeInsets get allXl4 => P24SpacingFoundation.allXl4;

  EdgeInsets get horizontalXxs => P24SpacingFoundation.horizontalXxs;
  EdgeInsets get horizontalXs => P24SpacingFoundation.horizontalXs;
  EdgeInsets get horizontalSm => P24SpacingFoundation.horizontalSm;
  EdgeInsets get horizontalMd => P24SpacingFoundation.horizontalMd;
  EdgeInsets get horizontalLg => P24SpacingFoundation.horizontalLg;
  EdgeInsets get horizontalXl => P24SpacingFoundation.horizontalXl;
  EdgeInsets get horizontalXl2 => P24SpacingFoundation.horizontalXl2;
  EdgeInsets get horizontalXl3 => P24SpacingFoundation.horizontalXl3;
  EdgeInsets get horizontalXl4 => P24SpacingFoundation.horizontalXl4;

  EdgeInsets get verticalXxs => P24SpacingFoundation.verticalXxs;
  EdgeInsets get verticalXs => P24SpacingFoundation.verticalXs;
  EdgeInsets get verticalSm => P24SpacingFoundation.verticalSm;
  EdgeInsets get verticalMd => P24SpacingFoundation.verticalMd;
  EdgeInsets get verticalLg => P24SpacingFoundation.verticalLg;
  EdgeInsets get verticalXl => P24SpacingFoundation.verticalXl;
  EdgeInsets get verticalXl2 => P24SpacingFoundation.verticalXl2;
  EdgeInsets get verticalXl3 => P24SpacingFoundation.verticalXl3;
  EdgeInsets get verticalXl4 => P24SpacingFoundation.verticalXl4;
}
