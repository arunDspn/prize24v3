import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:p24/deployment/deployment_firebase.dart';

void main() {
  tearDown(() => debugDefaultTargetPlatformOverride = null);

  for (final platform in [TargetPlatform.android, TargetPlatform.iOS]) {
    test('development selects p24-v3 on $platform', () {
      debugDefaultTargetPlatformOverride = platform;
      expect(firebaseOptionsForFlavor('development').projectId, 'p24-v3');
    });
  }

  test('unconfigured environments cannot use development Firebase', () {
    for (final flavor in ['production', 'staging', 'unknown']) {
      expect(() => firebaseOptionsForFlavor(flavor), throwsStateError);
    }
  });
}
