import 'package:dependencies/auto_route.dart';
import 'package:feature_sdk/feature_sdk.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:locale_core/locale_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:router_registry/router_registry.dart';
import 'package:p24/app.dart';
import 'package:p24/router/app_router.dart';

// Fails if app.dart stops wiring slang's locale and the Material delegates
// into MaterialApp, which breaks Material widgets outside `en`.
void main() {
  setUpAll(FeatureSDKRegistry.instance.clear);

  tearDown(() => LocaleSettings.setLocale(P24Locale.en));

  testWidgets('MaterialApp follows the slang locale and has delegates', (
    tester,
  ) async {
    final registry = RouteRegistryImpl()
      ..register([
        AutoRoute(
          path: '/',
          page: PageInfo('Home', builder: (_) => const Text('home')),
        ),
      ]);

    await tester.pumpWidget(P24App(router: AppRouter(registry)));
    await tester.pumpAndSettle();

    MaterialApp app() => tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(app().locale, P24Locale.en.flutterLocale);
    expect(app().supportedLocales, AppLocaleUtils.supportedLocales);
    expect(app().localizationsDelegates, GlobalMaterialLocalizations.delegates);

    await tester.runAsync(() => LocaleSettings.setLocale(P24Locale.id));
    await tester.pumpAndSettle();

    expect(app().locale, P24Locale.id.flutterLocale);
  });
}
