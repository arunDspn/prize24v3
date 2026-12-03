import 'dart:developer';

import 'package:auth_api/auth_api.dart';
import 'package:auth_impl/src/domain/usecases/register_usecase.dart';
import 'package:auth_impl/src/presentation/register/bloc/register_event.dart';
import 'package:auth_impl/src/presentation/register/bloc/register_state.dart';
import 'package:dependencies/state.dart';

/// Bloc that manages register form state and validation.
///
/// Delegates registration to [RegisterUseCase]. On success it emits
/// [RegisterState.isSuccess] and the page navigates back reactively
/// (e.g. via a BlocListener).
class RegisterBloc extends Bloc<RegisterEvent, RegisterState> {
  new(this._registerUseCase, this._authSDK) : super(const RegisterState()) {
    on<RegisterNameChanged>(_onNameChanged);
    on<RegisterEmailChanged>(_onEmailChanged);
    on<RegisterPasswordChanged>(_onPasswordChanged);
    on<RegisterConfirmPasswordChanged>(_onConfirmPasswordChanged);
    on<RegisterSubmitted>(_onRegisterSubmitted);
  }

  final RegisterUseCase _registerUseCase;
  final AuthSDK _authSDK;

  void _onNameChanged(RegisterNameChanged event, Emitter<RegisterState> emit) {
    emit(state.copyWith(name: event.name, nameError: () => null));
  }

  void _onEmailChanged(
    RegisterEmailChanged event,
    Emitter<RegisterState> emit,
  ) {
    emit(state.copyWith(email: event.email, emailError: () => null));
  }

  void _onPasswordChanged(
    RegisterPasswordChanged event,
    Emitter<RegisterState> emit,
  ) {
    emit(state.copyWith(password: event.password, passwordError: () => null));
  }

  void _onConfirmPasswordChanged(
    RegisterConfirmPasswordChanged event,
    Emitter<RegisterState> emit,
  ) {
    emit(
      state.copyWith(
        confirmPassword: event.confirmPassword,
        confirmPasswordError: () => null,
      ),
    );
  }

  Future<void> _onRegisterSubmitted(
    RegisterSubmitted event,
    Emitter<RegisterState> emit,
  ) async {
    // Validate name
    final name = state.name.trim();
    String? nameError;
    if (name.isEmpty) nameError = 'Name is required';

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
    } else if (password.length < 8) {
      passwordError = 'Password must be at least 8 characters';
    }

    // Validate confirm password
    final confirmPassword = state.confirmPassword;
    String? confirmPasswordError;
    if (confirmPassword.isEmpty) {
      confirmPasswordError = 'Please confirm password';
    } else if (confirmPassword != password) {
      confirmPasswordError = 'Passwords do not match';
    }

    if (nameError != null ||
        emailError != null ||
        passwordError != null ||
        confirmPasswordError != null) {
      emit(
        state.copyWith(
          nameError: () => nameError,
          emailError: () => emailError,
          passwordError: () => passwordError,
          confirmPasswordError: () => confirmPasswordError,
        ),
      );
      return;
    }

    emit(state.copyWith(isSubmitting: true, error: () => null));

    log(
      '_onRegisterSubmitted() - name: ${state.name}, email: ${state.email}',
      name: 'RegisterBloc',
    );

    final result = await _registerUseCase(
      RegisterParam(email: state.email.trim(), password: state.password),
    );

    result.fold(
      (failure) {
        log(
          '_onRegisterSubmitted() - error: ${failure.message}',
          name: 'RegisterBloc',
        );
        emit(state.copyWith(isSubmitting: false, error: () => failure.message));
      },
      (value) {
        log(
          '_onRegisterSubmitted() - success, userId: ${value.userId}',
          name: 'RegisterBloc',
        );
        emit(state.copyWith(isSubmitting: false, isSuccess: true));

        // Signal login success after registration - navigation handled reactively.
        _authSDK.loginSuccess(userId: value.userId);
      },
    );
  }
}
