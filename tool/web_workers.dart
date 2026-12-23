// Builds the web apps' workers (ADR 0046, D17): each worker's Dart build,
// dart2js's and dart2wasm's, into build/web_workers/ with dart_worker.js,
// which starts them, and the crypto worker's sodium.js (tool/web_sodium.dart
// builds it), all served beside the page.
//
//   dart run tool/web_workers.dart [--output <folder>] [--worker <name>]…
//                                  [--tests]
//
// With --worker, those named alone (an app's release, the workers its page
// starts), else every web app's.
//
// With --tests, the workers the browser tests start into their packages'
// test/ instead: halkyone_browser's test worker and halkyone_app's crypto
// worker (their READMEs).
import 'dart:io';

import 'package:args/args.dart';
import 'package:path/path.dart' as p;

import 'src/web_workers.dart';

Future<void> main(List<String> arguments) async {
  final options =
      (ArgParser()
            ..addOption('output', defaultsTo: p.join('build', 'web_workers'))
            ..addMultiOption('worker')
            ..addFlag('tests', negatable: false))
          .parse(arguments);
  final builds = options.flag('tests')
      ? testBuilds
      : [
          for (final worker in webWorkersNamed(options.multiOption('worker')))
            (worker: worker, folder: options.option('output')!),
        ];

  final sodium = File(builtSodium);
  for (final (:worker, :folder) in builds) {
    Directory(folder).createSync(recursive: true);
    stdout.writeln('${worker.name}, from ${worker.source}');
    await _run(jsCompile(worker, folder));
    await _run(wasmCompile(worker, folder));
    for (final leftover in leftoversOf(worker)) {
      final file = File(p.join(folder, leftover));
      if (file.existsSync()) {
        file.deleteSync();
      }
    }
    File(workerStart).copySync(p.join(folder, p.basename(workerStart)));
    if (worker == cryptoWorker) {
      if (sodium.existsSync()) {
        sodium.copySync(p.join(folder, 'sodium.js'));
      } else {
        stdout.writeln(
          '  no $builtSodium beside it: run tool/web_sodium.dart first',
        );
      }
    }
    stdout.writeln('✓ $folder: ${worker.name} and dart_worker.js');
  }
}

Future<void> _run(List<String> arguments) async {
  final result = await Process.run(Platform.resolvedExecutable, arguments);
  if (result.exitCode != 0) {
    stderr
      ..writeln('  \$ dart ${arguments.join(' ')}')
      ..write(result.stdout)
      ..write(result.stderr)
      ..writeln('✗ Web workers: dart exited with ${result.exitCode}.');
    exit(1);
  }
}
