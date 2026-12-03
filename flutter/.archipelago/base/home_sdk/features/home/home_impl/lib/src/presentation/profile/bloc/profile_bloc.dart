import 'package:dependencies/state.dart';

import 'package:home_impl/src/presentation/profile/bloc/profile_event.dart';
import 'package:home_impl/src/presentation/profile/bloc/profile_state.dart';

/// Bloc that manages profile page state.
///
/// Loads mock user profile data with a simulated async delay to
/// represent a real API call pattern.
class ProfileBloc extends Bloc<ProfileEvent, ProfileState> {
  new() : super(const ProfileState.initial()) {
    on<ProfileStarted>(_onStarted);
    on<ProfileRefreshed>(_onStarted);
  }

  Future<void> _onStarted(
    ProfileEvent event,
    Emitter<ProfileState> emit,
  ) async {
    emit(state.copyWith(isLoading: true, error: () => null));

    try {
      // Simulate network / cache round-trip.
      await Future<void>.delayed(const Duration(milliseconds: 600));

      emit(
        state.copyWith(
          isLoading: false,
          userName: 'John Doe',
          userEmail: 'john.doe@example.com',
          userPhone: '+1 234 567 890',
          joinDate: 'January 2024',
        ),
      );
    } catch (e) {
      emit(state.copyWith(isLoading: false, error: e.toString));
    }
  }
}
