import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:p24_ui_kit/p24_ui_kit.dart';

void main() {
  Widget wrap(Widget child) => MaterialApp(
    theme: P24Theme.light(),
    home: Scaffold(body: Center(child: child)),
  );

  testWidgets('onPressed runs at once without a haptic channel mock', (
    tester,
  ) async {
    var pressed = 0;
    await tester.pumpWidget(
      wrap(P24Button(label: 'Go', onPressed: () => pressed++)),
    );

    await tester.tap(find.byType(FilledButton));

    expect(pressed, 1);
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('the label is in the tree once', (tester) async {
    await tester.pumpWidget(wrap(P24Button(label: 'Go', onPressed: () {})));

    expect(find.text('Go'), findsOneWidget);
  });
}
