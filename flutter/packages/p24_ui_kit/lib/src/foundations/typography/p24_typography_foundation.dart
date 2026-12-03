import 'package:material_ui/material_ui.dart';
import 'package:p24_ui_kit/src/foundations/typography/p24_font_family.dart';
import 'package:p24_ui_kit/src/foundations/typography/p24_typography_token.dart';

/// Typography foundation providing pre-configured text styles.
@immutable
class const P24TypographyFoundation({
  final P24FontFamily _fontFamily = const P24FontFamily(),

  /// Font size overrides by scale key: display1-3, h1-h6, bodyLarge, body,
  /// bodySmall, caption, overline. Missing keys keep the token size; button
  /// and code styles follow body, bodySmall and caption.
  final Map<String, double> _sizes = const <String, double>{},
}) {
  TextStyle get display1 => _fontFamily.headingTextStyle(
    fontSize: _sizes['display1'] ?? P24TypographyToken.sizeDisplay1,
    fontWeight: P24TypographyToken.weightBold,
    height: P24TypographyToken.heightDisplay,
    letterSpacing: P24TypographyToken.trackingTight,
  );
  TextStyle get display2 => _fontFamily.headingTextStyle(
    fontSize: _sizes['display2'] ?? P24TypographyToken.sizeDisplay2,
    fontWeight: P24TypographyToken.weightBold,
    height: P24TypographyToken.heightDisplay,
    letterSpacing: P24TypographyToken.trackingTight,
  );
  TextStyle get display3 => _fontFamily.headingTextStyle(
    fontSize: _sizes['display3'] ?? P24TypographyToken.sizeDisplay3,
    fontWeight: P24TypographyToken.weightBold,
    height: P24TypographyToken.heightDisplay,
    letterSpacing: P24TypographyToken.trackingTight,
  );

  TextStyle get h1 => _fontFamily.headingTextStyle(
    fontSize: _sizes['h1'] ?? P24TypographyToken.sizeH1,
    fontWeight: P24TypographyToken.weightBold,
    height: P24TypographyToken.heightHeading,
    letterSpacing: P24TypographyToken.trackingTight,
  );
  TextStyle get h2 => _fontFamily.headingTextStyle(
    fontSize: _sizes['h2'] ?? P24TypographyToken.sizeH2,
    fontWeight: P24TypographyToken.weightBold,
    height: P24TypographyToken.heightHeading,
    letterSpacing: P24TypographyToken.trackingTight,
  );
  TextStyle get h3 => _fontFamily.headingTextStyle(
    fontSize: _sizes['h3'] ?? P24TypographyToken.sizeH3,
    fontWeight: P24TypographyToken.weightSemiBold,
    height: P24TypographyToken.heightHeading,
    letterSpacing: P24TypographyToken.trackingNormal,
  );
  TextStyle get h4 => _fontFamily.headingTextStyle(
    fontSize: _sizes['h4'] ?? P24TypographyToken.sizeH4,
    fontWeight: P24TypographyToken.weightSemiBold,
    height: P24TypographyToken.heightHeading,
    letterSpacing: P24TypographyToken.trackingNormal,
  );
  TextStyle get h5 => _fontFamily.headingTextStyle(
    fontSize: _sizes['h5'] ?? P24TypographyToken.sizeH5,
    fontWeight: P24TypographyToken.weightSemiBold,
    height: P24TypographyToken.heightHeading,
    letterSpacing: P24TypographyToken.trackingNormal,
  );
  TextStyle get h6 => _fontFamily.headingTextStyle(
    fontSize: _sizes['h6'] ?? P24TypographyToken.sizeH6,
    fontWeight: P24TypographyToken.weightSemiBold,
    height: P24TypographyToken.heightHeading,
    letterSpacing: P24TypographyToken.trackingNormal,
  );

  TextStyle get bodyLarge => _fontFamily.bodyTextStyle(
    fontSize: _sizes['bodyLarge'] ?? P24TypographyToken.sizeBodyLarge,
    fontWeight: P24TypographyToken.weightRegular,
    height: P24TypographyToken.heightBody,
    letterSpacing: P24TypographyToken.trackingNormal,
  );
  TextStyle get body => _fontFamily.bodyTextStyle(
    fontSize: _sizes['body'] ?? P24TypographyToken.sizeBody,
    fontWeight: P24TypographyToken.weightRegular,
    height: P24TypographyToken.heightBody,
    letterSpacing: P24TypographyToken.trackingNormal,
  );
  TextStyle get bodySmall => _fontFamily.bodyTextStyle(
    fontSize: _sizes['bodySmall'] ?? P24TypographyToken.sizeBodySmall,
    fontWeight: P24TypographyToken.weightRegular,
    height: P24TypographyToken.heightBody,
    letterSpacing: P24TypographyToken.trackingNormal,
  );
  TextStyle get bodyLargeMedium => _fontFamily.bodyTextStyle(
    fontSize: _sizes['bodyLarge'] ?? P24TypographyToken.sizeBodyLarge,
    fontWeight: P24TypographyToken.weightMedium,
    height: P24TypographyToken.heightBody,
    letterSpacing: P24TypographyToken.trackingNormal,
  );
  TextStyle get bodyMedium => _fontFamily.bodyTextStyle(
    fontSize: _sizes['body'] ?? P24TypographyToken.sizeBody,
    fontWeight: P24TypographyToken.weightMedium,
    height: P24TypographyToken.heightBody,
    letterSpacing: P24TypographyToken.trackingNormal,
  );
  TextStyle get bodySmallMedium => _fontFamily.bodyTextStyle(
    fontSize: _sizes['bodySmall'] ?? P24TypographyToken.sizeBodySmall,
    fontWeight: P24TypographyToken.weightMedium,
    height: P24TypographyToken.heightBody,
    letterSpacing: P24TypographyToken.trackingNormal,
  );

  TextStyle get caption => _fontFamily.bodyTextStyle(
    fontSize: _sizes['caption'] ?? P24TypographyToken.sizeCaption,
    fontWeight: P24TypographyToken.weightRegular,
    height: P24TypographyToken.heightCaption,
    letterSpacing: P24TypographyToken.trackingNormal,
  );
  TextStyle get captionMedium => _fontFamily.bodyTextStyle(
    fontSize: _sizes['caption'] ?? P24TypographyToken.sizeCaption,
    fontWeight: P24TypographyToken.weightMedium,
    height: P24TypographyToken.heightCaption,
    letterSpacing: P24TypographyToken.trackingNormal,
  );
  TextStyle get overline => _fontFamily.bodyTextStyle(
    fontSize: _sizes['overline'] ?? P24TypographyToken.sizeOverline,
    fontWeight: P24TypographyToken.weightMedium,
    height: P24TypographyToken.heightCaption,
    letterSpacing: P24TypographyToken.trackingWider,
  );

  TextStyle get buttonLarge => _fontFamily.bodyTextStyle(
    fontSize: _sizes['body'] ?? P24TypographyToken.sizeBody,
    fontWeight: P24TypographyToken.weightSemiBold,
    height: P24TypographyToken.heightCaption,
    letterSpacing: P24TypographyToken.trackingWide,
  );
  TextStyle get button => _fontFamily.bodyTextStyle(
    fontSize: _sizes['bodySmall'] ?? P24TypographyToken.sizeBodySmall,
    fontWeight: P24TypographyToken.weightSemiBold,
    height: P24TypographyToken.heightCaption,
    letterSpacing: P24TypographyToken.trackingWide,
  );
  TextStyle get buttonSmall => _fontFamily.bodyTextStyle(
    fontSize: _sizes['caption'] ?? P24TypographyToken.sizeCaption,
    fontWeight: P24TypographyToken.weightSemiBold,
    height: P24TypographyToken.heightCaption,
    letterSpacing: P24TypographyToken.trackingWide,
  );

  TextStyle get code => _fontFamily.monoTextStyle(
    fontSize: _sizes['bodySmall'] ?? P24TypographyToken.sizeBodySmall,
    fontWeight: P24TypographyToken.weightRegular,
    height: P24TypographyToken.heightBody,
    letterSpacing: P24TypographyToken.trackingNormal,
  );
  TextStyle get codeSmall => _fontFamily.monoTextStyle(
    fontSize: _sizes['caption'] ?? P24TypographyToken.sizeCaption,
    fontWeight: P24TypographyToken.weightRegular,
    height: P24TypographyToken.heightCaption,
    letterSpacing: P24TypographyToken.trackingNormal,
  );
}
