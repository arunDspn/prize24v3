import 'package:dependencies/equality.dart';

/// State for the register form.
class RegisterState extends Equatable {
  const new({
    this.name = '',
    this.email = '',
    this.password = '',
    this.confirmPassword = '',
    this.isSubmitting = false,
    this.isSuccess = false,
    this.nameError,
    this.emailError,
    this.passwordError,
    this.confirmPasswordError,
    this.error,
  });

  /// The full name entered by the user.
  final String name;

  /// The email entered by the user.
  final String email;

  /// The password entered by the user.
  final String password;

  /// The confirm password entered by the user.
  final String confirmPassword;

  /// Whether a register request is in progress.
  final bool isSubmitting;

  /// Whether registration was successful.
  final bool isSuccess;

  /// Validation error for the name field.
  final String? nameError;

  /// Validation error for the email field.
  final String? emailError;

  /// Validation error for the password field.
  final String? passwordError;

  /// Validation error for the confirm password field.
  final String? confirmPasswordError;

  /// General error message from registration attempt.
  final String? error;

  /// Creates a copy of this state with the given fields replaced.
  RegisterState copyWith({
    String? name,
    String? email,
    String? password,
    String? confirmPassword,
    bool? isSubmitting,
    bool? isSuccess,
    String? Function()? nameError,
    String? Function()? emailError,
    String? Function()? passwordError,
    String? Function()? confirmPasswordError,
    String? Function()? error,
  }) => RegisterState(
    name: name ?? this.name,
    email: email ?? this.email,
    password: password ?? this.password,
    confirmPassword: confirmPassword ?? this.confirmPassword,
    isSubmitting: isSubmitting ?? this.isSubmitting,
    isSuccess: isSuccess ?? this.isSuccess,
    nameError: nameError != null ? nameError() : this.nameError,
    emailError: emailError != null ? emailError() : this.emailError,
    passwordError: passwordError != null ? passwordError() : this.passwordError,
    confirmPasswordError: confirmPasswordError != null
        ? confirmPasswordError()
        : this.confirmPasswordError,
    error: error != null ? error() : this.error,
  );

  @override
  List<Object?> get props => [
    name,
    email,
    password,
    confirmPassword,
    isSubmitting,
    isSuccess,
    nameError,
    emailError,
    passwordError,
    confirmPasswordError,
    error,
  ];
}
