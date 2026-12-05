import 'dart:async';

import 'package:auth_api/auth_api.dart';
import 'package:dependencies/auto_route.dart';
import 'package:dependencies/di.dart' show GetIt;
import 'package:flutter_test/flutter_test.dart';
import 'package:home_impl/src/router/home_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:p24_ui_kit/p24_ui_kit.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../../support/identity_fake.dart';

class _Auth implements AuthSDK {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Future<void> _frames(WidgetTester tester) async {
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  testWidgets(
    'promotion from open Customer QR navigates to Staff home; final removal restores Customer home',
    (tester) async {
      final identity = IdentityFake(customerSession);
      GetIt.I
        ..registerSingleton<AuthSDK>(_Auth())
        ..registerSingleton<IdentityService>(identity);
      final router = HomeRouter();
      await tester.pumpWidget(
        MaterialApp.router(
          theme: P24Theme.light(
            fontFamily: const P24FontFamily(
              bodyFontFamily: 'Test',
              headingFontFamily: 'Test',
              monoFontFamily: 'Test',
            ),
          ),
          routerConfig: router.config(
            deepLinkBuilder: (_) => DeepLink.path('/home/profile'),
          ),
        ),
      );
      await _frames(tester);
      expect(find.byType(QrImageView), findsOneWidget);
      identity.change(
        IdentitySession(
          uid: customerSession.uid,
          role: IdentityRole.staff,
          revision: 2,
          shopIds: const ['shop-a'],
        ),
      );
      await _frames(tester);
      expect(router.currentPath, '/home');
      expect(find.byType(QrImageView), findsNothing);
      expect(find.text('Staff'), findsOneWidget);
      identity.change(customerSession);
      await _frames(tester);
      expect(router.currentPath, '/home');
      expect(find.text('Customer'), findsWidgets);
      expect(find.text('My Profile & QR'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
      await _frames(tester);
      router.dispose();
      unawaited(GetIt.I.reset());
      unawaited(identity.dispose());
      await tester.pump();
    },
    timeout: const Timeout(Duration(seconds: 30)),
  );
}
