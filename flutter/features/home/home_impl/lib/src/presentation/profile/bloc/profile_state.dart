import 'package:dependencies/equality.dart';

/// State for the Profile bloc.
///
/// Holds all data needed to render the profile page. Uses Equatable for
/// value equality and manual copyWith instead of freezed.
final class ProfileState extends Equatable {
  const new({
    this.isLoading = false,
    this.userName = '',
    this.userEmail = '',
    this.userPhone = '',
    this.joinDate = '',
    this.error,
  });

  const new initial() : this();

  final bool isLoading;
  final String userName;
  final String userEmail;
  final String userPhone;
  final String joinDate;
  final String? error;

  bool get hasError => error != null;

  ProfileState copyWith({
    bool? isLoading,
    String? userName,
    String? userEmail,
    String? userPhone,
    String? joinDate,
    String? Function()? error,
  }) => ProfileState(
    isLoading: isLoading ?? this.isLoading,
    userName: userName ?? this.userName,
    userEmail: userEmail ?? this.userEmail,
    userPhone: userPhone ?? this.userPhone,
    joinDate: joinDate ?? this.joinDate,
    error: error != null ? error() : this.error,
  );

  @override
  List<Object?> get props => [
    isLoading,
    userName,
    userEmail,
    userPhone,
    joinDate,
    error,
  ];
}
