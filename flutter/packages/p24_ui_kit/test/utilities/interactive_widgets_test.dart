import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:p24_ui_kit/p24_ui_kit.dart';

void main() {
  test('isUiKitInteractive matches kit controls only', () {
    expect(
      isUiKitInteractive(
        P24Button(label: 'Go', onPressed: () {}).createElement(),
      ),
      isTrue,
    );
    expect(isUiKitInteractive(const P24TextField().createElement()), isTrue);
    expect(isUiKitInteractive(const Text('Go').createElement()), isFalse);
  });
}
