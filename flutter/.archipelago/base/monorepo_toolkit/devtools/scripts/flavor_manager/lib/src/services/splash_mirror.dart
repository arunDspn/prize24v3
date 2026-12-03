import 'dart:io';

import 'package:path/path.dart' as path;

/// Makes every flavor launch with the splash flutter_native_splash wrote.
///
/// flutter_flavorizr gives each flavor its own
/// `Runner/<flavor>LaunchScreen.storyboard` (Info.plist's
/// `UILaunchStoryboardName` is `$(ASSET_PREFIX)LaunchScreen`). Those show a
/// 1x1 dummy `<flavor>LaunchImage` on black. flutter_native_splash writes
/// only `Base.lproj/LaunchScreen.storyboard`, `LaunchImage` and
/// `LaunchBackground`, so a flavored build never shows the splash.
///
/// Copies the native splash storyboard over each flavor's and removes the
/// dummy image sets. Returns the flavors changed; does nothing when the app
/// has no iOS splash storyboard.
List<String> mirrorSplashIntoFlavors(String appPath, Iterable<String> flavors) {
  final runner = path.join(appPath, 'ios', 'Runner');
  final splash = File(
    path.join(runner, 'Base.lproj', 'LaunchScreen.storyboard'),
  );
  if (!splash.existsSync()) return const [];

  final changed = <String>[];
  for (final flavor in flavors) {
    final storyboard = File(
      path.join(runner, '${flavor}LaunchScreen.storyboard'),
    );
    if (!storyboard.existsSync()) continue;
    splash.copySync(storyboard.path);
    final dummy = Directory(
      path.join(runner, 'Assets.xcassets', '${flavor}LaunchImage.imageset'),
    );
    if (dummy.existsSync()) dummy.deleteSync(recursive: true);
    changed.add(flavor);
  }
  return changed;
}
