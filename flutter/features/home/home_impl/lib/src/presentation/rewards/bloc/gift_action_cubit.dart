import 'dart:async';

import 'package:auth_api/auth_api.dart';
import 'package:dependencies/equality.dart';
import 'package:dependencies/state.dart';
import 'package:home_impl/src/domain/loyalty_service.dart';
import 'package:home_impl/src/presentation/identity/bloc/identity_cubit.dart';
import 'package:home_impl/src/presentation/loyalty/bloc/check_in_cubit.dart';

class GiftActionState extends Equatable {
  const new({
    required this.authorized,
    this.busy = false,
    this.uncertain = false,
    this.error,
    this.result,
  });
  final bool authorized;
  final bool busy;
  final bool uncertain;
  final String? error;
  final Map<String, dynamic>? result;
  @override
  List<Object?> get props => [authorized, busy, uncertain, error, result];
}

/// Retain the same request through uncertain network outcomes and discard late
/// responses when the signed-in actor or shop authorization changes.
class GiftActionCubit extends Cubit<GiftActionState> {
  new(this.loyalty, this.identity, this.shopId, this.operation)
    : super(
        GiftActionState(
          authorized: _allowed(identity.current, shopId, operation),
        ),
      ) {
    _actor = identity.current?.uid;
    _role = identity.current?.role;
    _subscription = identity.changes.listen(_authorityChanged);
  }

  final LoyaltyService loyalty;
  final IdentityService identity;
  final String shopId;
  final String operation;
  late final StreamSubscription<IdentitySession?> _subscription;
  late final String? _actor;
  late final IdentityRole? _role;
  int _epoch = 0;
  Map<String, dynamic>? _pending;

  static bool _allowed(
    IdentitySession? session,
    String shopId,
    String operation,
  ) => ['allocateMilestone', 'redeemGift'].contains(operation)
      ? session?.role == IdentityRole.owner
      : canCheckIn(session, shopId);

  void _authorityChanged(IdentitySession? session) {
    final allowed =
        session?.uid == _actor &&
        session?.role == _role &&
        _allowed(session, shopId, operation);
    if (allowed && state.authorized) return;
    _epoch++;
    emit(
      GiftActionState(
        authorized: allowed,
        uncertain: _pending != null,
        error: _pending == null ? null : 'uncertain',
      ),
    );
  }

  Future<void> submit(Map<String, dynamic> data) async {
    if (!state.authorized ||
        state.busy ||
        state.uncertain ||
        state.result != null ||
        state.error != null) {
      return;
    }
    _pending = {'requestId': identityRequestId(), 'shopId': shopId, ...data};
    await retry();
  }

  Future<void> retry() async {
    final pending = _pending;
    if (!state.authorized || state.busy || pending == null) return;
    final epoch = _epoch;
    emit(const GiftActionState(authorized: true, busy: true));
    try {
      final result = await loyalty.execute(operation, pending);
      if (!_current(epoch)) return;
      _pending = null;
      emit(GiftActionState(authorized: true, result: result));
    } on Exception catch (error) {
      if (!_current(epoch)) return;
      final rejection = error is LoyaltyRejection;
      if (rejection) _pending = null;
      emit(
        GiftActionState(
          authorized:
              !rejection ||
              !['permission-denied', 'unauthenticated'].contains(error.code),
          uncertain: !rejection,
          error: rejection ? error.reason : 'uncertain',
        ),
      );
    }
  }

  bool _current(int epoch) =>
      !isClosed &&
      epoch == _epoch &&
      identity.current?.uid == _actor &&
      identity.current?.role == _role &&
      _allowed(identity.current, shopId, operation);

  void reset() {
    if (state.authorized && !state.busy && !state.uncertain) {
      emit(const GiftActionState(authorized: true));
    }
  }

  @override
  Future<void> close() async {
    _epoch++;
    await _subscription.cancel();
    await super.close();
  }
}
