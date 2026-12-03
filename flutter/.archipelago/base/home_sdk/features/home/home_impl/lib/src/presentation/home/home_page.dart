import 'package:auth_api/auth_api.dart';
import 'package:dependencies/auto_route.dart';
import 'package:home_impl/src/l10n/home_translations.g.dart';
import 'package:home_impl/src/presentation/home_shell_page.dart';
import 'package:home_impl/src/router/home_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:p24_ui_kit/p24_ui_kit.dart';

/// Home dashboard page.
///
/// Displays a welcome message, quick action cards for navigating
/// to profile and settings, and a logout button.
///
/// Logs out through [AuthSDK], which [HomeScope] provides.
@RoutePage()
class const HomePage({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = context.homeL10n;
    final colors = context.colors;
    final typography = context.typography;
    final spacing = context.spacing;

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.dashboard.title),
        backgroundColor: Colors.transparent,
        elevation: 0,
        actions: [
          IconButton(
            onPressed: () => _handleLogout(context),
            icon: const Icon(Icons.logout),
            tooltip: l10n.dashboard.logoutButton,
          ),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: EdgeInsets.all(spacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Welcome section
              Text(
                l10n.dashboard.welcome,
                style: typography.heading.h2.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              SizedBox(height: spacing.sm),
              Text(
                l10n.dashboard.subtitle,
                style: typography.body.large.copyWith(
                  color: colors.foreground.subtle,
                ),
              ),
              SizedBox(height: spacing.xl),

              // Quick action cards
              Text(
                'Quick Actions',
                style: typography.heading.h5.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              SizedBox(height: spacing.md),
              Row(
                children: [
                  Expanded(
                    child: _ActionCard(
                      icon: Icons.person_outlined,
                      title: 'Profile',
                      subtitle: 'View your profile',
                      color: colors.action.primary.active,
                      onTap: () => context.router.push(const ProfileRoute()),
                    ),
                  ),
                  SizedBox(width: spacing.md),
                  Expanded(
                    child: _ActionCard(
                      icon: Icons.settings_outlined,
                      title: 'Settings',
                      subtitle: 'App preferences',
                      color: colors.action.primary.active,
                      onTap: () => context.router.push(const SettingsRoute()),
                    ),
                  ),
                ],
              ),
              const Spacer(),

              // Logout button
              Center(
                child: SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: OutlinedButton(
                    onPressed: () => _handleLogout(context),
                    child: Text(l10n.dashboard.logoutButton),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _handleLogout(BuildContext context) async {
    await HomeScope.of(context).authSDK.logout();
  }
}

/// A card widget for quick action navigation.
class const _ActionCard({
  required final IconData icon,
  required final String title,
  required final String subtitle,
  required final Color color,
  required final VoidCallback onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final spacing = context.spacing;

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: colors.outline.main),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: EdgeInsets.all(spacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: EdgeInsets.all(spacing.sm),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, color: color, size: 24),
              ),
              SizedBox(height: spacing.md),
              Text(
                title,
                style: typography.heading.h6.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              SizedBox(height: spacing.xs),
              Text(
                subtitle,
                style: typography.body.small.copyWith(
                  color: colors.foreground.subtle,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
