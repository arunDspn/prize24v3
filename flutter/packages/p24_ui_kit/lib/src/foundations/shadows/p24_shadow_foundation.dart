import 'package:material_ui/material_ui.dart';
import 'package:p24_ui_kit/src/foundations/shadows/p24_shadow_token.dart';

/// Shadow foundation providing pre-configured box shadows.
abstract final class P24ShadowFoundation() {
  static const List<BoxShadow> none = [];

  static const List<BoxShadow> xs = [
    BoxShadow(
      color: P24ShadowToken.shadowColor,
      blurRadius: P24ShadowToken.blurXs,
      offset: P24ShadowToken.offsetXs,
    ),
  ];
  static const List<BoxShadow> sm = [
    BoxShadow(
      color: P24ShadowToken.shadowColor,
      blurRadius: P24ShadowToken.blurSm,
      offset: P24ShadowToken.offsetSm,
    ),
  ];
  static const List<BoxShadow> md = [
    BoxShadow(
      color: P24ShadowToken.shadowColor,
      blurRadius: P24ShadowToken.blurMd,
      offset: P24ShadowToken.offsetMd,
    ),
  ];
  static const List<BoxShadow> lg = [
    BoxShadow(
      color: P24ShadowToken.shadowColor,
      blurRadius: P24ShadowToken.blurLg,
      offset: P24ShadowToken.offsetLg,
    ),
  ];
  static const List<BoxShadow> xl = [
    BoxShadow(
      color: P24ShadowToken.shadowColor,
      blurRadius: P24ShadowToken.blurXl,
      offset: P24ShadowToken.offsetXl,
    ),
  ];
  static const List<BoxShadow> xl2 = [
    BoxShadow(
      color: P24ShadowToken.shadowColor,
      blurRadius: P24ShadowToken.blur2xl,
      offset: P24ShadowToken.offset2xl,
    ),
  ];

  static const List<BoxShadow> xsDark = [
    BoxShadow(
      color: P24ShadowToken.shadowColorDark,
      blurRadius: P24ShadowToken.blurXs,
      offset: P24ShadowToken.offsetXs,
    ),
  ];
  static const List<BoxShadow> smDark = [
    BoxShadow(
      color: P24ShadowToken.shadowColorDark,
      blurRadius: P24ShadowToken.blurSm,
      offset: P24ShadowToken.offsetSm,
    ),
  ];
  static const List<BoxShadow> mdDark = [
    BoxShadow(
      color: P24ShadowToken.shadowColorDark,
      blurRadius: P24ShadowToken.blurMd,
      offset: P24ShadowToken.offsetMd,
    ),
  ];
  static const List<BoxShadow> lgDark = [
    BoxShadow(
      color: P24ShadowToken.shadowColorDark,
      blurRadius: P24ShadowToken.blurLg,
      offset: P24ShadowToken.offsetLg,
    ),
  ];
  static const List<BoxShadow> xlDark = [
    BoxShadow(
      color: P24ShadowToken.shadowColorDark,
      blurRadius: P24ShadowToken.blurXl,
      offset: P24ShadowToken.offsetXl,
    ),
  ];
  static const List<BoxShadow> xl2Dark = [
    BoxShadow(
      color: P24ShadowToken.shadowColorDark,
      blurRadius: P24ShadowToken.blur2xl,
      offset: P24ShadowToken.offset2xl,
    ),
  ];
}
