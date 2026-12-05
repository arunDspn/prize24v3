import 'dart:async';

import 'package:auth_api/auth_api.dart';
import 'package:dependencies/state.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:home_impl/src/l10n/home_translations.g.dart';
import 'package:home_impl/src/presentation/identity/bloc/identity_cubit.dart';
import 'package:home_impl/src/presentation/identity/bloc/staff_scan_cubit.dart';
import 'package:home_impl/src/presentation/profile/profile_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:p24_ui_kit/p24_ui_kit.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../../support/identity_fake.dart';

void main() {
  test('camera submits once while pending and once after success', () async {
    final identity = IdentityFake(ownerSession)..action = Completer();
    final cubit = StaffScanCubit(identity, 'shop-a');
    final pending = cubit.scan(customerSession.uid);
    await cubit.scan(customerSession.uid);
    expect(identity.calls, hasLength(1));
    expect(identity.calls.single['shopId'], 'shop-a');
    expect(identity.calls.single['customerUid'], customerSession.uid);
    identity.action!.complete({});
    await pending;
    await cubit.scan(customerSession.uid);
    expect(identity.calls, hasLength(1));
    expect(cubit.state.succeeded, isTrue);
    await cubit.close();
    await identity.dispose();
  });

  test('uncertain submission retries the same request ID', () async {
    final identity = IdentityFake(ownerSession)..reject = true;
    final cubit = StaffScanCubit(identity, 'shop-b');
    await cubit.scan(customerSession.uid);
    expect(cubit.state.failed, isTrue);
    identity.reject = false;
    await cubit.retry();
    expect(identity.calls[0], identity.calls[1]);
    expect(cubit.state.succeeded, isTrue);
    await cubit.close();
    await identity.dispose();
  });

  test('malformed QR and non-Owner do not send a promotion request', () async {
    final identity = IdentityFake(customerSession);
    final cubit = StaffScanCubit(identity, 'shop-a');
    await cubit.scan('https://example.com/qr');
    expect(identity.calls, isEmpty);
    await cubit.scan(customerSession.uid);
    expect(cubit.state.failed, isTrue);
    expect(identity.calls, isEmpty);
    await cubit.close();
    await identity.dispose();
  });

  test(
    'role invalidation clears privileged directory and discards late response',
    () async {
      final identity = IdentityFake(ownerSession)..page = Completer();
      final cubit = IdentityCubit(identity);
      expect(cubit.state.loading, isTrue);
      identity.change(null);
      expect(cubit.state.session, isNull);
      expect(cubit.state.members, isEmpty);
      identity.page!.complete({
        'items': [
          {'id': 'shop-a'},
        ],
        'nextCursor': null,
      });
      await Future<void>.delayed(Duration.zero);
      expect(cubit.state.session, isNull);
      expect(cubit.state.shops, isEmpty);
      await cubit.close();
      await identity.dispose();
    },
  );

  testWidgets(
    'QR payload is the exact UID; promotion removes Customer QR on an open profile',
    (tester) async {
      final identity = IdentityFake(customerSession);
      final cubit = IdentityCubit(identity);
      await tester.pumpWidget(
        MaterialApp(
          theme: P24Theme.light(
            fontFamily: const P24FontFamily(
              bodyFontFamily: 'Test',
              headingFontFamily: 'Test',
              monoFontFamily: 'Test',
            ),
          ),
          home: TranslationProvider(
            child: BlocProvider.value(value: cubit, child: const ProfilePage()),
          ),
        ),
      );
      expect(find.text(customerSession.uid), findsOneWidget);
      final paint =
          tester
                  .widgetList<CustomPaint>(
                    find.descendant(
                      of: find.byType(QrImageView),
                      matching: find.byType(CustomPaint),
                    ),
                  )
                  .singleWhere((w) => w.painter is QrPainter)
                  .painter!
              as QrPainter;
      await tester.runAsync(() async {
        final actual = await paint.toImageData(220);
        final expected = await QrPainter(
          data: customerSession.uid,
          version: QrVersions.auto,
          gapless: true,
        ).toImageData(220);
        expect(
          actual!.buffer.asUint8List(),
          orderedEquals(expected!.buffer.asUint8List()),
        );
      });
      identity.change(
        IdentitySession(
          uid: customerSession.uid,
          role: IdentityRole.staff,
          revision: 2,
          shopIds: const ['shop-a'],
        ),
      );
      await tester.pump();
      await tester.pump();
      expect(find.byType(QrImageView), findsNothing);
      identity.change(customerSession);
      await tester.pump();
      await tester.pump();
      expect(find.byType(QrImageView), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
      // Broadcast stream cancellation completes on the widget test's fake clock.
      unawaited(cubit.close());
      await tester.pump();
      unawaited(identity.dispose());
      await tester.pump();
    },
    timeout: const Timeout(Duration(seconds: 30)),
  );
}
