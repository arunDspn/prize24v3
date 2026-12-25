import 'dart:async';

import 'package:auth_api/auth_api.dart';
import 'package:dependencies/equality.dart';
import 'package:dependencies/state.dart';
import 'package:home_impl/src/domain/loyalty_service.dart';
import 'package:home_impl/src/presentation/identity/bloc/identity_cubit.dart';

class MessagingActionState extends Equatable {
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

/// An ambiguous network outcome retains the exact request and its actor.
class MessagingActionCubit extends Cubit<MessagingActionState> {
  new(this.loyalty, this.identity, this.operation, this.role)
    : super(MessagingActionState(authorized: identity.current?.role == role)) {
    _actor = identity.current?.uid;
    _subscription = identity.changes.listen((session) {
      final authorized = session?.uid == _actor && session?.role == role;
      if (authorized && state.authorized) return;
      _epoch++;
      emit(
        MessagingActionState(
          authorized: authorized,
          uncertain: _pending != null,
          error: _pending == null ? null : 'uncertain',
        ),
      );
    });
  }
  final LoyaltyService loyalty;
  final IdentityService identity;
  final String operation;
  final IdentityRole role;
  late final String? _actor;
  late final StreamSubscription<IdentitySession?> _subscription;
  Map<String, dynamic>? _pending;
  int _epoch = 0;

  Future<void> submit(Map<String, dynamic> data) async {
    if (!state.authorized ||
        state.busy ||
        state.uncertain ||
        state.result != null) {
      return;
    }
    _pending = {'requestId': identityRequestId(), ...data};
    await retry();
  }

  Future<void> retry() async {
    final pending = _pending;
    if (!state.authorized || state.busy || pending == null) return;
    final epoch = _epoch;
    emit(const MessagingActionState(authorized: true, busy: true));
    try {
      final result = await loyalty.execute(operation, pending);
      if (!_current(epoch)) return;
      _pending = null;
      emit(MessagingActionState(authorized: true, result: result));
    } on Exception catch (error) {
      if (!_current(epoch)) return;
      final rejection = error is LoyaltyRejection;
      if (rejection) _pending = null;
      emit(
        MessagingActionState(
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
      identity.current?.role == role;

  void reset() {
    if (state.authorized && !state.busy && !state.uncertain) {
      emit(const MessagingActionState(authorized: true));
    }
  }

  @override
  Future<void> close() async {
    _epoch++;
    await _subscription.cancel();
    await super.close();
  }
}
