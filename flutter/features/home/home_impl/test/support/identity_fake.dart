import 'dart:async';

import 'package:auth_api/auth_api.dart';

class IdentityFake implements IdentityService {
  @override
  Stream<ShopAnnouncement> get announcements => const Stream.empty();
  @override
  Future<ShopAnnouncement?> initialAnnouncement() async => null;
  @override
  Future<bool> syncNotifications({bool requestPermission = false}) async =>
      false;

  new(this.current);
  @override
  IdentitySession? current;
  final controller = StreamController<IdentitySession?>.broadcast(sync: true);
  final calls = <Map<String, dynamic>>[];
  Completer<Map<String, dynamic>>? action;
  Completer<Map<String, dynamic>>? page;
  bool reject = false;
  @override
  Stream<IdentitySession?> get changes => controller.stream;
  void change(IdentitySession? session) {
    current = session;
    controller.add(session);
  }

  @override
  Future<Map<String, dynamic>> execute(
    String operation,
    Map<String, dynamic> data,
  ) async {
    calls.add({'operation': operation, ...data});
    if (reject) throw Exception('network unavailable');
    return action == null ? <String, dynamic>{} : await action!.future;
  }

  @override
  Future<Map<String, dynamic>> directory({
    String? cursor,
    bool members = false,
  }) async => page == null
      ? {'items': <Map<String, dynamic>>[], 'nextCursor': null}
      : await page!.future;
  @override
  Future<void> refresh() async => change(current);
  @override
  Future<bool> restore() async => current != null;
  @override
  Future<bool> signIn(IdentityProvider provider) async => current != null;
  @override
  Future<void> signOut() async => change(null);
  @override
  Future<void> dispose() => controller.close();
}

const ownerSession = IdentitySession(uid: 'owner', role: IdentityRole.owner);
const customerSession = IdentitySession(
  uid: 'customer-uid-exact',
  role: IdentityRole.customer,
  displayName: 'Customer',
);
