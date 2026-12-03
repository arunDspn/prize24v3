import 'dart:async';

import 'package:asset_core/asset_core.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:p24_ui_kit/src/utilities/lottie_cache.dart';

/// A utility class for pre-caching assets.
class AssetPrecacher._() {
  static Future<void> precache(
    BuildContext context, {
    required List<P24Asset> assets,
    bool parallel = true,
  }) async {
    if (parallel) {
      await Future.wait(assets.map((a) => _precacheAsset(context, a)));
    } else {
      for (final a in assets) {
        await _precacheAsset(context, a);
      }
    }
  }

  static Future<void> _precacheAsset(
    BuildContext context,
    P24Asset asset,
  ) async {
    switch (asset.data.type) {
      case P24AssetType.svg:
        await _precacheSvg(context, asset.data);
      case P24AssetType.lottie:
        await lottieCache.load(
          asset.data.path,
          package: asset.data.packageName,
        );
      case P24AssetType.raster:
        await precacheImage(
          AssetImage(asset.data.path, package: asset.data.packageName),
          context,
        );
    }
  }

  static Future<void> _precacheSvg(
    BuildContext context,
    P24AssetData data,
  ) async {
    final loader = SvgAssetLoader(data.path, packageName: data.packageName);
    await svg.cache.putIfAbsent(
      loader.cacheKey(null),
      () => loader.loadBytes(null),
    );
  }
}
