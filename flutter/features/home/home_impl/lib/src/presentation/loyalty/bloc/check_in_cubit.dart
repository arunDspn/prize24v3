import 'dart:async';

import 'package:auth_api/auth_api.dart';
import 'package:dependencies/equality.dart';
import 'package:dependencies/state.dart';
import 'package:home_impl/src/domain/loyalty_service.dart';
import 'package:home_impl/src/presentation/identity/bloc/identity_cubit.dart';

bool canCheckIn(IdentitySession? session, String shopId) =>
    session?.role == IdentityRole.owner ||
    (session?.role == IdentityRole.staff && session!.shopIds.contains(shopId));

/// Parse decimal INR without floating point rounding.
int? billAmountMinor(String input) {
  final value = input.trim();
  if (!RegExp(r'^\d+(\.\d{1,2})?$').hasMatch(value)) return null;
  final parts = value.split('.');
  final minor = int.tryParse(
    '${parts.first}${parts.length == 2 ? parts.last.padRight(2, '0') : '00'}',
  );
  return minor != null && minor > 0 && minor <= 9007199254740991 ? minor : null;
}

class CheckInState extends Equatable {
  const new({
    required this.authorized,
    this.customerUid,
    this.customerName,
    this.shopName,
    this.result,
    this.busy = false,
    this.uncertain = false,
    this.error,
  });
  final bool authorized;
  final String? customerUid;
  final String? customerName;
  final String? shopName;
  final Map<String, dynamic>? result;
  final bool busy;
  final bool uncertain;
  final String? error;
  bool get resolved => customerName != null;
  @override
  List<Object?> get props => [
    authorized,
    customerUid,
    customerName,
    shopName,
    result,
    busy,
    uncertain,
    error,
  ];
}

class CheckInCubit extends Cubit<CheckInState> {
  new(this.loyalty, this.identity, this.shopId)
    : super(CheckInState(authorized: canCheckIn(identity.current, shopId))) {
    _actor = identity.current?.uid;
    _subscription = identity.changes.listen(_authorityChanged);
  }

  final LoyaltyService loyalty;
  final IdentityService identity;
  final String shopId;
  late final StreamSubscription<IdentitySession?> _subscription;
  String? _actor;
  int _epoch = 0;
  Map<String, dynamic>? _pending;

  void _authorityChanged(IdentitySession? session) {
    final authorized = canCheckIn(session, shopId);
    if (authorized && session?.uid == _actor && state.authorized) return;
    _epoch++;
    if (session != null && session.uid != _actor) {
      _pending = null;
      _actor = session.uid;
    }
    emit(CheckInState(authorized: authorized, uncertain: _pending != null));
  }

  bool _current(int epoch) =>
      !isClosed &&
      epoch == _epoch &&
      state.authorized &&
      identity.current?.uid == _actor &&
      canCheckIn(identity.current, shopId);

  Future<void> scan(String uid) async {
    if (!state.authorized ||
        state.customerUid != null ||
        state.busy ||
        state.uncertain ||
        state.result != null) {
      return;
    }
    if (uid.isEmpty) return;
    final epoch = _epoch;
    emit(CheckInState(authorized: true, customerUid: uid, busy: true));
    try {
      final result = await loyalty.execute('lookup', {
        'requestId': identityRequestId(),
        'shopId': shopId,
        'customerUid': uid,
      });
      if (!_current(epoch)) return;
      emit(
        CheckInState(
          authorized: true,
          customerUid: uid,
          customerName: result['displayName'] as String,
          shopName: result['shopName'] as String,
        ),
      );
    } on Exception catch (error) {
      if (!_current(epoch)) return;
      emit(
        CheckInState(
          authorized: !_denied(error),
          customerUid: _denied(error) ? null : uid,
          error: error is LoyaltyRejection ? error.reason : 'lookup',
        ),
      );
    }
  }

  Future<void> confirm(String bill, String amount) async {
    if (!state.authorized ||
        !state.resolved ||
        state.busy ||
        state.result != null ||
        state.uncertain) {
      return;
    }
    final number = bill.trim();
    final minor = billAmountMinor(amount);
    if (number.isEmpty || number.length > 128 || minor == null) {
      emit(
        CheckInState(
          authorized: true,
          customerUid: state.customerUid,
          customerName: state.customerName,
          shopName: state.shopName,
          error: 'invalid_bill',
        ),
      );
      return;
    }
    _pending = {
      'requestId': identityRequestId(),
      'shopId': shopId,
      'customerUid': state.customerUid,
      'billNumber': number,
      'billAmountMinor': minor,
    };
    await retry();
  }

  Future<void> retry() async {
    final pending = _pending;
    if (!state.authorized || state.busy || pending == null) return;
    final epoch = _epoch;
    final old = state;
    emit(
      CheckInState(
        authorized: true,
        customerUid: old.customerUid ?? pending['customerUid'] as String,
        customerName: old.customerName,
        shopName: old.shopName,
        busy: true,
      ),
    );
    try {
      final result = await loyalty.execute('credit', pending);
      if (!_current(epoch)) return;
      if (identical(_pending, pending)) _pending = null;
      emit(CheckInState(authorized: true, result: result));
    } on Exception catch (error) {
      if (!_current(epoch)) return;
      if (error is LoyaltyRejection && identical(_pending, pending)) {
        _pending = null;
      }
      emit(
        CheckInState(
          authorized: !_denied(error),
          customerUid: _denied(error) ? null : old.customerUid,
          customerName: _denied(error) ? null : old.customerName,
          shopName: _denied(error) ? null : old.shopName,
          uncertain: error is! LoyaltyRejection,
          error: error is LoyaltyRejection ? error.reason : 'uncertain',
        ),
      );
    }
  }

  bool _denied(Exception error) =>
      error is LoyaltyRejection &&
      ['permission-denied', 'unauthenticated'].contains(error.code);

  void reset() {
    if (!state.authorized || state.busy || state.uncertain) return;
    emit(const CheckInState(authorized: true));
  }

  @override
  Future<void> close() async {
    _epoch++;
    await _subscription.cancel();
    await super.close();
  }
}
