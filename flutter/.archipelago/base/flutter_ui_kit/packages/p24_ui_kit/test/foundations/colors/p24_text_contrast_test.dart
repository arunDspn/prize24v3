import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:p24_ui_kit/p24_ui_kit.dart';
import 'package:p24_ui_kit/src/components/atoms/buttons/p24_button_config.dart';

import '../../util/app_component_test_wrapper.dart';
import '../../util/contrast_checker.dart';

/// WCAG 2.1 contrast of the semantic text tokens and of the non-filled
/// button colors, in both themes, against every surface text sits on.
void main() {
  final themes = {
    'light': P24ColorExtension.light(),
    'dark': P24ColorExtension.dark(),
  };

  group('text tokens clear 4.5:1 on every surface', () {
    for (final MapEntry(key: name, value: c) in themes.entries) {
      final surfaces = {
        'main': c.background.main,
        'subtle': c.background.subtle,
        'card': c.background.card,
        'cardSecondary': c.background.cardSecondary,
      };
      final text = {
        'main': c.foreground.main,
        'subtle': c.foreground.subtle,
        'muted': c.foreground.muted,
        'primary': c.foreground.primary,
      };
      for (final MapEntry(key: tName, value: fg) in text.entries) {
        for (final MapEntry(key: sName, value: bg) in surfaces.entries) {
          test('$name foreground.$tName on background.$sName', () {
            final ratio = contrastRatio(fg, bg);
            expect(ratio, greaterThanOrEqualTo(4.5), reason: '$ratio:1');
          });
        }
      }
    }
  });

  group('outlined, text and ghost buttons', () {
    for (final MapEntry(key: name, value: c) in themes.entries) {
      for (final style in [
        P24ButtonStyle.outlined,
        P24ButtonStyle.text,
        P24ButtonStyle.ghost,
      ]) {
        for (final color in P24ButtonColor.values) {
          for (final states in [
            <WidgetState>{},
            <WidgetState>{WidgetState.hovered},
            <WidgetState>{WidgetState.pressed},
          ]) {
            test('$name ${style.name}/${color.name} $states text on page', () {
              final fg = style.resolveForegroundColor(states, c, color);
              expect(
                contrastRatio(fg, c.background.main),
                greaterThanOrEqualTo(4.5),
              );
            });
          }
        }
      }
      for (final color in P24ButtonColor.values) {
        test('$name outlined/${color.name} border is >=3:1 on page', () {
          final border = P24ButtonStyle.outlined.resolveBorderColor(
            {},
            c,
            color,
          )!;
          expect(
            contrastRatio(border, c.background.main),
            greaterThanOrEqualTo(3),
          );
        });
      }
    }
  });

  test('dark action content tones differ from light (not an alias)', () {
    final light = P24ActionColors.light();
    final dark = P24ActionColors.dark();
    for (final (l, d) in [
      (light.primary, dark.primary),
      (light.secondary, dark.secondary),
      (light.destructive, dark.destructive),
      (light.success, dark.success),
    ]) {
      expect(d.content, isNotNull);
      expect(d.content, isNot(equals(l.content ?? l.active)));
    }
  });

  group('ColorScheme.onSurfaceVariant is the kit subtle foreground', () {
    for (final (name, theme, c) in [
      ('light', P24Theme.light(fontFamily: testFontFamily), themes['light']!),
      ('dark', P24Theme.dark(fontFamily: testFontFamily), themes['dark']!),
    ]) {
      test(name, () {
        final scheme = theme.colorScheme;
        expect(scheme.onSurfaceVariant, c.foreground.subtle);
        expect(
          contrastRatio(
            scheme.onSurfaceVariant,
            scheme.surfaceContainerHighest,
          ),
          greaterThanOrEqualTo(4.5),
        );
      });
    }
  });
}
