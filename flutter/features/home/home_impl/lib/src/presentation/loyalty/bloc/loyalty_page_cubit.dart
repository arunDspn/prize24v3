import 'dart:async';

import 'package:auth_api/auth_api.dart';
import 'package:dependencies/equality.dart';
import 'package:dependencies/state.dart';
import 'package:home_impl/src/domain/loyalty_service.dart';
import 'package:home_impl/src/presentation/loyalty/bloc/check_in_cubit.dart';

class LoyaltyPageState extends Equatable {
  const new({
    required this.authorized,
    this.items = const [],
    this.cursor,
    this.count,
    this.loading = false,
    this.failed = false,
  });
  final bool authorized;
  final List<Map<String, dynamic>> items;
  final String? cursor;
  final int? count;
  final bool loading;
  final bool failed;
  @override
  List<Object?> get props => [
    authorized,
    items,
    cursor,
    count,
    loading,
    failed,
  ];
}

/// Own progress and milestone bucket pages share paging and revocation behavior.
class LoyaltyPageCubit extends Cubit<LoyaltyPageState> {
  new(this.loyalty, this.identity, this.query)
    : super(LoyaltyPageState(authorized: _allowed(identity.current, query))) {
    _actor = identity.current?.uid;
    _subscription = identity.changes.listen((session) {
      _epoch++;
      _actor = session?.uid;
      emit(LoyaltyPageState(authorized: _allowed(session, query)));
      if (state.authorized) unawaited(load());
    });
    if (state.authorized) unawaited(load());
  }

  final LoyaltyService loyalty;
  final IdentityService identity;
  final Map<String, dynamic> query;
  late final StreamSubscription<IdentitySession?> _subscription;
  String? _actor;
  int _epoch = 0;

  static bool _allowed(IdentitySession? session, Map<String, dynamic> query) =>
      switch (query['section']) {
        'progress' ||
        'myPendingGifts' ||
        'myAvailableGifts' ||
        'myRedeemedGifts' ||
        'following' => session?.role == IdentityRole.customer,
        'giftPending' ||
        'giftHandovers' ||
        'giftShops' ||
        'followers' ||
        'broadcasts' => session?.role == IdentityRole.owner,
        _ => canCheckIn(session, query['shopId'] as String),
      };

  Future<void> load({bool more = false}) async {
    if (!state.authorized || state.loading) return;
    final epoch = _epoch;
    final old = state;
    emit(
      LoyaltyPageState(
        authorized: true,
        items: old.items,
        cursor: old.cursor,
        count: old.count,
        loading: true,
      ),
    );
    try {
      final result = await loyalty.page({
        ...query,
        if (more && old.cursor != null) 'cursor': old.cursor,
      });
      if (isClosed ||
          epoch != _epoch ||
          identity.current?.uid != _actor ||
          !_allowed(identity.current, query)) {
        return;
      }
      emit(
        LoyaltyPageState(
          authorized: true,
          items: [
            if (more) ...old.items,
            ...(result['items'] as List).map(
              (item) => Map<String, dynamic>.from(item as Map),
            ),
          ],
          cursor: result['nextCursor'] as String?,
          count: result['count'] as int?,
        ),
      );
    } on Exception catch (error) {
      if (isClosed || epoch != _epoch) return;
      emit(
        LoyaltyPageState(
          authorized:
              error is! LoyaltyRejection ||
              !['permission-denied', 'unauthenticated'].contains(error.code),
          failed: true,
        ),
      );
    }
  }

  @override
  Future<void> close() async {
    _epoch++;
    await _subscription.cancel();
    await super.close();
  }
}
