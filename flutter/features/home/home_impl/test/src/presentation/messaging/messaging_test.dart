import 'dart:async';

import 'package:auth_api/auth_api.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:home_impl/src/domain/loyalty_service.dart';
import 'package:home_impl/src/presentation/messaging/bloc/audit_cubit.dart';
import 'package:home_impl/src/presentation/messaging/bloc/messaging_action_cubit.dart';

import '../../../support/identity_fake.dart';

class _Service implements LoyaltyService {
  final calls = <Map<String, dynamic>>[];
  final queries = <Map<String, dynamic>>[];
  bool reject = false;
  Completer<Map<String, dynamic>>? response;

  @override
  Future<Map<String, dynamic>> execute(
    String operation,
    Map<String, dynamic> data,
  ) async {
    calls.add({'operation': operation, ...data});
    if (reject) throw Exception('connection lost');
    return {'status': 'accepted_by_fcm'};
  }

  @override
  Future<Map<String, dynamic>> page(Map<String, dynamic> query) async {
    queries.add(query);
    return response == null
        ? {
            'items': [
              {'id': 'event'},
            ],
            'nextCursor': {'timestamp': 5, 'id': 'event'},
          }
        : await response!.future;
  }
}

void main() {
  test('broadcast retry preserves request and content and blocks duplicate submissions', () async {
    final identity = IdentityFake(ownerSession);
    final service = _Service()..reject = true;
    final cubit = MessagingActionCubit(
      service,
      identity,
      'sendBroadcast',
      IdentityRole.owner,
    );
    final data = {'shopId': 'a', 'title': 'Update', 'body': 'Open today'};
    await cubit.submit(data);
    expect(cubit.state.uncertain, isTrue);
    await cubit.submit({...data, 'body': 'Changed'});
    expect(service.calls, hasLength(1));
    service.reject = false;
    await cubit.retry();
    expect(service.calls[1], service.calls[0]);
    expect(cubit.state.result?['status'], 'accepted_by_fcm');
    await cubit.close();
    await identity.dispose();
  });

  test('audit filters and compound cursor stay scoped and role loss clears late results', () async {
    final identity = IdentityFake(ownerSession);
    final service = _Service();
    final cubit = AuditCubit(service, identity);
    await Future<void>.delayed(Duration.zero);
    await cubit.apply({'shopId': 'a', 'event': 'FOLLOW_REMOVED'});
    await cubit.load(more: true);
    expect(service.queries.last, {
      'section': 'audit',
      'shopId': 'a',
      'event': 'FOLLOW_REMOVED',
      'cursor': {'timestamp': 5, 'id': 'event'},
    });
    service.response = Completer();
    final loading = cubit.load();
    identity.change(customerSession);
    service.response!.complete({
      'items': [
        {'id': 'private'},
      ],
    });
    await loading;
    expect(cubit.state.authorized, isFalse);
    expect(cubit.state.items, isEmpty);
    await cubit.close();
    await identity.dispose();
  });

  test(
    'Customer cannot export and Staff cannot unfollow through action controls',
    () async {
      final service = _Service();
      final identity = IdentityFake(customerSession);
      final exporter = MessagingActionCubit(
        service,
        identity,
        'exportAudit',
        IdentityRole.owner,
      );
      await exporter.submit({});
      expect(exporter.state.authorized, isFalse);
      identity.change(
        const IdentitySession(
          uid: 'staff',
          role: IdentityRole.staff,
          shopIds: ['a'],
        ),
      );
      final unfollow = MessagingActionCubit(
        service,
        identity,
        'unfollow',
        IdentityRole.customer,
      );
      await unfollow.submit({'shopId': 'a'});
      expect(service.calls, isEmpty);
      await exporter.close();
      await unfollow.close();
      await identity.dispose();
    },
  );
}
