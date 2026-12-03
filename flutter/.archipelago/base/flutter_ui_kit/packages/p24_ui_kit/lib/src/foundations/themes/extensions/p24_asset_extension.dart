import 'package:asset_core/asset_core.dart';
import 'package:equatable/equatable.dart';
import 'package:material_ui/material_ui.dart';

/// Asset theme extension for the design system.
///
/// Provides access to all asset collections organized by category:
/// - [icons] - Icon asset collections
/// - [logos] - Logo assets
/// - [animations] - Animation assets
///
/// Access via `context.assets`:
/// ```dart
/// // Get specific icon
/// final icon = context.assets.icons.all.first;
///
/// // Iterate over all icons
/// for (final icon in context.assets.icons.all) { ... }
/// ```
@immutable
class const P24AssetExtension({
  /// Icon asset collections.
  required final P24IconsCollection icons,

  /// Logo assets.
  required final P24LogosCollection logos,

  /// Animation assets.
  required final P24AnimationsCollection animations,
}) extends ThemeExtension<P24AssetExtension> {
  /// Creates a [P24AssetExtension].
  this;

  /// Default instance with all asset collections.
  factory instance() => const P24AssetExtension(
    icons: P24IconsCollection(),
    logos: P24LogosCollection(),
    animations: P24AnimationsCollection(),
  );

  @override
  ThemeExtension<P24AssetExtension> copyWith({
    P24IconsCollection? icons,
    P24LogosCollection? logos,
    P24AnimationsCollection? animations,
  }) => P24AssetExtension(
    icons: icons ?? this.icons,
    logos: logos ?? this.logos,
    animations: animations ?? this.animations,
  );

  @override
  ThemeExtension<P24AssetExtension> lerp(
    covariant ThemeExtension<P24AssetExtension>? other,
    double t,
  ) {
    if (other is! P24AssetExtension) return this;
    return t < 0.5 ? this : other;
  }
}

/// Collection of all icon categories.
///
/// Override [all] to provide your generated icon assets.
///
/// Access all icons:
/// ```dart
/// final allIcons = context.assets.icons.all;
/// ```
@immutable
class const P24IconsCollection() extends Equatable {
  /// Creates a [P24IconsCollection].
  this;

  /// All icons flattened into a single list.
  ///
  /// Override this getter to return your generated icon enum values.
  List<P24Asset> get all => const [];

  @override
  List<Object?> get props => [all];
}

/// Collection of logo assets.
///
/// Override [all] to provide your generated logo assets.
///
/// Access individual logos:
/// ```dart
/// final logo = context.assets.logos.all.first;
/// ```
@immutable
class const P24LogosCollection() extends Equatable {
  /// Creates a [P24LogosCollection].
  this;

  /// All logo assets.
  ///
  /// Override this getter to return your generated logo enum values.
  List<P24Asset> get all => const [];

  @override
  List<Object?> get props => [all];
}

/// Collection of animation assets.
///
/// Override [all] to provide your generated animation assets.
///
/// Access individual animations:
/// ```dart
/// final anim = context.assets.animations.all.first;
/// ```
@immutable
class const P24AnimationsCollection() extends Equatable {
  /// Creates a [P24AnimationsCollection].
  this;

  /// All animation assets.
  ///
  /// Override this getter to return your generated animation enum values.
  List<P24Asset> get all => const [];

  @override
  List<Object?> get props => [all];
}
