import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:p24_ui_kit/src/foundations/colors/color_contrast.dart';
import 'package:p24_ui_kit/src/foundations/themes/extensions/p24_color_extension.dart';

void main() {
  final colors = P24ColorExtension.light();
  const black = Color(0xFF000000);
  const white = Color(0xFFFFFFFF);

  test('keeps the main foreground when it reaches 4.5:1', () {
    expect(colors.onColor(white), colors.foreground.main);
  });

  test('keeps a passing preferred colour', () {
    const preferred = Color(0xFF1E3A8A);
    expect(colors.onColor(white, preferred: preferred), preferred);
  });

  test('falls back to white on a dark background', () {
    expect(colors.onColor(const Color(0xFF0B1220)), white);
  });

  test('falls back to black when the preferred fails on a light one', () {
    expect(colors.onColor(const Color(0xFFFFEB3B), preferred: white), black);
  });

  test('picks the stronger of black and white on mid-tones', () {
    for (final c in const [
      Color(0xFF777777),
      Color(0xFF6366F1),
      Color(0xFF22C55E),
      Color(0xFFEF4444),
    ]) {
      final got = colors.onColor(c, preferred: const Color(0xFF808080));
      final other = got == black ? white : black;
      expect(
        contrastRatio(got, c),
        greaterThanOrEqualTo(contrastRatio(other, c)),
      );
    }
  });
}
