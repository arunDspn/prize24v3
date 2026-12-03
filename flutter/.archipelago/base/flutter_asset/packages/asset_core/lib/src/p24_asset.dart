import 'package:asset_core/src/p24_asset_data.dart';

/// Base interface for all type-safe asset enums.
abstract interface class P24Asset() {
  /// Returns the metadata for this asset.
  P24AssetData get data;

  /// Default semantic label for screen readers.
  String get defaultSemanticLabel;
}
