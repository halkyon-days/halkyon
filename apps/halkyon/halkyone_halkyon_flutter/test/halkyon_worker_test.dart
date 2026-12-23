@TestOn('browser')
library;

import 'dart:convert';
import 'dart:js_interop';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:halkyone_browser/web_worker.dart';
import 'package:halkyone_halkyon_flutter/src/app/worker/task_parts.dart';
import 'package:halkyone_halkyon_flutter/src/feature/anki/data/anki_package.dart';
import 'package:halkyone_halkyon_flutter/src/feature/archive/data/archive_reader.dart';
import 'package:test/test.dart';
import 'package:web/web.dart' as web;

/// Halkyon's worker (Halkyon's ADR 0046, D17) in a real browser:
/// `dart test -p firefox -c dart2wasm test/halkyon_worker_test.dart` (or
/// `-c dart2js`) after `tool/web_workers.dart --tests` put the worker
/// beside this test, and `tool/web_sqlite.dart`'s sqlite3.wasm copied here;
/// skipped without them. The codecs are checked against the device's own
/// calls in `app/worker/halkyon_tasks_test.dart`; here, that the worker
/// runs them at all, under each compiler.
void main() {
  const worker = WebWorkerScript(name: 'halkyon_worker');
  final webAssembly = Uri.parse(worker.url).queryParameters['build'] == 'wasm';
  late String? missing;

  Future<Uint8List?> fetched(String file) async {
    final response = await web.window.fetch(file.toJS).toDart;
    return response.ok
        ? (await response.arrayBuffer().toDart).toDart.asUint8List()
        : null;
  }

  setUpAll(() async {
    for (final file in [
      if (webAssembly) 'halkyon_worker.wasm' else 'halkyon_worker.dart.js',
      'sqlite3.wasm',
    ]) {
      if (await fetched(file) == null) {
        missing =
            'no $file: run tool/web_workers.dart --tests, and copy '
            "tool/web_sqlite.dart's sqlite3.wasm here";
        return;
      }
    }
    missing = null;
  });

  bool skipped() {
    if (missing case final reason?) {
      markTestSkipped(reason);
    }
    return missing != null;
  }

  test('reads an archive, its items as JSON reads them', () async {
    if (skipped()) {
      return;
    }
    final zip = Archive()
      ..add(ArchiveFile.bytes('archive.json', utf8.encode('{"format": 1}')))
      ..add(
        ArchiveFile.bytes(
          'studyset.json',
          utf8.encode('{"id": "japanese", "position": "a0", "weight": 2.0}'),
        ),
      );
    final [archive] = await TaskArchiveReader(
      worker,
    ).read(Uint8List.fromList(ZipEncoder().encode(zip)));
    expect(archive.studysets, 1);
    expect(archive.items['studyset.json']!['id'], 'japanese');
    await expectLater(
      TaskArchiveReader(worker).read(Uint8List.fromList([1, 2, 3])),
      throwsA(
        isA<ArchiveUnreadable>().having(
          (e) => e.problem,
          'problem',
          ArchiveProblem.notAnArchive,
        ),
      ),
    );
  });

  test('zips an export', () async {
    if (skipped()) {
      return;
    }
    final zipped = await TaskExportArchiver(worker).zip([
      (path: 'Japanese.md', bytes: Uint8List.fromList(utf8.encode('# 日本語'))),
    ]);
    final file = ZipDecoder().decodeBytes(zipped).single;
    expect(file.name, 'Japanese.md');
    expect(utf8.decode(file.readBytes()!), '# 日本語');
  });

  test('reads an Anki package of the latest format, its collection with '
      "SQLite's WebAssembly build and its media decoded, in WebAssembly "
      'alone', () async {
    if (skipped()) {
      return;
    }
    final bytes = (await fetched('feature/anki/fixtures/anki_latest.apkg'))!;
    if (!webAssembly) {
      // The page refuses before asking a worker (`browser_start.dart`);
      // the worker's JavaScript build would decode wrongly.
      return;
    }
    final watch = Stopwatch()..start();
    final package = await TaskAnkiPackageReader(worker).read(bytes);
    expect(package.collection.notes, hasLength(4));
    expect(package.collection.mediaNames, isNotEmpty);
    for (final name in package.collection.mediaNames) {
      expect(package.mediaBytes(name), isNotEmpty, reason: name);
    }
    // ignore: avoid_print, the time is what this run is read for too.
    print('Anki package read in ${watch.elapsed}');
  });

  test('refuses what is no Anki package as the reader does', () async {
    if (skipped() || !webAssembly) {
      return;
    }
    await expectLater(
      TaskAnkiPackageReader(worker).read(Uint8List.fromList([1, 2, 3])),
      throwsA(
        isA<AnkiPackageException>().having(
          (e) => e.problem,
          'problem',
          AnkiPackageProblem.notAPackage,
        ),
      ),
    );
  });
}
