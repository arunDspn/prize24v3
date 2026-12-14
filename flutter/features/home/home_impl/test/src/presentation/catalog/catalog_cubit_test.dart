import 'dart:async';

import 'package:auth_api/auth_api.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:home_impl/src/domain/catalog_service.dart';
import 'package:home_impl/src/presentation/catalog/bloc/catalog_cubit.dart';

import '../../../support/catalog_fake.dart';
import '../../../support/identity_fake.dart';

Future<void> flush() => Future<void>.delayed(Duration.zero);

void main() {
  late IdentityFake identity;
  late CatalogFake catalog;
  late CatalogCubit cubit;

  setUp(() async {
    identity = IdentityFake(ownerSession);
    catalog = CatalogFake();
    cubit = CatalogCubit(catalog, identity, {'section': 'shops'});
    await flush();
  });
  tearDown(() async {
    await cubit.close();
    await identity.dispose();
  });

  test(
    'pagination preserves query context and sends the backend cursor',
    () async {
      catalog
        ..items = [
          {'id': 'a', 'name': 'Shop A'},
        ]
        ..cursor = 'a';
      await cubit.load();
      catalog
        ..items = [
          {'id': 'b', 'name': 'Shop B'},
        ]
        ..cursor = null;
      await cubit.load(more: true);
      expect(cubit.state.items.map((i) => i['id']), ['a', 'b']);
      expect(catalog.queries.last, {'section': 'shops', 'cursor': 'a'});
    },
  );

  test('uncertain retry keeps request ID and freezes other changes until reconciled', () async {
    catalog.error = Exception('connection lost');
    expect(await cubit.save('createShop', {'name': 'A'}), isFalse);
    expect(cubit.state.uncertain, isTrue);
    final requestId = catalog.calls.single['requestId'];
    expect(await cubit.save('createShop', {'name': 'B'}), isFalse);
    expect(catalog.calls, hasLength(1));
    catalog.error = null;
    await cubit.retry();
    expect(catalog.calls.last['requestId'], requestId);
    expect(cubit.state.uncertain, isFalse);
    expect(await cubit.save('createShop', {'name': 'B'}), isTrue);
    expect(catalog.calls.last['requestId'], isNot(requestId));
  });

  test(
    'definitive rejection permits correction with a new request ID',
    () async {
      catalog.error = const CatalogRejection('invalid-argument');
      await cubit.save('createShop', {'name': ''});
      expect(cubit.state.uncertain, isFalse);
      final old = catalog.calls.single['requestId'];
      catalog.error = null;
      await cubit.save('createShop', {'name': 'Corrected'});
      expect(catalog.calls.last['requestId'], isNot(old));
    },
  );

  test(
    'null authority clears content immediately and ignores a late page',
    () async {
      catalog.pendingPage = Completer();
      final loading = cubit.load();
      identity.change(null);
      expect(cubit.state.items, isEmpty);
      catalog.pendingPage!.complete({
        'items': [
          {'id': 'secret'},
        ],
        'nextCursor': null,
      });
      await loading;
      expect(cubit.state.authorized, isFalse);
      expect(cubit.state.items, isEmpty);
    },
  );

  test(
    'late successful save cannot restore an Owner view after role revocation',
    () async {
      catalog.pendingAction = Completer();
      final saving = cubit.save('createShop', {'name': 'A'});
      identity.change(customerSession);
      catalog.pendingAction!.complete({'id': 'created'});
      expect(await saving, isFalse);
      expect(cubit.state.owner, isFalse);
      expect(cubit.state.items, isEmpty);
      expect(await cubit.save('createShop', {'name': 'B'}), isFalse);
    },
  );

  test('Staff sees operational pages but cannot dispatch writes', () async {
    identity.change(
      const IdentitySession(
        uid: 'staff',
        role: IdentityRole.staff,
        revision: 2,
        shopIds: ['shop-a'],
      ),
    );
    await flush();
    expect(cubit.state.authorized, isTrue);
    expect(await cubit.save('createBucket', {'name': 'Forged'}), isFalse);
    expect(catalog.calls, isEmpty);
  });

  test('repeat submit is suppressed while a save is in flight', () async {
    catalog.pendingAction = Completer();
    final saving = cubit.save('createShop', {'name': 'A'});
    expect(await cubit.save('createShop', {'name': 'A'}), isFalse);
    expect(catalog.calls, hasLength(1));
    catalog.pendingAction!.complete({'id': 'created'});
    expect(await saving, isTrue);
  });

  test(
    'backend authorization rejection clears privileged data and controls',
    () async {
      catalog.items = [
        {'id': 'shop-a', 'name': 'Shop A'},
      ];
      await cubit.load();
      catalog.error = const CatalogRejection('permission-denied');
      await cubit.save('updateShop', {
        'shopId': 'shop-a',
        'revision': 1,
        'name': 'Denied',
      });
      expect(cubit.state.authorized, isFalse);
      expect(cubit.state.items, isEmpty);
      expect(await cubit.save('createShop', {'name': 'Forged'}), isFalse);
    },
  );
}
