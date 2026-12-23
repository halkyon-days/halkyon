// Builds an app's release in GitHub's release workflow (ADR 0086, D12, D14),
// from the checkout of its release commit: never on a laptop, where the
// release tool (tool/release.dart) starts the workflow, checks what it built,
// signs and publishes it.
//
//   dart run tool/release_build.dart <app> --out <folder> [--no-push]
//     the APK without a key, the web app, the images (pushed unless
//     --no-push), the kit and the editors' extension, with build.json
//   dart run tool/release_build.dart <app> --snap --out <folder>
//     the snap, on this machine (snapcraft --destructive-mode, as root)
import 'dart:io';

import 'package:args/args.dart';

import 'src/release/apps.dart';
import 'src/release/builder.dart';
import 'src/release/failure.dart';

Future<void> main(List<String> arguments) async {
  final parser = ArgParser()
    ..addOption('out', help: 'The folder to build into, made empty first.')
    ..addFlag('snap', negatable: false, help: 'Build the snap alone.')
    ..addFlag(
      'push',
      defaultsTo: true,
      help: 'Push the images (--no-push: a trial, building them alone).',
    )
    ..addFlag('help', abbr: 'h', negatable: false);
  final usage =
      'Usage: dart run tool/release_build.dart <app> --out <folder> '
      '[--snap] [--no-push]\n'
      'Apps: ${releasedApps.keys.join(', ')}\n${parser.usage}';
  final ArgResults options;
  try {
    options = parser.parse(arguments);
  } on FormatException catch (error) {
    stderr.writeln('✗ ${error.message}\n$usage');
    exit(64);
  }
  final app = releasedApps[options.rest.singleOrNull];
  final out = options.option('out');
  if (options.flag('help') || app == null || out == null) {
    (options.flag('help') ? stdout : stderr).writeln(usage);
    exit(options.flag('help') ? 0 : 64);
  }
  final top = await Process.run('git', ['rev-parse', '--show-toplevel']);
  if (top.exitCode != 0) {
    stderr.writeln('✗ Not in the repository.');
    exit(1);
  }
  final builder = ReleaseBuilder(
    app: app,
    root: Directory('${top.stdout}'.trim()),
    out: Directory(out).absolute,
    push: options.flag('push'),
  );
  try {
    if (options.flag('snap')) {
      await builder.runSnap();
    } else {
      await builder.run();
    }
  } on ReleaseFailure catch (failure) {
    stderr.writeln('✗ $failure');
    exit(1);
  }
}
