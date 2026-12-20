import 'package:auth_api/auth_api.dart';
import 'package:dependencies/auto_route.dart';
import 'package:dependencies/state.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:home_impl/src/data/firebase_loyalty_service.dart';
import 'package:home_impl/src/l10n/home_translations.g.dart';
import 'package:home_impl/src/presentation/catalog/catalog_page.dart';
import 'package:home_impl/src/presentation/home/home_page.dart';
import 'package:home_impl/src/presentation/home_shell_page.dart';
import 'package:home_impl/src/presentation/identity/bloc/identity_cubit.dart';
import 'package:material_ui/material_ui.dart';
import 'package:p24_ui_kit/p24_ui_kit.dart';

import '../../../support/catalog_fake.dart';
import '../../../support/identity_fake.dart';

class _Auth implements AuthSDK {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _TestRouter extends RootStackRouter {
  new(this.content);
  final Widget content;
  @override
  List<AutoRoute> get routes => [
    AutoRoute(
      path: '/',
      page: PageInfo('CatalogTest', builder: (_) => content),
    ),
  ];
}

void main() {
  late IdentityFake identity;
  late CatalogFake catalog;
  late IdentityCubit identityCubit;
  _TestRouter? router;

  setUp(() {
    LocaleSettings.setLocaleSync(HomeLocale.en);
    identity = IdentityFake(ownerSession);
    catalog = CatalogFake();
    identityCubit = IdentityCubit(identity);
  });
  tearDown(() async {
    router?.dispose();
    await identityCubit.close();
    await identity.dispose();
  });

  Future<void> mount(
    WidgetTester tester,
    String section, {
    String? shopId,
    String? libraryId,
    String? bucketId,
  }) async {
    router = _TestRouter(
      TranslationProvider(
        child: HomeScope(
          authSDK: _Auth(),
          catalog: catalog,
          loyalty: const FirebaseLoyaltyService(),
          child: BlocProvider.value(
            value: identityCubit,
            child: CatalogPage(
              section: section,
              shopId: shopId,
              libraryId: libraryId,
              bucketId: bucketId,
            ),
          ),
        ),
      ),
    );
    await tester.pumpWidget(
      MaterialApp.router(
        theme: P24Theme.light(
          fontFamily: const P24FontFamily(
            bodyFontFamily: 'Test',
            headingFontFamily: 'Test',
            monoFontFamily: 'Test',
          ),
        ),
        routerConfig: router!.config(),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets(
    'Owner creates a bucket with explicit independent allocation opt-in',
    (tester) async {
      await mount(tester, 'buckets', libraryId: 'library-a');
      await tester.tap(find.text('Add'));
      await tester.pumpAndSettle();
      final permission = find.byKey(
        const ValueKey('independent-allocation-switch'),
      );
      expect(tester.widget<SwitchListTile>(permission).value, isFalse);
      await tester.enterText(
        find.byKey(const ValueKey('catalog-name')),
        'Coffee rewards',
      );
      await tester.tap(permission);
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(catalog.calls.single, containsPair('operation', 'createBucket'));
      expect(catalog.calls.single, containsPair('libraryId', 'library-a'));
      expect(
        catalog.calls.single,
        containsPair('independentAllocationEnabled', true),
      );
      expect(find.byType(AlertDialog), findsNothing);
      await tester.pumpWidget(const SizedBox());
    },
  );

  testWidgets('Owner edits bucket permission with current revision', (
    tester,
  ) async {
    catalog.items = [
      {
        'id': 'bucket-a',
        'name': 'Coffee',
        'active': true,
        'independentAllocationEnabled': true,
        'revision': 3,
      },
    ];
    await mount(tester, 'buckets', libraryId: 'library-a');
    await tester.tap(find.text('Edit'));
    await tester.pumpAndSettle();
    await tester.tap(
      find.byKey(const ValueKey('independent-allocation-switch')),
    );
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(catalog.calls.single, containsPair('operation', 'updateBucket'));
    expect(catalog.calls.single, containsPair('revision', 3));
    expect(
      catalog.calls.single,
      containsPair('independentAllocationEnabled', false),
    );
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets(
    'Staff deep link has operational data and no management controls',
    (tester) async {
      identity.change(
        const IdentitySession(
          uid: 'staff',
          role: IdentityRole.staff,
          shopIds: ['shop-a'],
        ),
      );
      catalog.items = [
        {
          'id': 'bucket-a',
          'name': 'Coffee',
          'active': true,
          'independentAllocationEnabled': false,
        },
      ];
      await mount(tester, 'buckets', shopId: 'shop-a', libraryId: 'library-a');
      expect(find.text('Coffee'), findsOneWidget);
      expect(find.text('Independent allocation disabled'), findsOneWidget);
      expect(find.text('Add'), findsNothing);
      expect(find.text('Edit'), findsNothing);
      expect(catalog.queries.single, {
        'section': 'buckets',
        'shopId': 'shop-a',
        'libraryId': 'library-a',
      });
      identity.change(null);
      await tester.pumpAndSettle();
      expect(find.text('Coffee'), findsNothing);
      expect(find.byType(IdentityUnavailable), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    },
  );

  testWidgets(
    'milestone input rejects zero and sends the shop-specific threshold',
    (tester) async {
      await mount(tester, 'milestones', shopId: 'shop-a');
      await tester.tap(find.text('Add'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), '0');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(catalog.calls, isEmpty);
      await tester.enterText(find.byType(TextField), '7');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(
        catalog.calls.single,
        containsPair('operation', 'createMilestone'),
      );
      expect(catalog.calls.single, containsPair('shopId', 'shop-a'));
      expect(catalog.calls.single, containsPair('visits', 7));
      expect(catalog.calls.single.containsKey('bucketIds'), isFalse);
      await tester.pumpWidget(const SizedBox());
    },
  );

  testWidgets('Customer deep link never fetches catalog or exposes forms', (
    tester,
  ) async {
    identity.change(customerSession);
    await mount(tester, 'libraries');
    expect(catalog.queries, isEmpty);
    expect(find.text('Add'), findsNothing);
    expect(find.byType(IdentityUnavailable), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets(
    'Owner can edit an existing milestone without changing its stable identity',
    (tester) async {
      catalog.items = [
        {'id': 'milestone-a', 'visits': 7, 'revision': 1},
      ];
      await mount(tester, 'milestones', shopId: 'shop-a');
      expect(find.text('Add'), findsNothing);
      await tester.tap(find.text('Edit'));
      await tester.pumpAndSettle();
      expect(
        tester.widget<TextField>(find.byType(TextField)).controller!.text,
        '7',
      );
      await tester.enterText(find.byType(TextField), '2');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(
        catalog.calls.single,
        containsPair('operation', 'updateMilestone'),
      );
      expect(catalog.calls.single, containsPair('id', 'milestone-a'));
      expect(catalog.calls.single, containsPair('shopId', 'shop-a'));
      expect(catalog.calls.single, containsPair('revision', 1));
      expect(catalog.calls.single, containsPair('visits', 2));
      await tester.pumpWidget(const SizedBox());
    },
  );
}
