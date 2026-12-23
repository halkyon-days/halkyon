// Builds Halkyon's reading companion (Halkyon's ADR 0047, step 2e): the
// app's page from lib/main_companion.dart, with SQLite, sodium.js and the
// workers beside it as the web app has them, the background script, and a
// folder for each browser with its manifest, to load unpacked (Chromium's
// chrome://extensions, Firefox's about:debugging) or pack.
//
//   dart run tool/companion.dart [--server-url <url>] [--output <folder>]
//
// The instance is Halkyon's release's (https://halkyon.li/) unless given;
// a build for a server on this machine takes http://localhost:8080/.
// Chromium's manifest carries the companion's public key, so its ID is the
// same wherever it is loaded from (D11), the Chrome Web Store's later.
import 'dart:io';

import 'package:args/args.dart';
import 'package:path/path.dart' as p;

import 'src/companion.dart';
import 'src/release/apps.dart';
import 'src/release/web_build.dart';

Future<void> main(List<String> arguments) async {
  final halkyon = releasedApps['halkyon']!;
  final options =
      (ArgParser()
            ..addOption('server-url', defaultsTo: halkyon.serverUrl)
            ..addOption('output', defaultsTo: p.join('build', 'companion')))
          .parse(arguments);
  final serverUrl = options.option('server-url')!;
  final output = p.absolute(options.option('output')!);
  final page = p.join(output, 'page');

  for (final tool in ['web_sodium', 'web_sqlite']) {
    await _run('dart', ['run', 'tool/$tool.dart']);
  }
  await _run('dart', [
    'run',
    'tool/web_workers.dart',
    for (final worker in halkyon.web!.workers) '--worker=$worker',
  ]);
  await _run('flutter', [
    'build',
    'web',
    '--release',
    '--wasm',
    '--no-web-resources-cdn',
    '--no-source-maps',
    '--target=lib/main_companion.dart',
    '--dart-define=SERVER_URL=$serverUrl',
    '--output=$page',
  ], workingDirectory: halkyonApp);
  final fonts = File(p.join(page, fontManifestFile));
  fonts.writeAsStringSync(
    fontManifestWithout(fonts.readAsStringSync(), halkyon.web!.fontsLeftOut),
  );
  for (final folder in ['web_workers', 'web_sqlite']) {
    for (final file in Directory(
      p.join('build', folder),
    ).listSync().whereType<File>()) {
      file.copySync(p.join(page, p.basename(file.path)));
    }
  }
  final background = p.join(output, 'background.js');
  await _run('dart', [
    'compile',
    'js',
    '-O2',
    '--no-source-maps',
    '--output=$background',
    p.join(companionPackage, 'web', 'background.dart'),
  ]);
  final folders = assembleCompanion(
    page: page,
    background: background,
    output: output,
    version: companionVersion(
      File(p.join(halkyonApp, 'pubspec.yaml')).readAsStringSync(),
    ),
    instance: Uri.parse(serverUrl),
  );
  for (final MapEntry(key: browser, value: folder) in folders.entries) {
    stdout.writeln('✓ $browser: $folder');
  }
}

Future<void> _run(
  String executable,
  List<String> arguments, {
  String? workingDirectory,
}) async {
  stdout.writeln('\$ $executable ${arguments.join(' ')}');
  final process = await Process.start(
    executable,
    arguments,
    workingDirectory: workingDirectory,
    mode: ProcessStartMode.inheritStdio,
  );
  final code = await process.exitCode;
  if (code != 0) {
    stderr.writeln('$executable failed ($code)');
    exit(code);
  }
}
