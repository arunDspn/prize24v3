import 'package:feature_sdk/feature_sdk.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:home_impl/src/l10n/home_translations.g.dart';
import 'package:home_impl/src/presentation/settings/settings_page.dart';
import 'package:locale_core/locale_core.dart' as app_l10n;
import 'package:material_ui/material_ui.dart';
import 'package:router_registry/router_registry.dart';

/// Stands in for `SharedPreferences` so the test can assert on exactly what
/// the language toggle hands to durable storage.
class _RecordingLocaleStore() implements app_l10n.LocaleStore {
  String? value;

  @override
  Future<String?> read() async => value;

  @override
  Future<void> write(String languageTag) async => value = languageTag;

  @override
  Future<void> clear() async => value = null;
}

/// Stands in for push_notification_impl, which declares the settings page.
class const _PushManifest() extends FeatureManifest {
  @override
  Map<PageIdentifier, PageConfig> get pageConfigurations => {
    const _NotificationSettings(): const _NotificationSettings().config,
  };

  @override
  void registerRoutes(RouteRegistry registry) {}
}

class const _NotificationSettings() implements PageIdentifier {
  @override
  String get name => 'notificationSettings';

  @override
  PageConfig get config =>
      const PageConfig(deeplinkPath: SettingsPage.notificationSettingsPath);
}

void main() {
  late _RecordingLocaleStore store;

  setUp(() async {
    store = _RecordingLocaleStore();
    app_l10n.AppLocaleController.store = store;
    await app_l10n.LocaleSettings.setLocale(app_l10n.P24Locale.en);
    await LocaleSettings.setLocale(HomeLocale.en);
  });

  tearDown(() {
    app_l10n.AppLocaleController.resetStore();
    FeatureSDKRegistry.instance.clear();
  });

  Widget buildSubject() =>
      MaterialApp(home: TranslationProvider(child: const SettingsPage()));

  testWidgets('language toggle persists the chosen locale', (tester) async {
    await tester.pumpWidget(buildSubject());

    expect(store.value, isNull);

    await tester.tap(find.byIcon(Icons.language));
    await tester.pumpAndSettle();

    // The choice reached durable storage — this is the half slang's in-memory
    // LocaleSettings does not provide, and is what survives a process kill.
    expect(store.value, app_l10n.P24Locale.id.languageTag);
    // Both the feature-scoped and the app-wide slang instances moved.
    expect(LocaleSettings.currentLocale, HomeLocale.id);
    expect(app_l10n.LocaleSettings.currentLocale, app_l10n.P24Locale.id);
  });

  testWidgets('a cold start restores what the toggle persisted', (
    tester,
  ) async {
    await tester.pumpWidget(buildSubject());
    await tester.tap(find.byIcon(Icons.language));
    await tester.pumpAndSettle();

    // Simulate a process kill: slang's locale state is a plain in-process
    // singleton, so only what reached the store survives.
    await app_l10n.LocaleSettings.setLocale(app_l10n.P24Locale.en);
    await LocaleSettings.setLocale(HomeLocale.en);

    // What bootstrap.dart does before runApp().
    final restored = await app_l10n.AppLocaleController.restore();
    expect(restored, app_l10n.P24Locale.id);

    // What every feature shell does in initState, before its content builds —
    // so the first frame after a cold start is already Indonesian.
    final appLocale = app_l10n.LocaleSettings.currentLocale;
    await LocaleSettings.setLocale(
      HomeLocale.values.firstWhere(
        (l) => l.languageTag == appLocale.languageTag,
        orElse: () => HomeLocale.en,
      ),
    );

    await tester.pumpWidget(buildSubject());
    await tester.pump();

    expect(LocaleSettings.currentLocale, HomeLocale.id);
    // The very first frame after the cold start already renders the restored
    // locale — no flash of the base locale that then corrects itself.
    expect(find.text(homeL10n.settings.languageId), findsOneWidget);
    expect(find.text('English'), findsNothing);
  });

  testWidgets('notifications tile shows only when a feature declares it', (
    tester,
  ) async {
    await tester.pumpWidget(buildSubject());
    expect(find.byIcon(Icons.notifications_outlined), findsNothing);

    FeatureSDKRegistry.instance.register(const _PushManifest());
    // The page reads the registry when it builds.
    await tester.pumpWidget(const SizedBox());
    await tester.pumpWidget(buildSubject());
    expect(find.byIcon(Icons.notifications_outlined), findsOneWidget);
  });
}
