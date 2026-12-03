import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:p24_ui_kit/p24_ui_kit.dart';

void main() {
  Widget wrap(Widget child) => MaterialApp(
    theme: P24Theme.light(),
    home: Scaffold(body: Center(child: child)),
  );

  testWidgets('the bare switch reports the new value', (tester) async {
    bool? changed;
    await tester.pumpWidget(
      wrap(P24Switch(value: false, onChanged: (v) => changed = v)),
    );

    await tester.tap(find.byType(Switch));

    expect(changed, isTrue);
  });

  testWidgets('the whole labelled row toggles, with its description', (
    tester,
  ) async {
    bool? changed;
    await tester.pumpWidget(
      wrap(
        P24Switch(
          value: true,
          onChanged: (v) => changed = v,
          label: 'Quiet hours',
          description: 'Mute overnight',
        ),
      ),
    );
    expect(find.text('Mute overnight'), findsOneWidget);

    await tester.tap(find.text('Quiet hours'));

    expect(changed, isFalse);
  });

  testWidgets('a null onChanged disables the row', (tester) async {
    await tester.pumpWidget(
      wrap(const P24Switch(value: false, onChanged: null, label: 'Locked')),
    );

    await tester.tap(find.text('Locked'));

    expect(tester.widget<Switch>(find.byType(Switch)).onChanged, isNull);
  });

  testWidgets('meets androidTapTargetGuideline', (tester) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(
      wrap(P24Switch(value: false, onChanged: (_) {}, label: 'Label')),
    );

    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    handle.dispose();
  });
}
