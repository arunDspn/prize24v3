import 'dart:async';

import 'package:dependencies/auto_route.dart';
import 'package:feature_sdk/feature_sdk.dart';
import 'package:home_impl/src/l10n/home_translations.g.dart';
import 'package:locale_core/locale_core.dart' as app_l10n;
import 'package:material_ui/material_ui.dart';

/// Settings page for app preferences.
@RoutePage()
class const SettingsPage({super.key}) extends StatelessWidget {
  /// Path of push_notification_impl's settings page
  /// (`PushNotificationSDK.settingsPath`). Matched by path so home does not
  /// depend on the push packages; the tile is hidden when no installed
  /// feature declares it.
  static const String notificationSettingsPath = '/notification-settings';

  @override
  Widget build(BuildContext context) {
    final l10n = context.homeL10n;

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.settings.title),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.router.maybePop(),
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // Language setting
            Builder(
              builder: (context) {
                final currentLocale = LocaleSettings.currentLocale;
                final isEn = currentLocale == HomeLocale.en;
                return _SettingsTile(
                  icon: Icons.language,
                  title: l10n.settings.language,
                  subtitle: isEn
                      ? l10n.settings.languageEn
                      : l10n.settings.languageId,
                  onTap: () {
                    final newLocale = isEn ? HomeLocale.id : HomeLocale.en;
                    // Feature-scoped: rebuilds this page's own
                    // TranslationProvider subtree immediately.
                    LocaleSettings.setLocale(newLocale);
                    // App-wide AND durable. Never call
                    // app_l10n.LocaleSettings.setLocale directly from UI —
                    // locale_core's AppLocaleController is the one place that
                    // persists the choice, so a change made around it survives
                    // in memory but is lost on the next cold start. Other
                    // features' shells pick the new locale up from the app-wide
                    // LocaleSettings on their next route build.
                    unawaited(
                      app_l10n.AppLocaleController.setLocale(
                        app_l10n.P24Locale.values.firstWhere(
                          (l) => l.languageTag == newLocale.languageTag,
                          orElse: () => app_l10n.P24Locale.en,
                        ),
                      ),
                    );
                  },
                );
              },
            ),
            const Divider(),

            // Theme setting
            _SettingsTile(
              icon: Icons.palette_outlined,
              title: l10n.settings.theme,
              subtitle: l10n.settings.themeDefault,
              onTap: () {
                // TODO(user): Implement theme switching
              },
            ),
            const Divider(),

            if (FeatureSDKRegistry.instance.enabledPageConfigurations.values
                .any((c) => c.deeplinkPath == notificationSettingsPath)) ...[
              _SettingsTile(
                icon: Icons.notifications_outlined,
                title: l10n.settings.notifications,
                subtitle: l10n.settings.notificationsSubtitle,
                onTap: () =>
                    context.router.root.pushPath(notificationSettingsPath),
              ),
              const Divider(),
            ],

            // About
            _SettingsTile(
              icon: Icons.info_outlined,
              title: l10n.settings.about,
              subtitle: 'Version 0.1.0',
              onTap: () {
                // TODO(user): Show about dialog
              },
            ),
          ],
        ),
      ),
    );
  }
}

/// A tile widget for settings items.
class const _SettingsTile({
  required final IconData icon,
  required final String title,
  required final String subtitle,
  required final VoidCallback onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => ListTile(
    leading: Icon(icon),
    title: Text(title),
    subtitle: Text(subtitle),
    trailing: const Icon(Icons.chevron_right),
    onTap: onTap,
  );
}
