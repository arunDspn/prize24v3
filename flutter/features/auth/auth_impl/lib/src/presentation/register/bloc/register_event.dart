/// Base class for all register events.
sealed class RegisterEvent {
  const new();

  /// Dispatched when the name field value changes.
  const factory nameChanged(String name) = RegisterNameChanged;

  /// Dispatched when the email field value changes.
  const factory emailChanged(String email) = RegisterEmailChanged;

  /// Dispatched when the password field value changes.
  const factory passwordChanged(String password) = RegisterPasswordChanged;

  /// Dispatched when the confirm password field value changes.
  const factory confirmPasswordChanged(String confirmPassword) =
      RegisterConfirmPasswordChanged;

  /// Dispatched when the user submits the register form.
  const factory registerSubmitted() = RegisterSubmitted;
}

final class RegisterNameChanged extends RegisterEvent {
  const new(this.name);

  final String name;
}

final class RegisterEmailChanged extends RegisterEvent {
  const new(this.email);

  final String email;
}

final class RegisterPasswordChanged extends RegisterEvent {
  const new(this.password);

  final String password;
}

final class RegisterConfirmPasswordChanged extends RegisterEvent {
  const new(this.confirmPassword);

  final String confirmPassword;
}

final class RegisterSubmitted extends RegisterEvent {
  const new();
}
