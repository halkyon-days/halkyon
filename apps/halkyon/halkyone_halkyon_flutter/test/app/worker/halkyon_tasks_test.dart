import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_browser/worker_task.dart';
import 'package:halkyone_halkyon_core/core/asset/data/file_source.dart';
import 'package:halkyone_halkyon_flutter/src/app/worker/halkyon_handlers.dart';
import 'package:halkyone_halkyon_flutter/src/app/worker/task_parts.dart';
import 'package:halkyone_halkyon_flutter/src/feature/anki/data/anki_package.dart';
import 'package:halkyone_halkyon_flutter/src/feature/anki/data/file_anki_collection_opener.dart';
import 'package:halkyone_halkyon_flutter/src/feature/anki/data/memory_anki_collection_opener.dart';
import 'package:halkyone_halkyon_flutter/src/feature/archive/data/archive_reader.dart';
import 'package:halkyone_halkyon_flutter/src/feature/archive/model/import_archive.dart';
import 'package:halkyone_halkyon_flutter/src/feature/export/data/export_archive.dart';
import 'package:sqlite3/sqlite3.dart' show sqlite3;

import '../../feature/anki/data/anki_package_test.dart' show fixture, fixtures;
import '../../feature/archive/archive_test.dart' show japanese, zip;

/// Halkyon's worker's tasks (Halkyon's ADR 0046, D17) run here through
/// their codecs, as the page and the worker run them: what comes back is
/// what the device's own call gives.
void main() {
  final here = TasksHere(
    halkyonHandlers(
      ankiOpener: () async => MemoryAnkiCollectionOpener(sqlite3),
    ),
  );

  void expectSameArchive(ImportArchive crossed, ImportArchive read) {
    expect(crossed.items, read.items);
    expect(
      (crossed.files as MemoryFileSource).files,
      (read.files as MemoryFileSource).files,
    );
    expect(crossed.reviews, read.reviews);
    expect(crossed.tags, read.tags);
    expect(crossed.answers, read.answers);
    expect(crossed.readings, read.readings);
    expect(crossed.archived, read.archived);
    expect(crossed.starred, read.starred);
  }

  group('An archive', () {
    test('comes back as read on a device, files, progress and all', () async {
      final bytes = zip({
        ...japanese(),
        'archive.json': {
          'format': 1,
          'tags': [
            {'name': 'Kana', 'color': 'copper', 'origin': 'jellyfin'},
          ],
        },
        'vocabulary/studyset.json': {
          ...japanese()['vocabulary/studyset.json']! as Map<String, Object?>,
          'archived': true,
          'starred': true,
        },
        'pdfs/book.json': {
          'id': 'book',
          'readings': [
            {'readAt': '2026-06-09T10:00:00Z', 'kind': 'reached', 'page': 3},
          ],
        },
        'paths/drill/steps/go.json': {
          'id': 'go',
          'answers': [
            {
              'answeredAt': '2026-06-09T11:00:00.123456Z',
              'outcome': 'wrong',
              'answer': 'ね',
            },
          ],
        },
      });
      final read = readArchive(bytes);
      expect(read.reviews, isNotEmpty);
      expect(read.answers.single.answeredAt.microsecond, 456);
      expectSameArchive(
        (await TaskArchiveReader(here).read(bytes)).single,
        read,
      );
    });

    test("a library's archive crosses as each of its archives, in its "
        'order (ADR 0055, D11)', () async {
      final bytes = zip({
        'library.json': {
          'format': 1,
          'studysets': ['002', '001'],
        },
        for (final folder in ['001', '002'])
          for (final MapEntry(:key, :value) in japanese().entries)
            '$folder/$key': value,
      });
      final read = readArchives(bytes);
      final crossed = await TaskArchiveReader(here).read(bytes);
      expect(crossed, hasLength(2));
      for (final (i, archive) in crossed.indexed) {
        expectSameArchive(archive, read[i]);
      }
    });

    test('keeps a whole double in its items a double', () async {
      final archive = await TaskArchiveReader(here).read(
        zip({
          ...japanese(),
          'cards/own.json': {'id': 'own', 'position': 'a0', 'weight': 2.0},
        }),
      );
      expect(archive.single.items['cards/own.json']!['weight'], isA<double>());
    });

    test('refused crosses as its problem', () async {
      for (final (bytes, problem) in [
        (
          Uint8List.fromList(utf8.encode('not a zip')),
          ArchiveProblem.notAnArchive,
        ),
        (zip(japanese(format: 2)), ArchiveProblem.newerFormat),
      ]) {
        await expectLater(
          TaskArchiveReader(here).read(bytes),
          throwsA(
            isA<ArchiveUnreadable>().having(
              (e) => e.problem,
              'problem',
              problem,
            ),
          ),
        );
      }
    });

    test('a worker failing otherwise is unreadable', () async {
      await expectLater(
        TaskArchiveReader(const _Failing()).read(Uint8List(1)),
        throwsA(
          isA<ArchiveUnreadable>().having(
            (e) => e.problem,
            'problem',
            ArchiveProblem.unreadable,
          ),
        ),
      );
    });
  });

  test('An export comes back zipped as on a device', () async {
    final files = [
      (path: 'Japanese.md', bytes: Uint8List.fromList(utf8.encode('# 日本語'))),
      (path: 'files/cat.png', bytes: Uint8List.fromList([137, 80, 78, 71])),
    ];
    final zipped = await TaskExportArchiver(here).zip(files);
    // What each holds, not their bytes: a zip keeps the time it was made, to
    // two seconds, so two made a moment apart may differ there alone.
    List<(String, bool, List<int>)> held(List<int> zip) => [
      for (final file in ZipDecoder().decodeBytes(zip))
        (file.name, file.isCompressed, file.content),
    ];
    expect(held(zipped).toString(), held(zipExport(files)).toString());
    expect(
      [for (final (name, _, _) in held(zipped)) name],
      [
        'Japanese.md',
        'files/cat.png',
      ],
    );
  });

  group('An Anki package', () {
    late Directory temp;

    setUp(() => temp = Directory.systemTemp.createTempSync('anki'));
    tearDown(() => temp.deleteSync(recursive: true));

    for (final MapEntry(key: format, value: name) in fixtures.entries) {
      test(
        'in $format comes back as read on a device, its media decoded',
        () async {
          final read = readAnkiPackage(
            fixture(name),
            open: FileAnkiCollectionOpener(temp),
          );
          final crossed = await TaskAnkiPackageReader(here).read(fixture(name));
          expect(crossed.collection, read.collection);
          expect(read.collection.mediaNames, isNotEmpty);
          for (final media in read.collection.mediaNames) {
            expect(crossed.mediaBytes(media), read.mediaBytes(media));
            expect(crossed.mediaSize(media), read.mediaSize(media));
          }
        },
      );
    }

    test('refused crosses as its problem', () async {
      await expectLater(
        TaskAnkiPackageReader(here).read(Uint8List.fromList([1, 2, 3])),
        throwsA(
          isA<AnkiPackageException>().having(
            (e) => e.problem,
            'problem',
            AnkiPackageProblem.notAPackage,
          ),
        ),
      );
    });

    test('a worker failing otherwise is unreadable', () async {
      await expectLater(
        TaskAnkiPackageReader(const _Failing()).read(Uint8List(1)),
        throwsA(
          isA<AnkiPackageException>().having(
            (e) => e.problem,
            'problem',
            AnkiPackageProblem.unreadable,
          ),
        ),
      );
    });
  });
}

/// A worker that never answers but fails.
final class const _Failing() implements TaskRunner {
  @override
  Future<R> run<A, R>(WorkerTask<A, R> task, A argument) async =>
      throw const WorkerFailed('crashed');
}
