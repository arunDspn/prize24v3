import 'dart:developer';

import 'package:auth_api/auth_api.dart';
import 'package:auth_impl/src/domain/usecases/login_usecase.dart';
import 'package:auth_impl/src/presentation/login/bloc/login_event.dart';
import 'package:auth_impl/src/presentation/login/bloc/login_state.dart';
import 'package:dependencies/state.dart';

/// Bloc that manages login form state and authentication.
///
/// Handles email/password validation and delegates login to [LoginUseCase].
/// `AuthShellPage` builds it from its container lease.
class LoginBloc extends Bloc<LoginEvent, LoginState> {
  new(this._loginUseCase, this._authSDK) : super(const LoginState()) {
    on<LoginEmailChanged>(_onEmailChanged);
    on<LoginPasswordChanged>(_onPasswordChanged);
    on<LoginSubmitted>(_onLoginSubmitted);
  }

  final LoginUseCase _loginUseCase;
  final AuthSDK _authSDK;

  void _onEmailChanged(LoginEmailChanged event, Emitter<LoginState> emit) {
    emit(state.copyWith(email: event.email, emailError: () => null));
  }

  void _onPasswordChanged(
    LoginPasswordChanged event,
    Emitter<LoginState> emit,
  ) {
    emit(state.copyWith(password: event.password, passwordError: () => null));
  }

  Future<void> _onLoginSubmitted(
    LoginSubmitted event,
    Emitter<LoginState> emit,
  ) async {
    // Validate email
    final email = state.email.trim();
    String? emailError;
    if (email.isEmpty) {
      emailError = 'Email is required';
    } else if (!RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$').hasMatch(email)) {
      emailError = 'Please enter a valid email';
    }

    // Validate password
    final password = state.password;
    String? passwordError;
    if (password.isEmpty) {
      passwordError = 'Password is required';
    }

    if (emailError != null || passwordError != null) {
      emit(
        state.copyWith(
          emailError: () => emailError,
          passwordError: () => passwordError,
        ),
      );
      return;
    }

    emit(state.copyWith(isSubmitting: true, error: () => null));

    log('_onLoginSubmitted() - email: ${state.email}', name: 'LoginBloc');

    final result = await _loginUseCase(
      LoginParam(email: state.email.trim(), password: state.password),
    );

    result.fold(
      (failure) {
        log(
          '_onLoginSubmitted() - error: ${failure.message}',
          name: 'LoginBloc',
        );
        emit(state.copyWith(isSubmitting: false, error: () => failure.message));
      },
      (value) {
        log(
          '_onLoginSubmitted() - success, userId: ${value.userId}',
          name: 'LoginBloc',
        );
        emit(state.copyWith(isSubmitting: false, isSuccess: true));

        // Signal login success - navigation handled reactively.
        _authSDK.loginSuccess(userId: value.userId);
      },
    );
  }
}
