import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:pinisi/src/pinisi_project.dart';
import 'package:pinisi/src/process_runner.dart';
import 'package:shared_scripts/shared_scripts.dart';

/// `pinisi try`: builds the Play bundle and installs it on a device through
/// bundletool's local testing mode, which fakes the Play download of every
/// on-demand module.
class PinisiTry({
  required final PinisiProject project,
  required final CliLogger logger,
  final ProcessRunner runner = runStreaming,
}) {
  Future<int> run({String? flavor, String? device}) async {
    final String? selected;
    try {
      selected = project.requireFlavor(flavor);
    } on PinisiException catch (e) {
      logger.error(e.message);
      return 1;
    }

    // An adb serial or host:port; nothing bundletool could read as a flag.
    if (device != null &&
        !RegExp(r'^[A-Za-z0-9][A-Za-z0-9._:-]*$').hasMatch(device)) {
      logger.error(
        'Invalid --device "$device": use an id from `adb devices` '
        '(letters, digits, ".", "_", ":" and "-", not starting with "-").',
      );
      return 1;
    }

    // Check the tools before a build that takes minutes.
    final hints = {
      'bundletool':
          'Install it (`brew install bundletool`, or the jar wrapper from '
          'https://developer.android.com/tools/bundletool) and put it on PATH.',
      'adb': 'Install the Android platform-tools and put `adb` on PATH.',
    };
    for (final tool in hints.keys) {
      final ok = await _succeeds(tool, ['version']);
      if (!ok) {
        logger.error('`$tool` was not found or does not run. ${hints[tool]}');
        return 1;
      }
    }

    logger.progress('flutter build appbundle (PINISI_MODE=play)');
    if (!await _succeeds(
      'flutter',
      project.buildArguments(selected),
      cwd: project.appDir,
      quiet: false,
    )) {
      logger.error(
        'The bundle build failed. Run `pinisi sync` if the '
        'deferred-components setup is stale.',
      );
      return 1;
    }

    final aab = project.aabPath(selected);
    if (!File(aab).existsSync()) {
      logger.error('Expected a bundle at $aab after the build.');
      return 1;
    }

    final apks = p.join(project.appDir, 'build', 'pinisi', 'app.apks');
    Directory(p.dirname(apks)).createSync(recursive: true);
    final deviceArgs = [
      if (device != null) ...['--device-id', device],
    ];

    logger.progress('bundletool build-apks --local-testing');
    if (!await _succeeds('bundletool', [
      'build-apks',
      '--local-testing',
      '--bundle',
      aab,
      '--output',
      apks,
      '--overwrite',
      '--connected-device',
      ...deviceArgs,
    ], quiet: false)) {
      logger.error('bundletool could not build the APK set.');
      return 1;
    }

    logger.progress('bundletool install-apks');
    if (!await _succeeds('bundletool', [
      'install-apks',
      '--apks',
      apks,
      ...deviceArgs,
    ], quiet: false)) {
      logger.error('bundletool could not install on the device.');
      return 1;
    }

    logger.success(
      'Installed ${p.relative(aab, from: project.root)} on '
      '${device ?? 'the connected device'}: base plus on-demand '
      '${project.components.map((c) => c.name).join(', ')} '
      '(local testing, no Play Store).',
    );
    logger.info(
      'Next, by hand: 1) open the app and enter an on-demand island; '
      '2) open it again offline; 3) cancel the install and retry; '
      '4) try with low storage; 5) uninstall and reinstall. '
      'For the real Play path (dialogs, network errors) use internal app '
      'sharing or the internal testing track.',
    );
    return 0;
  }

  Future<bool> _succeeds(
    String exe,
    List<String> args, {
    String? cwd,
    bool quiet = true,
  }) async {
    try {
      final r = await runner(exe, args, workingDirectory: cwd, quiet: quiet);
      return r.exitCode == 0;
    } on ProcessException {
      return false;
    }
  }
}
