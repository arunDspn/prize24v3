import 'dart:async';

import 'package:auth_api/auth_api.dart';
import 'package:dependencies/state.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:home_impl/src/domain/loyalty_service.dart';
import 'package:home_impl/src/l10n/home_translations.g.dart';
import 'package:home_impl/src/presentation/home_shell_page.dart';
import 'package:home_impl/src/presentation/identity/bloc/identity_cubit.dart';
import 'package:home_impl/src/presentation/loyalty/bloc/check_in_cubit.dart';
import 'package:home_impl/src/presentation/loyalty/bloc/loyalty_page_cubit.dart';
import 'package:home_impl/src/presentation/loyalty/check_in_page.dart';
import 'package:home_impl/src/presentation/loyalty/progress_page.dart';
import 'package:home_impl/src/presentation/rewards/bloc/gift_action_cubit.dart';
import 'package:home_impl/src/presentation/rewards/reward_lists.dart';
import 'package:material_ui/material_ui.dart';
import 'package:p24_ui_kit/p24_ui_kit.dart';

import '../../../support/catalog_fake.dart';
import '../../../support/identity_fake.dart';

class _Auth implements AuthSDK {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Loyalty implements LoyaltyService {
  final calls = <Map<String, dynamic>>[];
  final queries = <Map<String, dynamic>>[];
  Map<String, dynamic> creditResult = {
    'eligibleVisitCount': 1,
    'earned': <Map<String, dynamic>>[],
  };
  Map<String, dynamic> pageResult = {
    'items': <Map<String, dynamic>>[],
    'nextCursor': null,
  };
  Completer<Map<String, dynamic>>? pending;
  Completer<Map<String, dynamic>>? pendingPage;
  Exception? rejection;

  @override
  Future<Map<String, dynamic>> execute(
    String operation,
    Map<String, dynamic> data,
  ) async {
    calls.add({'operation': operation, ...data});
    if (pending != null) return await pending!.future;
    if (operation == 'lookup') {
      return {'displayName': 'Customer', 'shopName': 'Shop A'};
    }
    if (rejection != null) throw rejection!;
    return creditResult;
  }

  @override
  Future<Map<String, dynamic>> page(Map<String, dynamic> query) async {
    queries.add(query);
    return pendingPage == null ? pageResult : await pendingPage!.future;
  }
}

const _staff = IdentitySession(
  uid: 'staff',
  role: IdentityRole.staff,
  shopIds: ['a'],
);

void main() {
  test(
    'gift confirmation suppresses repeats and reconciles the original request',
    () async {
      final identity = IdentityFake(_staff);
      final loyalty = _Loyalty()..pending = Completer();
      final cubit = GiftActionCubit(
        loyalty,
        identity,
        'a',
        'allocateIndependent',
      );
      final data = {
        'bucketId': 'bucket',
        'itemId': 'item',
        'customerUid': 'customer',
      };
      final first = cubit.submit(data);
      await cubit.submit(data);
      expect(loyalty.calls, hasLength(1));
      loyalty.pending!.completeError(Exception('network'));
      await first;
      expect(cubit.state.uncertain, isTrue);
      await cubit.submit({...data, 'itemId': 'different'});
      expect(loyalty.calls, hasLength(1));
      loyalty.pending = null;
      loyalty.creditResult = {'status': 'ALLOCATED'};
      await cubit.retry();
      expect(loyalty.calls[0], loyalty.calls[1]);
      expect(cubit.state.result!['status'], 'ALLOCATED');
      await cubit.close();
      await identity.dispose();
    },
  );

  test('gift confirmations enforce Owner authority and suppress revoked late results', () async {
    final identity = IdentityFake(_staff);
    final loyalty = _Loyalty()..pending = Completer();
    final denied = GiftActionCubit(loyalty, identity, 'a', 'redeemGift');
    expect(denied.state.authorized, isFalse);
    await denied.submit({'allocationId': 'gift'});
    expect(loyalty.calls, isEmpty);
    await denied.close();
    final cubit = GiftActionCubit(
      loyalty,
      identity,
      'a',
      'allocateIndependent',
    );
    final pending = cubit.submit({
      'bucketId': 'bucket',
      'itemId': 'item',
      'customerUid': 'customer',
    });
    identity.change(
      const IdentitySession(
        uid: 'staff',
        role: IdentityRole.staff,
        shopIds: ['b'],
      ),
    );
    loyalty.pending!.complete({'status': 'ALLOCATED'});
    await pending;
    expect(cubit.state.authorized, isFalse);
    expect(cubit.state.result, isNull);
    await cubit.close();
    await identity.dispose();
  });

  test(
    'gift history is hidden on role change and Staff cannot load Owner queues',
    () async {
      final identity = IdentityFake(customerSession);
      final loyalty = _Loyalty()..pendingPage = Completer();
      final history = LoyaltyPageCubit(loyalty, identity, {
        'section': 'myRedeemedGifts',
      });
      identity.change(_staff);
      loyalty.pendingPage!.complete({
        'items': [
          {'id': 'private-gift'},
        ],
        'nextCursor': null,
      });
      await Future<void>.delayed(Duration.zero);
      expect(history.state.authorized, isFalse);
      expect(history.state.items, isEmpty);
      final queue = LoyaltyPageCubit(loyalty, identity, {
        'section': 'giftHandovers',
        'shopId': 'a',
      });
      expect(queue.state.authorized, isFalse);
      expect(loyalty.queries, hasLength(1));
      await history.close();
      await queue.close();
      await identity.dispose();
    },
  );

  testWidgets(
    'Customer gift tabs display the pending, allocated and redeemed states',
    (tester) async {
      LocaleSettings.setLocaleSync(HomeLocale.en);
      final identity = IdentityFake(customerSession);
      final loyalty = _Loyalty()
        ..pageResult = {
          'items': [
            {
              'id': 'earned',
              'status': 'PENDING_OWNER_ALLOCATION',
              'origin': 'milestone',
              'shopName': 'Shop A',
              'visits': 1,
              'achievedAt': 1766304000000,
            },
          ],
          'nextCursor': null,
        };
      final identityCubit = IdentityCubit(identity);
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
            child: HomeScope(
              authSDK: _Auth(),
              catalog: CatalogFake(),
              loyalty: loyalty,
              child: BlocProvider.value(
                value: identityCubit,
                child: const RewardsPage(),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('My gifts'), findsOneWidget);
      expect(find.text('Earned reward target: 1 visits'), findsOneWidget);
      expect(find.text('Milestone reward'), findsOneWidget);
      expect(find.text('Confirm handover'), findsNothing);
      loyalty.pageResult = {
        'items': [
          {
            'id': 'gift',
            'status': 'ALLOCATED',
            'origin': 'independent_bucket_scan',
            'shopName': 'Shop A',
            'itemSnapshot': {'name': 'Coffee gift'},
            'allocatedAt': 1766304000000,
          },
        ],
        'nextCursor': null,
      };
      await tester.tap(find.widgetWithText(Tab, 'Allocated'));
      await tester.pumpAndSettle();
      expect(find.text('Coffee gift'), findsOneWidget);
      expect(find.text('Independent gift'), findsOneWidget);
      expect(find.text('Confirm handover'), findsNothing);
      loyalty.pageResult = {
        'items': [
          {
            'id': 'gift',
            'status': 'REDEEMED',
            'origin': 'independent_bucket_scan',
            'shopName': 'Shop A',
            'itemSnapshot': {'name': 'Coffee gift'},
            'redeemedAt': 1766304000000,
          },
        ],
        'nextCursor': null,
      };
      await tester.tap(find.widgetWithText(Tab, 'Redeemed'));
      await tester.pumpAndSettle();
      expect(find.text('Coffee gift'), findsOneWidget);
      expect(find.text('Confirm handover'), findsNothing);
      await tester.pumpWidget(const SizedBox());
      unawaited(identityCubit.close());
      unawaited(identity.dispose());
      await tester.pump();
    },
  );

  test('INR parser preserves paise and rejects invalid values', () {
    expect(billAmountMinor(' 12.30 '), 1230);
    expect(billAmountMinor('0.01'), 1);
    expect(billAmountMinor('10'), 1000);
    expect(billAmountMinor('1.2'), 120);
    for (final invalid in [
      '',
      '0',
      '-1',
      '1.001',
      '1e2',
      'NaN',
      '999999999999999999999999',
    ]) {
      expect(billAmountMinor(invalid), isNull);
    }
  });

  test('scanner and confirm suppress repeats, uncertain request is reconciled exactly', () async {
    final identity = IdentityFake(_staff);
    final loyalty = _Loyalty()..pending = Completer();
    final cubit = CheckInCubit(loyalty, identity, 'a');
    final scan = cubit.scan('recipient');
    await cubit.scan('recipient');
    loyalty.pending!.complete({
      'displayName': 'Customer',
      'shopName': 'Shop A',
    });
    await scan;
    loyalty.pending = null;
    loyalty.rejection = Exception('network');
    await cubit.confirm(' 001 ', '0.01');
    expect(cubit.state.uncertain, isTrue);
    await cubit.confirm('different', '99');
    expect(loyalty.calls, hasLength(2));
    loyalty.rejection = null;
    await cubit.retry();
    expect(loyalty.calls[1], loyalty.calls[2]);
    expect(loyalty.calls[1]['billNumber'], '001');
    expect(loyalty.calls[1]['billAmountMinor'], 1);
    expect(cubit.state.result, isNotNull);
    await cubit.close();
    await identity.dispose();
  });

  test(
    'definitive duplicate permits a corrected bill with a fresh request',
    () async {
      final identity = IdentityFake(_staff);
      final loyalty = _Loyalty()
        ..rejection = const LoyaltyRejection(
          'already-exists',
          'duplicate_bill',
        );
      final cubit = CheckInCubit(loyalty, identity, 'a');
      await cubit.scan('recipient');
      await cubit.confirm('001', '100');
      expect(cubit.state.error, 'duplicate_bill');
      expect(cubit.state.uncertain, isFalse);
      loyalty.rejection = null;
      await cubit.confirm('002', '100');
      expect(
        loyalty.calls[1]['requestId'],
        isNot(loyalty.calls[2]['requestId']),
      );
      await cubit.close();
      await identity.dispose();
    },
  );

  test('revoked assignment hides recipient and late result; wrong role never scans', () async {
    final identity = IdentityFake(_staff);
    final loyalty = _Loyalty()..pending = Completer();
    final cubit = CheckInCubit(loyalty, identity, 'a');
    final scan = cubit.scan('recipient');
    identity.change(
      const IdentitySession(
        uid: 'staff',
        role: IdentityRole.staff,
        shopIds: ['b'],
      ),
    );
    loyalty.pending!.complete({'displayName': 'Private', 'shopName': 'Shop A'});
    await scan;
    expect(cubit.state.authorized, isFalse);
    expect(cubit.state.customerName, isNull);
    await cubit.scan('recipient');
    expect(loyalty.calls, hasLength(1));
    await cubit.close();
    await identity.dispose();
  });

  test('temporary authority loss retains an unresolved request and rejects the late result', () async {
    final identity = IdentityFake(_staff);
    final loyalty = _Loyalty();
    final cubit = CheckInCubit(loyalty, identity, 'a');
    await cubit.scan('recipient');
    loyalty.pending = Completer();
    final confirm = cubit.confirm('001', '100');
    identity.change(null);
    identity.change(_staff);
    loyalty.pending!.complete(loyalty.creditResult);
    await confirm;
    expect(cubit.state.result, isNull);
    expect(cubit.state.uncertain, isTrue);
    loyalty.pending = null;
    await cubit.retry();
    expect(loyalty.calls[1], loyalty.calls[2]);
    expect(cubit.state.result, isNotNull);
    await cubit.close();
    await identity.dispose();
  });

  test(
    'Customer progress clears on promotion and discards late response',
    () async {
      final identity = IdentityFake(customerSession);
      final loyalty = _Loyalty()..pendingPage = Completer();
      final cubit = LoyaltyPageCubit(loyalty, identity, {
        'section': 'progress',
      });
      identity.change(_staff);
      loyalty.pendingPage!.complete({
        'items': [
          {'shopName': 'Private shop'},
        ],
        'nextCursor': null,
      });
      await Future<void>.delayed(Duration.zero);
      expect(cubit.state.authorized, isFalse);
      expect(cubit.state.items, isEmpty);
      await cubit.close();
      await identity.dispose();
    },
  );

  for (final earned in [false, true]) {
    testWidgets(
      'success shows gift buckets only when milestone earned: $earned',
      (tester) async {
        LocaleSettings.setLocaleSync(HomeLocale.en);
        final identity = IdentityFake(_staff);
        final loyalty = _Loyalty()
          ..creditResult = {
            'eligibleVisitCount': 1,
            'earned': [
              if (earned) {'id': 'earned-id', 'visits': 1},
            ],
          }
          ..pageResult = {
            'items': [
              {'id': 'bucket', 'name': 'Coffee gifts'},
            ],
            'nextCursor': null,
          };
        final identityCubit = IdentityCubit(identity);
        final cubit = CheckInCubit(loyalty, identity, 'a');
        await cubit.scan('recipient');
        await cubit.confirm('001', '100');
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
              child: HomeScope(
                authSDK: _Auth(),
                catalog: CatalogFake(),
                loyalty: loyalty,
                child: MultiBlocProvider(
                  providers: [
                    BlocProvider.value(value: identityCubit),
                    BlocProvider.value(value: cubit),
                  ],
                  child: const CheckInView(),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Visit recorded'), findsOneWidget);
        expect(
          find.text('Available gift buckets'),
          earned ? findsOneWidget : findsNothing,
        );
        expect(
          find.text('Coffee gifts'),
          earned ? findsOneWidget : findsNothing,
        );
        expect(loyalty.queries, hasLength(earned ? 1 : 0));
        await tester.pumpWidget(const SizedBox());
        unawaited(cubit.close());
        unawaited(identityCubit.close());
        unawaited(identity.dispose());
        await tester.pump();
      },
    );
  }

  testWidgets(
    'Customer sees shop-specific visits, earned target and pending Owner allocation',
    (tester) async {
      final identity = IdentityFake(customerSession);
      final loyalty = _Loyalty()
        ..pageResult = {
          'items': [
            {
              'shopName': 'Shop A',
              'eligibleVisitCount': 5,
              'nextMilestoneVisit': 6,
              'earned': [
                {'visits': 3, 'status': 'PENDING_OWNER_ALLOCATION'},
              ],
            },
          ],
          'nextCursor': null,
        };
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
            child: HomeScope(
              authSDK: _Auth(),
              catalog: CatalogFake(),
              loyalty: loyalty,
              child: BlocProvider.value(
                value: cubit,
                child: const ProgressPage(),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Shop A'), findsOneWidget);
      expect(find.text('5 eligible visits'), findsOneWidget);
      expect(find.text('Next reward at 6 visits'), findsOneWidget);
      expect(find.text('Reward pending Owner allocation.'), findsOneWidget);
      identity.change(_staff);
      await tester.pumpAndSettle();
      expect(find.text('Shop A'), findsNothing);
      await tester.pumpWidget(const SizedBox());
      unawaited(cubit.close());
      unawaited(identity.dispose());
      await tester.pump();
    },
  );
}
