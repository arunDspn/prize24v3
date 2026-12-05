import 'dart:async';
import 'dart:math';

import 'package:auth_api/auth_api.dart';
import 'package:dependencies/equality.dart';
import 'package:dependencies/state.dart';

String identityRequestId() =>
    '${DateTime.now().microsecondsSinceEpoch}-${Random.secure().nextInt(1 << 32)}';

class IdentityViewState extends Equatable {
  const new({
    this.session,
    this.shops = const [],
    this.members = const [],
    this.loading = false,
    this.failed = false,
    this.shopCursor,
    this.memberCursor,
  });
  final IdentitySession? session;
  final List<Map<String, dynamic>> shops;
  final List<Map<String, dynamic>> members;
  final bool loading;
  final bool failed;
  final String? shopCursor;
  final String? memberCursor;
  @override
  List<Object?> get props => [
    session,
    shops,
    members,
    loading,
    failed,
    shopCursor,
    memberCursor,
  ];
}

/// Clears role-specific state immediately when authority becomes unavailable.
class IdentityCubit extends Cubit<IdentityViewState> {
  new(this.service) : super(IdentityViewState(session: service.current)) {
    _subscription = service.changes.listen(_sessionChanged);
    if (service.current != null) unawaited(load());
  }
  final IdentityService service;
  late final StreamSubscription<IdentitySession?> _subscription;
  final _pending = <String, String>{};
  int _epoch = 0;

  void _sessionChanged(IdentitySession? session) {
    _epoch++;
    _pending.clear();
    emit(IdentityViewState(session: session));
    if (session != null && session.role != IdentityRole.customer) {
      unawaited(load());
    }
  }

  Future<void> retry() async {
    try {
      await service.refresh();
    } on Exception {
      if (!isClosed) emit(const IdentityViewState(failed: true));
    }
  }

  Future<void> load({bool moreShops = false, bool moreMembers = false}) async {
    final session = state.session;
    if (session == null ||
        session.role == IdentityRole.customer ||
        state.loading) {
      return;
    }
    final epoch = _epoch;
    final old = state;
    emit(
      IdentityViewState(
        session: session,
        shops: old.shops,
        members: old.members,
        loading: true,
        shopCursor: old.shopCursor,
        memberCursor: old.memberCursor,
      ),
    );
    try {
      final shopPage = moreMembers
          ? null
          : await service.directory(cursor: moreShops ? old.shopCursor : null);
      final memberPage = session.role != IdentityRole.owner || moreShops
          ? null
          : await service.directory(
              cursor: moreMembers ? old.memberCursor : null,
              members: true,
            );
      if (isClosed || epoch != _epoch) return;
      emit(
        IdentityViewState(
          session: session,
          shops: shopPage == null
              ? old.shops
              : [if (moreShops) ...old.shops, ..._items(shopPage)],
          members: memberPage == null
              ? old.members
              : [if (moreMembers) ...old.members, ..._items(memberPage)],
          shopCursor: shopPage == null
              ? old.shopCursor
              : shopPage['nextCursor'] as String?,
          memberCursor: memberPage == null
              ? old.memberCursor
              : memberPage['nextCursor'] as String?,
        ),
      );
    } on Exception {
      if (!isClosed && epoch == _epoch) {
        emit(
          IdentityViewState(
            session: session,
            failed: true,
            shops: old.shops,
            members: old.members,
            shopCursor: old.shopCursor,
            memberCursor: old.memberCursor,
          ),
        );
      }
    }
  }

  static List<Map<String, dynamic>> _items(Map<String, dynamic> page) =>
      (page['items'] as List)
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();

  Future<bool> updateStaff(String uid, List<String> shopIds) async {
    if (state.session?.role != IdentityRole.owner || state.loading) {
      return false;
    }
    final old = state;
    final epoch = _epoch;
    emit(
      IdentityViewState(
        session: old.session,
        shops: old.shops,
        members: old.members,
        shopCursor: old.shopCursor,
        memberCursor: old.memberCursor,
        loading: true,
      ),
    );
    final key = '$uid:${shopIds.join(',')}';
    final requestId = _pending.putIfAbsent(key, identityRequestId);
    try {
      await service.execute('setStaffShops', {
        'requestId': requestId,
        'uid': uid,
        'shopIds': shopIds,
      });
      _pending.remove(key);
      if (isClosed || epoch != _epoch) return false;
      emit(old);
      await load();
      return true;
    } on Exception {
      if (!isClosed && epoch == _epoch) emit(old);
      return false;
    }
  }

  @override
  Future<void> close() async {
    await _subscription.cancel();
    await super.close();
  }
}
