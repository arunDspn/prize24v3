import 'package:material_ui/material_ui.dart';
import 'package:p24_ui_kit/src/foundations/typography/p24_font_family.dart';
import 'package:p24_ui_kit/src/foundations/typography/p24_typography_foundation.dart';

/// Typography theme extension for the design system.
@immutable
class const P24TypographyExtension._({
  required final P24DisplayTypography display,
  required final P24HeadingTypography heading,
  required final P24BodyTypography body,
  required final P24LabelTypography label,
  required final P24ButtonTypography button,
  required final P24CodeTypography code,
}) extends ThemeExtension<P24TypographyExtension> {
  /// [sizes] overrides the type scale by key (`h1`, `body`, ...), see
  /// [P24TypographyFoundation].
  factory standard({
    P24FontFamily? fontFamily,
    Map<String, double> sizes = const {},
  }) {
    final typography = P24TypographyFoundation(
      fontFamily: fontFamily ?? const P24FontFamily(),
      sizes: sizes,
    );
    return P24TypographyExtension._(
      display: P24DisplayTypography._(
        large: typography.display1,
        medium: typography.display2,
        small: typography.display3,
      ),
      heading: P24HeadingTypography._(
        h1: typography.h1,
        h2: typography.h2,
        h3: typography.h3,
        h4: typography.h4,
        h5: typography.h5,
        h6: typography.h6,
      ),
      body: P24BodyTypography._(
        large: typography.bodyLarge,
        regular: typography.body,
        small: typography.bodySmall,
        largeMedium: typography.bodyLargeMedium,
        medium: typography.bodyMedium,
        smallMedium: typography.bodySmallMedium,
      ),
      label: P24LabelTypography._(
        caption: typography.caption,
        captionMedium: typography.captionMedium,
        overline: typography.overline,
      ),
      button: P24ButtonTypography._(
        large: typography.buttonLarge,
        regular: typography.button,
        small: typography.buttonSmall,
      ),
      code: P24CodeTypography._(
        regular: typography.code,
        small: typography.codeSmall,
      ),
    );
  }

  @override
  ThemeExtension<P24TypographyExtension> copyWith({
    P24DisplayTypography? display,
    P24HeadingTypography? heading,
    P24BodyTypography? body,
    P24LabelTypography? label,
    P24ButtonTypography? button,
    P24CodeTypography? code,
  }) => P24TypographyExtension._(
    display: display ?? this.display,
    heading: heading ?? this.heading,
    body: body ?? this.body,
    label: label ?? this.label,
    button: button ?? this.button,
    code: code ?? this.code,
  );

  @override
  ThemeExtension<P24TypographyExtension> lerp(
    covariant ThemeExtension<P24TypographyExtension>? other,
    double t,
  ) {
    if (other is! P24TypographyExtension) return this;
    return P24TypographyExtension._(
      display: display.lerp(other.display, t),
      heading: heading.lerp(other.heading, t),
      body: body.lerp(other.body, t),
      label: label.lerp(other.label, t),
      button: button.lerp(other.button, t),
      code: code.lerp(other.code, t),
    );
  }
}

@immutable
class const P24DisplayTypography._({
  required final TextStyle large,
  required final TextStyle medium,
  required final TextStyle small,
}) {
  P24DisplayTypography lerp(P24DisplayTypography? other, double t) {
    if (other == null) return this;
    return P24DisplayTypography._(
      large: TextStyle.lerp(large, other.large, t) ?? large,
      medium: TextStyle.lerp(medium, other.medium, t) ?? medium,
      small: TextStyle.lerp(small, other.small, t) ?? small,
    );
  }
}

@immutable
class const P24HeadingTypography._({
  required final TextStyle h1,
  required final TextStyle h2,
  required final TextStyle h3,
  required final TextStyle h4,
  required final TextStyle h5,
  required final TextStyle h6,
}) {
  P24HeadingTypography lerp(P24HeadingTypography? other, double t) {
    if (other == null) return this;
    return P24HeadingTypography._(
      h1: TextStyle.lerp(h1, other.h1, t) ?? h1,
      h2: TextStyle.lerp(h2, other.h2, t) ?? h2,
      h3: TextStyle.lerp(h3, other.h3, t) ?? h3,
      h4: TextStyle.lerp(h4, other.h4, t) ?? h4,
      h5: TextStyle.lerp(h5, other.h5, t) ?? h5,
      h6: TextStyle.lerp(h6, other.h6, t) ?? h6,
    );
  }
}

@immutable
class const P24BodyTypography._({
  required final TextStyle large,
  required final TextStyle regular,
  required final TextStyle small,
  required final TextStyle largeMedium,
  required final TextStyle medium,
  required final TextStyle smallMedium,
}) {
  P24BodyTypography lerp(P24BodyTypography? other, double t) {
    if (other == null) return this;
    return P24BodyTypography._(
      large: TextStyle.lerp(large, other.large, t) ?? large,
      regular: TextStyle.lerp(regular, other.regular, t) ?? regular,
      small: TextStyle.lerp(small, other.small, t) ?? small,
      largeMedium:
          TextStyle.lerp(largeMedium, other.largeMedium, t) ?? largeMedium,
      medium: TextStyle.lerp(medium, other.medium, t) ?? medium,
      smallMedium:
          TextStyle.lerp(smallMedium, other.smallMedium, t) ?? smallMedium,
    );
  }
}

@immutable
class const P24LabelTypography._({
  required final TextStyle caption,
  required final TextStyle captionMedium,
  required final TextStyle overline,
}) {
  P24LabelTypography lerp(P24LabelTypography? other, double t) {
    if (other == null) return this;
    return P24LabelTypography._(
      caption: TextStyle.lerp(caption, other.caption, t) ?? caption,
      captionMedium:
          TextStyle.lerp(captionMedium, other.captionMedium, t) ??
          captionMedium,
      overline: TextStyle.lerp(overline, other.overline, t) ?? overline,
    );
  }
}

@immutable
class const P24ButtonTypography._({
  required final TextStyle large,
  required final TextStyle regular,
  required final TextStyle small,
}) {
  P24ButtonTypography lerp(P24ButtonTypography? other, double t) {
    if (other == null) return this;
    return P24ButtonTypography._(
      large: TextStyle.lerp(large, other.large, t) ?? large,
      regular: TextStyle.lerp(regular, other.regular, t) ?? regular,
      small: TextStyle.lerp(small, other.small, t) ?? small,
    );
  }
}

@immutable
class const P24CodeTypography._({
  required final TextStyle regular,
  required final TextStyle small,
}) {
  P24CodeTypography lerp(P24CodeTypography? other, double t) {
    if (other == null) return this;
    return P24CodeTypography._(
      regular: TextStyle.lerp(regular, other.regular, t) ?? regular,
      small: TextStyle.lerp(small, other.small, t) ?? small,
    );
  }
}
