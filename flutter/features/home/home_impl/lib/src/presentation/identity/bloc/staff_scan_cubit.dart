import 'package:auth_api/auth_api.dart';
import 'package:dependencies/equality.dart';
import 'package:dependencies/state.dart';
import 'package:home_impl/src/presentation/identity/bloc/identity_cubit.dart';

class StaffScanState extends Equatable {
  const new({
    this.uid,
    this.busy = false,
    this.succeeded = false,
    this.failed = false,
  });
  final String? uid;
  final bool busy;
  final bool succeeded;
  final bool failed;
  @override
  List<Object?> get props => [uid, busy, succeeded, failed];
}

/// A camera frame is submitted once. An uncertain retry retains its request ID.
class StaffScanCubit extends Cubit<StaffScanState> {
  new(this.service, this.shopId) : super(const StaffScanState());
  final IdentityService service;
  final String shopId;
  String? _requestId;

  Future<void> scan(String uid) async {
    if (state.uid != null || state.busy || state.succeeded) return;
    if (uid.isEmpty ||
        uid.length > 128 ||
        uid.contains('/') ||
        uid.trim() != uid) {
      emit(const StaffScanState(failed: true));
      return;
    }
    _requestId = identityRequestId();
    emit(StaffScanState(uid: uid));
    await retry();
  }

  Future<void> retry() async {
    if (state.uid == null || state.busy || state.succeeded) return;
    final uid = state.uid!;
    emit(StaffScanState(uid: uid, busy: true));
    try {
      if (service.current?.role != IdentityRole.owner) {
        emit(StaffScanState(uid: uid, failed: true));
        return;
      }
      await service.execute('addStaffByQr', {
        'requestId': _requestId,
        'customerUid': uid,
        'shopId': shopId,
      });
      if (!isClosed) emit(StaffScanState(uid: uid, succeeded: true));
    } on Exception {
      if (!isClosed) emit(StaffScanState(uid: uid, failed: true));
    }
  }
}
