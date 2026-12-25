import 'dart:async';

import 'package:auth_api/auth_api.dart';
import 'package:dependencies/equality.dart';
import 'package:dependencies/state.dart';
import 'package:home_impl/src/domain/loyalty_service.dart';

class AuditState extends Equatable {
  const new({
    required this.authorized,
    this.filters = const {},
    this.items = const [],
    this.cursor,
    this.loading = false,
    this.failed = false,
  });
  final bool authorized;
  final Map<String, dynamic> filters;
  final List<Map<String, dynamic>> items;
  final Map<String, dynamic>? cursor;
  final bool loading;
  final bool failed;
  @override
  List<Object?> get props => [
    authorized,
    filters,
    items,
    cursor,
    loading,
    failed,
  ];
}

class AuditCubit extends Cubit<AuditState> {
  new(this.loyalty, this.identity)
    : super(
        AuditState(authorized: identity.current?.role == IdentityRole.owner),
      ) {
    _actor = identity.current?.uid;
    _subscription = identity.changes.listen((session) {
      _epoch++;
      final authorized =
          session?.uid == _actor && session?.role == IdentityRole.owner;
      emit(AuditState(authorized: authorized, filters: state.filters));
      if (authorized) unawaited(load());
    });
    if (state.authorized) unawaited(load());
  }
  final LoyaltyService loyalty;
  final IdentityService identity;
  late final String? _actor;
  late final StreamSubscription<IdentitySession?> _subscription;
  int _epoch = 0;

  Future<void> apply(Map<String, dynamic> filters) async {
    if (!state.authorized) return;
    _epoch++;
    emit(AuditState(authorized: true, filters: Map.unmodifiable(filters)));
    await load();
  }

  Future<void> load({bool more = false}) async {
    if (!state.authorized || state.loading) return;
    final epoch = _epoch;
    final old = state;
    emit(
      AuditState(
        authorized: true,
        filters: old.filters,
        items: old.items,
        cursor: old.cursor,
        loading: true,
      ),
    );
    try {
      final result = await loyalty.page({
        'section': 'audit',
        ...old.filters,
        if (more && old.cursor != null) 'cursor': old.cursor,
      });
      if (!_current(epoch)) return;
      final cursor = result['nextCursor'] as Map?;
      emit(
        AuditState(
          authorized: true,
          filters: old.filters,
          items: [
            if (more) ...old.items,
            ...(result['items'] as List).map(
              (item) => Map<String, dynamic>.from(item as Map),
            ),
          ],
          cursor: cursor == null ? null : Map<String, dynamic>.from(cursor),
        ),
      );
    } on Exception catch (error) {
      if (!_current(epoch)) return;
      emit(
        AuditState(
          authorized:
              error is! LoyaltyRejection ||
              !['permission-denied', 'unauthenticated'].contains(error.code),
          filters: old.filters,
          failed: true,
        ),
      );
    }
  }

  bool _current(int epoch) =>
      !isClosed &&
      epoch == _epoch &&
      identity.current?.uid == _actor &&
      identity.current?.role == IdentityRole.owner;
  @override
  Future<void> close() async {
    _epoch++;
    await _subscription.cancel();
    await super.close();
  }
}
