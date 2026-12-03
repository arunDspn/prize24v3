import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:p24_ui_kit/p24_ui_kit.dart';

import '../../util/app_component_test_wrapper.dart';

/// Builds the light theme with its radius extension replaced by [radius].
ThemeData _themeWithRadius(P24RadiusExtension radius) {
  final base = P24Theme.light(fontFamily: testFontFamily);
  return base.copyWith(
    extensions: [
      radius,
      ...base.extensions.values.where((e) => e is! P24RadiusExtension),
    ],
  );
}

void main() {
  group('P24RadiusExtension overrides', () {
    final radius =
        P24RadiusExtension.standard().copyWith(md: 20) as P24RadiusExtension;

    test('presets derive from the extension values', () {
      expect(radius.border.md, BorderRadius.circular(20));
      expect(radius.circular.md, const Radius.circular(20));
      expect(radius.border.sm, BorderRadius.circular(P24RadiusToken.sm));
    });

    testWidgets('copyWith(md: 20) changes the P24Card corner radius', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: _themeWithRadius(radius),
          home: const P24Card(child: SizedBox.square(dimension: 40)),
        ),
      );

      final container = tester.widget<Container>(
        find.descendant(
          of: find.byType(P24Card),
          matching: find.byType(Container),
        ),
      );
      final decoration = container.decoration! as BoxDecoration;
      expect(decoration.borderRadius, BorderRadius.circular(20));
    });

    testWidgets('copyWith(md: 20) changes the P24Button corner radius', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: _themeWithRadius(radius),
          home: Scaffold(
            body: P24Button(label: 'Go', onPressed: () {}),
          ),
        ),
      );

      final button = tester.widget<FilledButton>(find.byType(FilledButton));
      final shape = button.style!.shape!.resolve(<WidgetState>{});
      expect(
        (shape! as RoundedRectangleBorder).borderRadius,
        BorderRadius.circular(20),
      );
    });
  });

  group('P24TypographyExtension.standard(sizes:)', () {
    test('applies the size scale and keeps token sizes for missing keys', () {
      final typography = P24TypographyExtension.standard(
        fontFamily: testFontFamily,
        sizes: const {'h1': 40, 'body': 15},
      );

      expect(typography.heading.h1.fontSize, 40);
      expect(typography.body.regular.fontSize, 15);
      expect(typography.body.medium.fontSize, 15);
      expect(typography.button.large.fontSize, 15);
      expect(typography.heading.h2.fontSize, P24TypographyToken.sizeH2);
    });
  });
}
