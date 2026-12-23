import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:test/test.dart';

import '../tool/src/web_workers.dart';

/// The web apps' workers, built by tool/web_workers.dart (ADR 0046, D17).
void main() {
  final workers = [...webWorkers, testWorker];

  test('the tests build each worker into a test/ of its own package', () {
    for (final (:worker, :folder) in testBuilds) {
      expect(p.isWithin(p.dirname(folder), worker.source), isTrue);
      expect(p.basename(folder), 'test');
    }
  });

  test('each worker is built from a source that is there', () {
    for (final worker in workers) {
      expect(File(worker.source).existsSync(), isTrue, reason: worker.name);
    }
    expect(File(workerStart).existsSync(), isTrue);
  });

  test('each name is one dart_worker.js starts', () {
    // The names dart_worker.js takes: a build beside it, nothing else.
    final names = RegExp(r'^[a-z][a-z0-9_]*$');
    for (final worker in workers) {
      expect(worker.name, matches(names));
    }
    expect(
      File(workerStart).readAsStringSync(),
      contains(r'/^[a-z][a-z0-9_]*$/'),
    );
  });

  test('no build is served with the paths of the machine that built it', () {
    for (final worker in workers) {
      expect(jsCompile(worker, 'out'), contains('--no-source-maps'));
      expect(wasmCompile(worker, 'out'), contains('--no-source-maps'));
      expect(leftoversOf(worker), contains('${worker.name}.dart.js.deps'));
    }
  });

  test('an app builds the workers it names, every one without', () {
    expect(webWorkersNamed(const []), webWorkers);
    expect(webWorkersNamed(const ['crypto_worker']), [cryptoWorker]);
    expect(
      () => webWorkersNamed(const ['crypto_worker', 'no_worker']),
      throwsArgumentError,
    );
  });

  test("no worker's source is in an app's web/, which Flutter leaves out of "
      "the app's analysis (its analysis_options migration adds web/**)", () {
    for (final worker in workers) {
      final package = _packageOf(worker.source);
      final options = File(p.join(package, 'analysis_options.yaml'))
          .readAsStringSync();
      final excluded = RegExp(
        r'^\s*- (\S+)/\*\*\s*$',
        multiLine: true,
      ).allMatches(options).map((match) => match[1]!);
      final relative = p.relative(worker.source, from: package);
      expect(
        excluded.where((folder) => p.isWithin(folder, relative)),
        isEmpty,
        reason: worker.name,
      );
    }
  });
}

/// The package [source] is in: the nearest folder above it with a pubspec.
String _packageOf(String source) {
  var folder = p.dirname(source);
  while (!File(p.join(folder, 'pubspec.yaml')).existsSync()) {
    folder = p.dirname(folder);
  }
  return folder;
}
