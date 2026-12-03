import 'package:dependencies/auto_route.dart';
import 'package:dependencies/state.dart';
import 'package:home_impl/src/presentation/profile/bloc/profile_bloc.dart';
import 'package:home_impl/src/presentation/profile/bloc/profile_event.dart';
import 'package:home_impl/src/presentation/profile/bloc/profile_state.dart';
import 'package:material_ui/material_ui.dart';
import 'package:p24_ui_kit/p24_ui_kit.dart';

/// Profile page displaying user information.
@RoutePage()
class const ProfilePage({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => ProfileBloc()..add(const ProfileStarted()),
    child: const _ProfileView(),
  );
}

class const _ProfileView() extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final state = context.watch<ProfileBloc>().state;
    final colors = context.colors;
    final typography = context.typography;
    final spacing = context.spacing;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Profile'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.router.maybePop(),
        ),
      ),
      body: SafeArea(
        child: _ProfileBody(
          state: state,
          colors: colors,
          typography: typography,
          spacing: spacing,
        ),
      ),
    );
  }
}

class const _ProfileBody({
  required final ProfileState state,
  required final P24ColorExtension colors,
  required final P24TypographyExtension typography,
  required final P24SpacingExtension spacing,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    if (state.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (state.hasError) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.error_outline, size: 48, color: colors.foreground.error),
            SizedBox(height: spacing.md),
            Text(
              state.error ?? 'Something went wrong',
              style: typography.body.regular.copyWith(
                color: colors.foreground.error,
              ),
              textAlign: TextAlign.center,
            ),
            SizedBox(height: spacing.lg),
            OutlinedButton(
              onPressed: () =>
                  context.read<ProfileBloc>().add(const ProfileRefreshed()),
              child: const Text('Retry'),
            ),
          ],
        ),
      );
    }

    return _ProfileContent(
      userName: state.userName,
      userEmail: state.userEmail,
      userPhone: state.userPhone,
      joinDate: state.joinDate,
      colors: colors,
      typography: typography,
      spacing: spacing,
    );
  }
}

/// Renders the actual profile content once data is available.
class const _ProfileContent({
  required final String userName,
  required final String userEmail,
  required final String userPhone,
  required final String joinDate,
  required final P24ColorExtension colors,
  required final P24TypographyExtension typography,
  required final P24SpacingExtension spacing,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.all(spacing.lg),
    child: Column(
      children: [
        // Avatar
        CircleAvatar(
          radius: 48,
          backgroundColor: colors.action.primary.active.withValues(alpha: 0.1),
          child: Icon(
            Icons.person,
            size: 48,
            color: colors.action.primary.active,
          ),
        ),
        SizedBox(height: spacing.lg),

        // User name
        Text(
          userName,
          style: typography.heading.h3.copyWith(fontWeight: FontWeight.bold),
        ),
        SizedBox(height: spacing.xs),
        Text(
          userEmail,
          style: typography.body.large.copyWith(
            color: colors.foreground.subtle,
          ),
        ),
        SizedBox(height: spacing.xl),

        // Info tiles
        _ProfileTile(
          icon: Icons.email_outlined,
          label: 'Email',
          value: userEmail,
        ),
        _ProfileTile(
          icon: Icons.phone_outlined,
          label: 'Phone',
          value: userPhone,
        ),
        _ProfileTile(
          icon: Icons.calendar_today_outlined,
          label: 'Joined',
          value: joinDate,
        ),
      ],
    ),
  );
}

/// A tile widget for displaying profile information.
class const _ProfileTile({
  required final IconData icon,
  required final String label,
  required final String value,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final spacing = context.spacing;

    return Padding(
      padding: EdgeInsets.symmetric(vertical: spacing.sm),
      child: Row(
        children: [
          Icon(icon, size: 20, color: colors.action.primary.active),
          SizedBox(width: spacing.md),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: typography.body.small.copyWith(
                  color: colors.foreground.subtle,
                ),
              ),
              Text(value, style: typography.body.regular),
            ],
          ),
        ],
      ),
    );
  }
}
