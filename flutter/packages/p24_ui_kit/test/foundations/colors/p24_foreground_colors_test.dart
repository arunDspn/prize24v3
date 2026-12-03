import 'package:flutter_test/flutter_test.dart';
import 'package:p24_ui_kit/src/foundations/colors/nested/p24_foreground_colors.dart';
import 'package:p24_ui_kit/src/foundations/colors/p24_color_foundation.dart';

import '../../util/contrast_checker.dart';

void main() {
  group('P24ForegroundColors semantic contrast', () {
    late P24ForegroundColors light;
    late P24ForegroundColors dark;

    setUp(() {
      light = P24ForegroundColors.light();
      dark = P24ForegroundColors.dark();
    });

    test('light semantic foregrounds clear WCAG AA (>=4.5:1) on bgMain, '
        'bgCard, and their own status tint', () {
      for (final (name, fg, tint) in [
        ('success', light.success, P24ColorFoundation.successBg),
        ('warning', light.warning, P24ColorFoundation.warningBg),
        ('error', light.error, P24ColorFoundation.errorBg),
        ('info', light.info, P24ColorFoundation.infoBg),
      ]) {
        for (final (bgName, bg) in [
          ('bgMain', P24ColorFoundation.bgMain),
          ('bgCard', P24ColorFoundation.bgCard),
          ('own tint', tint),
        ]) {
          final ratio = contrastRatio(fg, bg);
          expect(
            ratio,
            greaterThanOrEqualTo(4.5),
            reason:
                '$name foreground on $bgName is $ratio:1, below AA. '
                'A *600 shade reads fine to the eye but fails WCAG as '
                'text — use a darker shade (see foregroundSuccess doc '
                'comment).',
          );
        }
      }
    });

    test('dark semantic foregrounds clear WCAG AA (>=4.5:1) on bgMainDark, '
        'bgCardDark, and their own dark status tint', () {
      for (final (name, fg, tint) in [
        ('success', dark.success, P24ColorFoundation.successBgDark),
        ('warning', dark.warning, P24ColorFoundation.warningBgDark),
        ('error', dark.error, P24ColorFoundation.errorBgDark),
        ('info', dark.info, P24ColorFoundation.infoBgDark),
      ]) {
        for (final (bgName, bg) in [
          ('bgMainDark', P24ColorFoundation.bgMainDark),
          ('bgCardDark', P24ColorFoundation.bgCardDark),
          ('own dark tint', tint),
        ]) {
          final ratio = contrastRatio(fg, bg);
          expect(
            ratio,
            greaterThanOrEqualTo(4.5),
            reason:
                'dark $name foreground on $bgName is $ratio:1, '
                'below AA.',
          );
        }
      }
    });

    test('dark semantic foregrounds are not byte-identical to light '
        '(regression guard — the light shade fails against dark '
        'backgrounds)', () {
      expect(dark.success, isNot(equals(light.success)));
      expect(dark.warning, isNot(equals(light.warning)));
      expect(dark.error, isNot(equals(light.error)));
      expect(dark.info, isNot(equals(light.info)));
    });
  });
}
