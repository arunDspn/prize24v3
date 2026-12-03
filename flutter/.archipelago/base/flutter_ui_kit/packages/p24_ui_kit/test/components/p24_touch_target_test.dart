import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:p24_ui_kit/p24_ui_kit.dart';

import '../util/app_component_test_wrapper.dart';

/// Interactive kit controls must reach the 48dp touch floor.
void main() {
  Future<void> pump(WidgetTester tester, Widget child) => tester.pumpWidget(
    MaterialApp(
      theme: P24Theme.light(fontFamily: testFontFamily),
      home: Scaffold(body: Center(child: child)),
    ),
  );

  testWidgets('P24Checkbox meets androidTapTargetGuideline', (tester) async {
    final handle = tester.ensureSemantics();
    await pump(tester, P24Checkbox(value: false, onChanged: (_) {}));
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    handle.dispose();
  });

  testWidgets('P24Button md and lg are at least 48dp tall', (tester) async {
    for (final size in [P24ButtonSize.md, P24ButtonSize.lg]) {
      await pump(tester, P24Button(label: 'Ok', onPressed: () {}, size: size));
      expect(
        tester.getSize(find.byType(P24Button)).height,
        greaterThanOrEqualTo(48),
        reason: size.name,
      );
    }
  });

  testWidgets('P24AppBar back button is at least 48x48 with a tooltip', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: P24Theme.light(fontFamily: testFontFamily),
        home: const Scaffold(
          appBar: P24AppBar(title: 'A', showBackButton: true),
        ),
      ),
    );
    final size = tester.getSize(find.byType(IconButton));
    expect(size.width, greaterThanOrEqualTo(48));
    expect(size.height, greaterThanOrEqualTo(48));
    expect(find.byTooltip('Back'), findsOneWidget);
  });

  group('P24Sheet', () {
    Future<void> open(
      WidgetTester tester, {
      ValueChanged<BuildContext>? onClose,
    }) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: P24Theme.light(fontFamily: testFontFamily),
          home: Builder(
            builder: (context) => TextButton(
              onPressed: () => P24Sheet.show<void>(
                context: context,
                title: 'Pilih opsi',
                onClose: onClose,
                child: const Text('isi'),
              ),
              child: const Text('open'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
    }

    testWidgets('renders its title and a 48dp close button', (tester) async {
      await open(tester);
      expect(find.text('Pilih opsi'), findsOneWidget);
      final size = tester.getSize(find.byType(IconButton));
      expect(size.width, greaterThanOrEqualTo(48));
      expect(size.height, greaterThanOrEqualTo(48));
    });

    testWidgets('close falls back to dismissing the sheet', (tester) async {
      await open(tester);
      await tester.tap(find.byType(IconButton));
      await tester.pumpAndSettle();
      expect(find.text('Pilih opsi'), findsNothing);
    });

    testWidgets('close calls onClose when given', (tester) async {
      var called = false;
      await open(tester, onClose: (_) => called = true);
      await tester.tap(find.byType(IconButton));
      await tester.pump();
      expect(called, isTrue);
    });
  });

  testWidgets('P24ErrorPageTemplate defaults the retry label to Bahasa', (
    tester,
  ) async {
    await pump(tester, P24ErrorPageTemplate(onRetry: () {}));
    expect(find.text('Coba Lagi'), findsOneWidget);
  });
}
