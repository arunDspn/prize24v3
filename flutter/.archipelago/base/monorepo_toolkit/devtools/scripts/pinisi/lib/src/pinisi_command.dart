import 'package:args/command_runner.dart';
import 'package:pinisi/src/pinisi_project.dart';
import 'package:pinisi/src/pinisi_sync.dart';
import 'package:pinisi/src/pinisi_try.dart';
import 'package:shared_scripts/shared_scripts.dart';

/// Commands for on-demand feature islands.
///
/// ```bash
/// monorepo_toolkit pinisi sync --flavor production
/// monorepo_toolkit pinisi sync --check
/// monorepo_toolkit pinisi try --flavor development --device emulator-5554
/// ```
class PinisiCommand({CliLogger? logger}) extends Command<int> {
  this {
    final log = logger ?? CliLogger();
    addSubcommand(_SyncCommand(log));
    addSubcommand(_TryCommand(log));
  }

  @override
  String get name => 'pinisi';

  @override
  String get description =>
      'Keep on-demand feature islands built right: sync the Android '
      'deferred-components setup, and try a bundle on a device.';
}

mixin _AppFlavorOptions on Command<int> {
  void addAppFlavor() => argParser
    ..addOption('app', abbr: 'a', help: 'App directory name inside apps/.')
    ..addOption('flavor', abbr: 'f', help: 'Flavor to build.');
}

class _SyncCommand(final CliLogger logger)
    extends Command<int>
    with _AppFlavorOptions {
  this {
    addAppFlavor();
    argParser.addFlag(
      'check',
      negatable: false,
      help: 'Change nothing; exit 1 when the setup is stale (for CI).',
    );
  }

  @override
  String get name => 'sync';

  @override
  String get description =>
      'Build the Play bundle, copy the deferred-components setup '
      'files into android/, refresh the loading-unit golden, and check the '
      'island invariants.';

  @override
  Future<int> run() async {
    try {
      final sync = PinisiSync(
        project: PinisiProject.load(app: argResults!['app'] as String?),
        logger: logger,
      );
      return argResults!['check'] as bool
          ? sync.check()
          : await sync.run(flavor: argResults!['flavor'] as String?);
    } on PinisiException catch (e) {
      logger.error(e.message);
      return 1;
    }
  }
}

class _TryCommand(final CliLogger logger)
    extends Command<int>
    with _AppFlavorOptions {
  this {
    addAppFlavor();
    argParser.addOption(
      'device',
      abbr: 'd',
      help: 'Device id from `adb devices` (default: the only connected one).',
    );
  }

  @override
  String get name => 'try';

  @override
  String get description =>
      'Build the Play bundle and install it on a device with bundletool '
      'local testing.';

  @override
  Future<int> run() async {
    try {
      return await PinisiTry(
        project: PinisiProject.load(app: argResults!['app'] as String?),
        logger: logger,
      ).run(
        flavor: argResults!['flavor'] as String?,
        device: argResults!['device'] as String?,
      );
    } on PinisiException catch (e) {
      logger.error(e.message);
      return 1;
    }
  }
}
