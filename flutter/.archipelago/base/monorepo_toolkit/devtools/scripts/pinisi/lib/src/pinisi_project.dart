import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:shared_scripts/shared_scripts.dart';
import 'package:yaml/yaml.dart';

/// A user-facing failure; the command prints [message] and exits non-zero.
class const PinisiException(final String message) implements Exception {
  @override
  String toString() => message;
}

/// One `flutter: deferred-components:` entry of the app pubspec.
class const PinisiComponent({
  /// The Android module name and the Pinisi component name.
  required final String name,

  /// The `package:` URIs the component lists (the entry library).
  required final List<String> libraries,
}) {
  /// Packages the component's libraries live in (the island impl packages).
  Set<String> get packages => {
    for (final uri in libraries)
      if (uri.startsWith('package:')) uri.substring(8).split('/').first,
  };
}

/// The app that declares deferred components, and what surrounds it.
class PinisiProject({
  required final String root,
  required final String appDir,
  required final List<PinisiComponent> components,

  /// Flavor names from `flavorizr.yaml`; empty when the app has none.
  required final List<String> flavors,
}) {
  /// Finds the workspace root from [from] (default: the current directory)
  /// and the app under `apps/` ([app], or the only one with components).
  // ignore: unnecessary_type_name_in_constructor, a primary-constructor class needs the full name here
  factory PinisiProject.load({String? from, String? app}) {
    final root = MonorepoFinder.findRoot(from: from);
    if (root == null) {
      throw const PinisiException(
        'Not inside a Dart workspace (no pubspec.yaml with a workspace: key).',
      );
    }
    final appsDir = Directory(p.join(root, 'apps'));
    final candidates = [
      if (app != null)
        Directory(p.join(appsDir.path, app))
      else if (appsDir.existsSync())
        ...appsDir.listSync().whereType<Directory>(),
    ].where((d) => File(p.join(d.path, 'pubspec.yaml')).existsSync()).toList();

    if (app != null && candidates.isEmpty) {
      throw PinisiException('No app "$app" under ${appsDir.path}.');
    }
    final withComponents = [
      for (final dir in candidates)
        if (_readComponents(dir.path).isNotEmpty) dir.path,
    ];
    if (withComponents.isEmpty) {
      throw const PinisiException(
        'No app declares `flutter: deferred-components:` in its pubspec.yaml. '
        'Mark an island on demand first.',
      );
    }
    if (withComponents.length > 1) {
      throw PinisiException(
        'More than one app declares deferred components '
        '(${withComponents.map(p.basename).join(', ')}). Pass --app.',
      );
    }
    final appDir = withComponents.single;
    return PinisiProject(
      root: root,
      appDir: appDir,
      components: _readComponents(appDir),
      flavors: _readFlavors(appDir),
    );
  }

  String get androidDir => p.join(appDir, 'android');

  String get goldenFile =>
      p.join(appDir, 'deferred_components_loading_units.yaml');

  /// Where Flutter's validator writes the files it wants copied into android/.
  String get setupDir =>
      p.join(appDir, 'build', 'android_deferred_components_setup_files');

  /// `flutter build appbundle` as the Play release build runs it.
  List<String> buildArguments(String? flavor) => [
    'build',
    'appbundle',
    '--release',
    if (flavor != null) ...['--flavor', flavor],
    '--dart-define=PINISI_MODE=play',
  ];

  String aabPath(String? flavor) {
    final dir = flavor == null ? 'release' : '${flavor}Release';
    final file = flavor == null ? 'app-release.aab' : 'app-$flavor-release.aab';
    return p.join(appDir, 'build', 'app', 'outputs', 'bundle', dir, file);
  }

  /// Returns [flavor], or throws when the app has flavors and it is missing
  /// or unknown.
  String? requireFlavor(String? flavor) {
    if (flavors.isEmpty) return null;
    if (flavor == null || !flavors.contains(flavor)) {
      throw PinisiException(
        'Pass --flavor <${flavors.join('|')}>; this app builds per flavor.',
      );
    }
    return flavor;
  }

  static List<PinisiComponent> _readComponents(String appDir) {
    final yaml = loadYaml(
      File(p.join(appDir, 'pubspec.yaml')).readAsStringSync(),
    );
    final flutter = yaml is YamlMap ? yaml['flutter'] : null;
    final entries = flutter is YamlMap ? flutter['deferred-components'] : null;
    if (entries is! YamlList) return const [];
    return [
      for (final entry in entries)
        if (entry is YamlMap && entry['name'] is String)
          PinisiComponent(
            name: entry['name'] as String,
            libraries: [
              if (entry['libraries'] is YamlList)
                for (final lib in entry['libraries'] as YamlList) '$lib',
            ],
          ),
    ];
  }

  static List<String> _readFlavors(String appDir) {
    final file = File(p.join(appDir, 'flavorizr.yaml'));
    if (!file.existsSync()) return const [];
    final yaml = loadYaml(file.readAsStringSync());
    final flavors = yaml is YamlMap ? yaml['flavors'] : null;
    return flavors is YamlMap ? [for (final k in flavors.keys) '$k'] : const [];
  }
}
