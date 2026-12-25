import 'package:cloud_functions/cloud_functions.dart';
import 'package:home_impl/src/domain/loyalty_service.dart';

class const FirebaseLoyaltyService() implements LoyaltyService {
  Future<Map<String, dynamic>> _call(
    String endpoint,
    Map<String, dynamic> data,
  ) async {
    try {
      final result = await FirebaseFunctions.instanceFor(region: 'asia-south1')
          .httpsCallable(endpoint)
          .call<Object?>(data);
      return Map<String, dynamic>.from(result.data! as Map);
    } on FirebaseFunctionsException catch (error) {
      if ([
        'invalid-argument',
        'permission-denied',
        'unauthenticated',
        'not-found',
        'already-exists',
        'failed-precondition',
      ].contains(error.code)) {
        final details = error.details;
        final reason = details is Map ? details['reason'] as String? : null;
        throw LoyaltyRejection(error.code, reason ?? error.code);
      }
      rethrow;
    }
  }

  @override
  Future<Map<String, dynamic>> execute(
    String operation,
    Map<String, dynamic> data,
  ) {
    if (operation == 'exportAudit') return _call('auditExport', data);
    final endpoint = switch (operation) {
      'lookup' || 'credit' => 'checkInAction',
      'unfollow' ||
      'setMarketingPreference' ||
      'sendBroadcast' => 'followerAction',
      _ => 'giftAction',
    };
    return _call(endpoint, {'operation': operation, 'data': data});
  }

  @override
  Future<Map<String, dynamic>> page(Map<String, dynamic> query) {
    if (query['section'] == 'audit') {
      return _call('auditDirectory', {...query}..remove('section'));
    }
    final endpoint = switch (query['section']) {
      'progress' || 'buckets' => 'loyaltyDirectory',
      'following' ||
      'followers' ||
      'broadcasts' ||
      'announcementEligibility' => 'followerDirectory',
      _ => 'giftDirectory',
    };
    return _call(endpoint, query);
  }
}
