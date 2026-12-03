import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:pinisi/src/pinisi_project.dart';
import 'package:pinisi/src/process_runner.dart';
import 'package:shared_scripts/shared_scripts.dart';
import 'package:yaml/yaml.dart';

const _mappingKey =
    'io.flutter.embedding.engine.deferredcomponents.DeferredComponentManager.loadingUnitMapping';

/// One thing out of step with the deferred-components declaration.
///
/// [fix] set: `sync` repairs it. [fix] null and [awaitsBuild]: the file comes
/// from Flutter's validator, which has not run yet. Both null: a person has
/// to change something.
class const Finding(
  final String message, {
  final void Function()? fix,
  final bool awaitsBuild = false,
}) {
  bool get isManual => fix == null && !awaitsBuild;
}

/// Reads the project and reports every [Finding]. [useSetupFiles] reads Flutter's
/// validator output, when a build has produced it.
List<Finding> inspect(PinisiProject project, {bool useSetupFiles = false}) {
  final setup = useSetupFiles && Directory(project.setupDir).existsSync()
      ? project.setupDir
      : null;
  return [
    ..._eagerImports(project),
    ..._flavorParity(project),
    ..._moduleShape(project),
    ..._wiring(project, setup),
  ];
}

// --- invariants -------------------------------------------------------------

const _skipDirs = {
  '.dart_tool',
  'build',
  'node_modules',
  'ios',
  'android',
  'test',
  'integration_test',
  'example',
};

Iterable<File> _dartFiles(Directory dir, Set<String> skipPaths) sync* {
  for (final entity in dir.listSync(followLinks: false)) {
    final name = p.basename(entity.path);
    if (entity is Directory) {
      if (name.startsWith('.') ||
          _skipDirs.contains(name) ||
          skipPaths.contains(entity.path)) {
        continue;
      }
      yield* _dartFiles(entity, skipPaths);
    } else if (entity is File && name.endsWith('.dart')) {
      yield entity;
    }
  }
}

/// No code outside an island's own package may import its impl eagerly.
List<Finding> _eagerImports(PinisiProject project) {
  final impls = {for (final c in project.components) ...c.packages};
  if (impls.isEmpty) return const [];
  final implDirs = <String>{};
  void findPackages(Directory dir) {
    for (final entity in dir.listSync(followLinks: false)) {
      final name = p.basename(entity.path);
      if (entity is! Directory ||
          name.startsWith('.') ||
          _skipDirs.contains(name)) {
        continue;
      }
      final pubspec = File(p.join(entity.path, 'pubspec.yaml'));
      if (pubspec.existsSync()) {
        final match = RegExp(
          r'^name:\s*(\S+)',
          multiLine: true,
        ).firstMatch(pubspec.readAsStringSync());
        if (match != null && impls.contains(match.group(1))) {
          implDirs.add(entity.path);
          continue;
        }
      }
      findPackages(entity);
    }
  }

  findPackages(Directory(project.root));

  final pattern = RegExp(
    '''^\\s*(import|export)\\s+['"]package:(${impls.join('|')})/[^'"]+['"]([^;]*);''',
    multiLine: true,
  );
  final findings = <Finding>[];
  for (final file in _dartFiles(Directory(project.root), implDirs)) {
    final text = file.readAsStringSync();
    for (final m in pattern.allMatches(text)) {
      final deferred =
          m.group(1) == 'import' &&
          RegExp(r'\bdeferred\s+as\b').hasMatch(m.group(3)!);
      if (deferred) continue;
      final line = '\n'.allMatches(text.substring(0, m.start)).length + 1;
      findings.add(
        Finding(
          '${p.relative(file.path, from: project.root)}:$line ${m.group(1)}s '
          'package:${m.group(2)} eagerly. Import an on-demand island only as '
          '`deferred as`, from its proxy registration.',
        ),
      );
    }
  }
  return findings;
}

File? _gradleFile(String dir, String stem) {
  for (final ext in const ['.kts', '']) {
    final file = File(p.join(dir, '$stem.gradle$ext'));
    if (file.existsSync()) return file;
  }
  return null;
}

/// Gradle text without `//` and `/* */` comments, so a commented-out line
/// never satisfies a check.
String _code(File file) => file
    .readAsStringSync()
    .replaceAll(RegExp(r'/\*[\s\S]*?\*/'), '')
    .replaceAll(RegExp(r'//[^\n]*'), '');

/// The text between the braces that follow `productFlavors`, or null.
String? _flavorsBlock(String text) {
  final start = text.indexOf('productFlavors');
  if (start < 0) return null;
  final open = text.indexOf('{', start);
  if (open < 0) return null;
  var depth = 0;
  for (var i = open; i < text.length; i++) {
    if (text[i] == '{') depth++;
    if (text[i] == '}' && --depth == 0) return text.substring(open + 1, i);
  }
  return null;
}

final _dimensionAssignment = RegExp(r'\bdimension\s*=');

/// Every module must repeat the app's flavor dimension and flavors (or read
/// them from :app), and set the app's minSdk. A missing dimension makes
/// Gradle fail to resolve :app; a flavor name must sit inside the
/// productFlavors block, not anywhere in the script.
List<Finding> _flavorParity(PinisiProject project) {
  if (project.flavors.isEmpty) return const [];
  final findings = <Finding>[];
  for (final c in project.components) {
    final script = _gradleFile(p.join(project.androidDir, c.name), 'build');
    if (script == null) continue;
    final text = _code(script);
    final label = p.relative(script.path, from: project.root);
    final hasDimensions = text.contains('flavorDimensions');
    final derived =
        RegExp(r"""project\(\s*["']:app["']\s*\)""").hasMatch(text) &&
        text.contains('productFlavors');
    if (derived) {
      if (!hasDimensions || !_dimensionAssignment.hasMatch(text)) {
        findings.add(
          Finding(
            '$label reads the flavors from :app but not their dimension. '
            'Add `flavorDimensions += app.flavorDimensions` and set '
            '`dimension` on each flavor.',
          ),
        );
      }
    } else {
      final block = _flavorsBlock(text) ?? '';
      final missing = [
        for (final f in project.flavors)
          if (!RegExp('["\']$f["\']|\\b$f\\s*\\{').hasMatch(block)) f,
      ];
      if (missing.isNotEmpty) {
        findings.add(
          Finding(
            '$label lacks flavor(s) ${missing.join(', ')} that the app '
            'declares in flavorizr.yaml, inside productFlavors. Read the '
            'flavors from :app, or declare each one in the module.',
          ),
        );
      } else if (!hasDimensions || !_dimensionAssignment.hasMatch(block)) {
        findings.add(
          Finding(
            "$label declares the flavors without the app's flavorDimensions "
            'and a `dimension` on each, so :app cannot be resolved.',
          ),
        );
      }
    }
    if (!text.contains('minSdk')) {
      findings.add(
        Finding(
          "$label sets no minSdk. It must equal the app's, or bundling "
          'fails.',
        ),
      );
    }
  }
  return findings;
}

/// A module holds only Dart code: no dex (hasCode=false), and the Flutter
/// tool's deferred_libs output as a jniLibs source, or the bundle builds
/// without any Dart code in the module.
List<Finding> _moduleShape(PinisiProject project) {
  final findings = <Finding>[];
  for (final c in project.components) {
    final module = p.join(project.androidDir, c.name);
    final manifest = File(p.join(module, 'src', 'main', 'AndroidManifest.xml'));
    if (manifest.existsSync() &&
        !RegExp(r'android:hasCode\s*=\s*"false"')
            .hasMatch(manifest.readAsStringSync())) {
      findings.add(
        Finding(
          '${p.relative(manifest.path, from: project.root)} must set '
          '<application android:hasCode="false"/>.',
        ),
      );
    }
    final script = _gradleFile(module, 'build');
    if (script != null) {
      final text = _code(script);
      if (!text.contains('deferred_libs') || !text.contains('jniLibs')) {
        findings.add(
          Finding(
            '${p.relative(script.path, from: project.root)} does not add the '
            "Flutter tool's deferred_libs output as a jniLibs source, so the "
            'module would hold no Dart code.',
          ),
        );
      }
    }
  }
  return findings;
}

// --- wiring -----------------------------------------------------------------

List<Finding> _wiring(PinisiProject project, String? setup) {
  final findings = <Finding>[];
  final android = project.androidDir;
  final settings = _gradleFile(android, 'settings');
  final appScript = _gradleFile(p.join(android, 'app'), 'build');
  final manifestFile = File(
    p.join(android, 'app', 'src', 'main', 'AndroidManifest.xml'),
  );
  final stringsFile = File(
    p.join(android, 'app', 'src', 'main', 'res', 'values', 'strings.xml'),
  );

  for (final c in project.components) {
    final name = c.name;
    final module = p.join(android, name);

    // Module files: copied from the validator output when missing.
    final moduleFiles = {
      _gradleFile(module, 'build')?.path ?? p.join(module, 'build.gradle'): [
        'build.gradle',
        'build.gradle.kts',
      ],
      p.join(module, 'src', 'main', 'AndroidManifest.xml'): [
        'src/main/AndroidManifest.xml',
      ],
    };
    moduleFiles.forEach((target, sources) {
      if (File(target).existsSync()) return;
      final source = setup == null
          ? null
          : sources
                .map((s) => File(p.join(setup, name, s)))
                .where((f) => f.existsSync())
                .firstOrNull;
      final relative = p.relative(target, from: project.root);
      findings.add(
        source == null
            ? Finding('$relative is missing.', awaitsBuild: true)
            : Finding(
                '$relative is missing.',
                fix: () {
                  Directory(p.dirname(target)).createSync(recursive: true);
                  source.copySync(target);
                },
              ),
      );
    });

    // Module title string.
    final stringsText = stringsFile.existsSync()
        ? stringsFile.readAsStringSync()
        : '';
    if (!RegExp('name="${name}Name"').hasMatch(stringsText)) {
      findings.add(
        Finding(
          'strings.xml has no ${name}Name entry.',
          fix: () => _addString(stringsFile, name),
        ),
      );
    }

    // Gradle includes.
    if (settings == null) {
      findings.add(const Finding('android/settings.gradle(.kts) is missing.'));
    } else if (!RegExp('''include[^\\n]*["']:$name["']''')
        .hasMatch(_code(settings))) {
      findings.add(
        Finding(
          'settings.gradle does not include :$name.',
          fix: () => settings.writeAsStringSync(
            '${settings.readAsStringSync().trimRight()}\n'
            '${settings.path.endsWith('.kts') ? 'include(":$name")' : "include ':$name'"}\n',
          ),
        ),
      );
    }
    if (appScript == null ||
        !RegExp('''dynamicFeatures[^)]*["']:$name["']''')
            .hasMatch(_code(appScript))) {
      findings.add(
        Finding(
          'app/build.gradle does not list :$name in dynamicFeatures. Add '
          '`dynamicFeatures += setOf(":$name")` to the android block.',
        ),
      );
    }
  }

  // Golden and the loading-unit mapping derived from it.
  final setupGolden = setup == null
      ? null
      : File(p.join(setup, 'deferred_components_loading_units.yaml'));
  final golden = File(project.goldenFile);
  if (setupGolden != null && setupGolden.existsSync()) {
    if (!golden.existsSync() ||
        golden.readAsStringSync() != setupGolden.readAsStringSync()) {
      findings.add(
        Finding(
          'deferred_components_loading_units.yaml is out of date.',
          fix: () => setupGolden.copySync(project.goldenFile),
        ),
      );
    }
  } else if (!golden.existsSync()) {
    findings.add(
      const Finding(
        'deferred_components_loading_units.yaml is missing.',
        awaitsBuild: true,
      ),
    );
  }

  final source = setupGolden != null && setupGolden.existsSync()
      ? setupGolden
      : golden;
  if (source.existsSync()) {
    final expected = _expectedMapping(project, source);
    if (!manifestFile.existsSync()) {
      findings.add(const Finding('app AndroidManifest.xml is missing.'));
    } else {
      final current = _readMapping(manifestFile.readAsStringSync());
      if (!_sameMapping(current, expected)) {
        findings.add(
          Finding(
            'The base manifest loadingUnitMapping is stale '
            '(want ${_mappingValue(expected)}).',
            fix: () => _writeMapping(manifestFile, expected),
          ),
        );
      }
    }
  }
  return findings;
}

/// `id -> component` (empty string for a unit that stays in the base install).
Map<int, String> _expectedMapping(PinisiProject project, File golden) {
  final yaml = loadYaml(golden.readAsStringSync());
  final units = yaml is YamlMap ? yaml['loading-units'] : null;
  final mapping = <int, String>{};
  if (units is YamlList) {
    for (final unit in units) {
      if (unit is! YamlMap || unit['id'] is! int) continue;
      final libs = [
        if (unit['libraries'] is YamlList)
          for (final lib in unit['libraries'] as YamlList) '$lib',
      ];
      final owner = project.components
          .where((c) => c.libraries.any(libs.contains))
          .map((c) => c.name)
          .firstOrNull;
      mapping[unit['id'] as int] = owner ?? '';
    }
  }
  return mapping;
}

/// Components first (by id), then the rest, as Flutter writes it.
String _mappingValue(Map<int, String> mapping) {
  final ids = mapping.keys.toList()..sort();
  return [
    for (final id in ids.where((i) => mapping[i]!.isNotEmpty))
      '$id:${mapping[id]}',
    for (final id in ids.where((i) => mapping[i]!.isEmpty)) '$id:',
  ].join(',');
}

final _mappingPattern = RegExp(
  '(<meta-data\\s+android:name="${RegExp.escape(_mappingKey)}"\\s+android:value=")([^"]*)(")',
);

Map<int, String>? _readMapping(String manifest) {
  final match = _mappingPattern.firstMatch(manifest);
  if (match == null) return null;
  return {
    for (final part in match.group(2)!.split(',').where((s) => s.isNotEmpty))
      int.parse(part.split(':').first): part.split(':').last,
  };
}

bool _sameMapping(Map<int, String>? a, Map<int, String> b) =>
    a != null &&
    a.length == b.length &&
    b.entries.every((e) => a[e.key] == e.value);

void _writeMapping(File manifest, Map<int, String> mapping) {
  final text = manifest.readAsStringSync();
  final value = _mappingValue(mapping);
  manifest.writeAsStringSync(
    _mappingPattern.hasMatch(text)
        ? text.replaceFirstMapped(
            _mappingPattern,
            (m) => '${m.group(1)}$value${m.group(3)}',
          )
        : text.replaceFirst(
            '</application>',
            '    <meta-data\n'
                '        android:name="$_mappingKey"\n'
                '        android:value="$value" />\n'
                '    </application>',
          ),
  );
}

void _addString(File strings, String component) {
  final entry = '    <string name="${component}Name">$component</string>\n';
  if (!strings.existsSync()) {
    strings.parent.createSync(recursive: true);
    strings.writeAsStringSync(
      '<?xml version="1.0" encoding="utf-8"?>\n<resources>\n$entry</resources>\n',
    );
    return;
  }
  strings.writeAsStringSync(
    strings.readAsStringSync().replaceFirst(
      '</resources>',
      '$entry</resources>',
    ),
  );
}

// --- command ----------------------------------------------------------------

/// `pinisi sync`: keeps the Android side of the deferred components in step
/// with the pubspec, using Flutter's own validator as the source of truth.
class PinisiSync({
  required final PinisiProject project,
  required final CliLogger logger,
  final ProcessRunner runner = runStreaming,
}) {
  static const _maxRounds = 4;

  /// Reports what is out of step and changes nothing; 1 when anything is.
  /// It needs no build, so CI can run it on every change. The release build's
  /// validator stays the authority on the loading-unit golden.
  int check() {
    final findings = inspect(project);
    if (findings.isEmpty) {
      logger.success('Deferred components are in sync.');
      return 0;
    }
    logger.error('Deferred components are out of step:');
    for (final f in findings) {
      logger.error('  - ${f.message}');
    }
    logger.info('Run `monorepo_toolkit pinisi sync --flavor <flavor>`.');
    return 1;
  }

  Future<int> run({String? flavor}) async {
    final String? selected;
    try {
      selected = project.requireFlavor(flavor);
    } on PinisiException catch (e) {
      logger.error(e.message);
      return 1;
    }

    final setup = Directory(project.setupDir);
    if (setup.existsSync()) setup.deleteSync(recursive: true);

    for (var round = 1; round <= _maxRounds; round++) {
      final findings = inspect(project, useSetupFiles: true);
      final manual = findings.where((f) => f.isManual).toList();
      if (manual.isNotEmpty) return _fail(manual, 'Fix these by hand:');
      final fixes = findings.where((f) => f.fix != null).toList();
      for (final f in fixes) {
        logger.progress('Fixing: ${f.message}');
        f.fix!();
      }

      logger.progress('flutter build appbundle (round $round)');
      final result = await _run('flutter', project.buildArguments(selected));
      if (result == null) return 1;
      if (result.exitCode == 0) {
        final left = inspect(project);
        if (left.isNotEmpty) {
          return _fail(
            left,
            'The build passed but these are still out of step:',
          );
        }
        return await _checkBundle(selected) ? 0 : 1;
      }
      if (round > 1 && fixes.isEmpty) {
        logger.error(
          'The build fails and sync has nothing left to fix:\n'
          '${_tail(result)}',
        );
        return 1;
      }
    }
    logger.error('The build still fails after $_maxRounds rounds.');
    return 1;
  }

  int _fail(List<Finding> findings, String title) {
    logger.error(title);
    for (final f in findings) {
      logger.error('  - ${f.message}');
    }
    return 1;
  }

  Future<ProcessResult?> _run(String exe, List<String> args) async {
    try {
      return await runner(exe, args, workingDirectory: project.appDir);
    } on ProcessException catch (e) {
      logger.error('Could not run `$exe`: ${e.message}. Is it on PATH?');
      return null;
    }
  }

  /// A passing build can still ship a module without its Dart code, so open
  /// the bundle and look for the loading-unit library in every component.
  Future<bool> _checkBundle(String? flavor) async {
    final aab = project.aabPath(flavor);
    if (!File(aab).existsSync()) {
      logger.error('Expected a bundle at $aab after the build.');
      return false;
    }
    final listing = await _run('unzip', ['-Z1', aab]);
    if (listing == null) return false;
    final entries = '${listing.stdout}'.split('\n');
    final empty = [
      for (final c in project.components)
        if (!entries.any(
          (e) => RegExp(
            '^${RegExp.escape(c.name)}/lib/[^/]+/libapp\\.so-\\d+\\.part\\.so\$',
          ).hasMatch(e.trim()),
        ))
          c.name,
    ];
    if (empty.isNotEmpty) {
      logger.error(
        'The bundle builds but ${empty.join(', ')} holds no Dart code '
        '(<module>/lib/<abi>/libapp.so-<N>.part.so). The module must take '
        "the Flutter tool's deferred_libs output as a jniLibs source keyed "
        'by build type.',
      );
      return false;
    }
    logger.success(
      'In sync. ${project.components.length} component(s) carry their '
      'Dart code: ${project.components.map((c) => c.name).join(', ')}.',
    );
    return true;
  }

  String _tail(ProcessResult r) {
    final lines = '${r.stdout}\n${r.stderr}'.trim().split('\n');
    return lines.skip(lines.length > 20 ? lines.length - 20 : 0).join('\n');
  }
}
