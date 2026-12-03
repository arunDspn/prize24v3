import 'package:asset_core/asset_core.dart';
import 'package:flutter/widgets.dart';
import 'package:p24_ui_kit/src/utilities/asset_precacher.dart';

/// Initializer for preloading critical assets during app startup.
abstract final class AssetPreloadInitializer() {
  static List<P24Asset> get defaultCriticalAssets => [];

  static Future<void> initialize(
    BuildContext context, {
    List<P24Asset>? customAssets,
    List<P24Asset> additionalAssets = const [],
    bool parallel = true,
  }) async {
    final assets =
        customAssets ?? [...defaultCriticalAssets, ...additionalAssets];
    if (assets.isEmpty) return;
    await AssetPrecacher.precache(context, assets: assets, parallel: parallel);
  }
}
