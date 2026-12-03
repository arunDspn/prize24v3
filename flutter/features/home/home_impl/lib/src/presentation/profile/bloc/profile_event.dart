import 'package:dependencies/equality.dart';

/// Events for the Profile bloc.
sealed class ProfileEvent extends Equatable {
  const new();
}

/// Triggered when the profile page is first shown.
final class ProfileStarted extends ProfileEvent {
  const new();

  @override
  List<Object?> get props => [];
}

/// Triggered when the user requests a profile refresh.
final class ProfileRefreshed extends ProfileEvent {
  const new();

  @override
  List<Object?> get props => [];
}
