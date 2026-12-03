/// Base class for all login events.
sealed class LoginEvent {
  const new();

  /// Dispatched when the email field value changes.
  const factory emailChanged(String email) = LoginEmailChanged;

  /// Dispatched when the password field value changes.
  const factory passwordChanged(String password) = LoginPasswordChanged;

  /// Dispatched when the user submits the login form.
  const factory loginSubmitted() = LoginSubmitted;
}

final class LoginEmailChanged extends LoginEvent {
  const new(this.email);

  final String email;
}

final class LoginPasswordChanged extends LoginEvent {
  const new(this.password);

  final String password;
}

final class LoginSubmitted extends LoginEvent {
  const new();
}
