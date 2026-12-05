import 'package:auth_api/auth_api.dart';
import 'package:dependencies/equality.dart';
import 'package:dependencies/state.dart';

class SignInState extends Equatable {
  const new({this.busy = false, this.failed = false});
  final bool busy;
  final bool failed;
  @override
  List<Object?> get props => [busy, failed];
}

class SignInCubit extends Cubit<SignInState> {
  new(this._identity, this._auth) : super(const SignInState());
  final IdentityService _identity;
  final AuthSDK _auth;

  Future<void> signIn(IdentityProvider provider) async {
    if (state.busy) return;
    emit(const SignInState(busy: true));
    try {
      final signedIn = await _identity.signIn(provider);
      if (isClosed) return;
      emit(const SignInState());
      if (signedIn && _identity.current != null) {
        _auth.loginSuccess(userId: _identity.current!.uid);
      }
    } on Exception {
      if (!isClosed) emit(const SignInState(failed: true));
    }
  }

  Future<void> retrySession() async {
    if (state.busy) return;
    emit(const SignInState(busy: true));
    try {
      final restored = await _identity.restore();
      if (isClosed) return;
      emit(SignInState(failed: !restored));
      if (restored) _auth.loginSuccess(userId: _identity.current!.uid);
    } on Exception {
      if (!isClosed) emit(const SignInState(failed: true));
    }
  }
}
