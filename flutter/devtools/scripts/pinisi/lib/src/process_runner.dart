import 'dart:convert';
import 'dart:io';

/// Runs [executable] and returns its result.
///
/// Throws a [ProcessException] when the executable is not installed. Tests
/// inject a fake, so no command here ever needs Gradle, adb or bundletool to
/// be present.
typedef ProcessRunner = Future<ProcessResult> Function(
  String executable,
  List<String> arguments, {
  String? workingDirectory,
  bool quiet,
});

/// The real [ProcessRunner]: echoes output as it arrives (a release build
/// takes minutes) unless [quiet], and also collects it.
Future<ProcessResult> runStreaming(
  String executable,
  List<String> arguments, {
  String? workingDirectory,
  bool quiet = false,
}) async {
  final process = await Process.start(
    executable,
    arguments,
    workingDirectory: workingDirectory,
    runInShell: Platform.isWindows,
  );
  final out = StringBuffer();
  final err = StringBuffer();
  Future<void> drain(Stream<List<int>> stream, StringBuffer into, IOSink to) =>
      stream.transform(utf8.decoder).forEach((chunk) {
        into.write(chunk);
        if (!quiet) to.write(chunk);
      });
  final drains = [
    drain(process.stdout, out, stdout),
    drain(process.stderr, err, stderr),
  ];
  final code = await process.exitCode;
  await Future.wait(drains);
  return ProcessResult(process.pid, code, '$out', '$err');
}
