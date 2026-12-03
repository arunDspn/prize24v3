import 'package:asset_core/asset_core.dart';
import 'package:flutter/widgets.dart';
import 'package:p24_ui_kit/src/initializers/p24_asset_preload_initializer.dart';
import 'package:p24_ui_kit/src/initializers/p24_font_initializer.dart';

/// Unified initializer for the UI Kit.
abstract final class P24UiKitInitializer() {
  static Future<void> initialize(
    BuildContext context, {
    List<P24Asset>? customAssets,
    List<P24Asset> additionalAssets = const [],
    bool parallelAssetLoading = true,
  }) async {
    await Future.wait([
      initializeFonts(),
      initializeAssets(
        context,
        customAssets: customAssets,
        additionalAssets: additionalAssets,
        parallel: parallelAssetLoading,
      ),
    ]);
  }

  static Future<void> initializeFonts() => P24FontInitializer.initialize();

  static Future<void> initializeAssets(
    BuildContext context, {
    List<P24Asset>? customAssets,
    List<P24Asset> additionalAssets = const [],
    bool parallel = true,
  }) => AssetPreloadInitializer.initialize(
    context,
    customAssets: customAssets,
    additionalAssets: additionalAssets,
    parallel: parallel,
  );
}
