import 'package:dependencies/auto_route.dart';
import 'package:locale_core/locale_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:p24/router/app_router.dart';
import 'package:p24_ui_kit/p24_ui_kit.dart';

class const P24App({required final AppRouter router, super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => TranslationProvider(
    child: Builder(
      builder: (context) => MaterialApp.router(
        // Locale wiring: follows AppLocaleController.setLocale (slang's
        // LocaleSettings) and gives Material widgets their localizations.
        locale: TranslationProvider.of(context).flutterLocale,
        supportedLocales: AppLocaleUtils.supportedLocales,
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        title: 'P24',
        theme: P24Theme.light(),
        darkTheme: P24Theme.dark(),
        routerConfig: router.config(
          deepLinkBuilder: (_) => DeepLink.path(router.initialPath),
          // Brick-owned: observer bricks' post_gen fill this region. auto_route
          // calls the builder once per navigator, so return new instances.
          navigatorObservers: () => [
            // archipelago:navigator_observers:start
            // archipelago:navigator_observers:end
          ],
        ),
        // Brick-owned: app_debugger's post_gen fills this region.
        // archipelago:app_builder:start
        // archipelago:app_builder:end
      ),
    ),
  );
}
