import 'package:dependencies/equality.dart';

/// State for the login form.
class LoginState extends Equatable {
  const new({
    this.email = '',
    this.password = '',
    this.isSubmitting = false,
    this.isSuccess = false,
    this.emailError,
    this.passwordError,
    this.error,
  });

  /// The email entered by the user.
  final String email;

  /// The password entered by the user.
  final String password;

  /// Whether a login request is in progress.
  final bool isSubmitting;

  /// Whether the login was successful.
  final bool isSuccess;

  /// Validation error for the email field.
  final String? emailError;

  /// Validation error for the password field.
  final String? passwordError;

  /// General error message from login attempt.
  final String? error;

  /// Creates a copy of this state with the given fields replaced.
  LoginState copyWith({
    String? email,
    String? password,
    bool? isSubmitting,
    bool? isSuccess,
    String? Function()? emailError,
    String? Function()? passwordError,
    String? Function()? error,
  }) => LoginState(
    email: email ?? this.email,
    password: password ?? this.password,
    isSubmitting: isSubmitting ?? this.isSubmitting,
    isSuccess: isSuccess ?? this.isSuccess,
    emailError: emailError != null ? emailError() : this.emailError,
    passwordError: passwordError != null ? passwordError() : this.passwordError,
    error: error != null ? error() : this.error,
  );

  @override
  List<Object?> get props => [
    email,
    password,
    isSubmitting,
    isSuccess,
    emailError,
    passwordError,
    error,
  ];
}
