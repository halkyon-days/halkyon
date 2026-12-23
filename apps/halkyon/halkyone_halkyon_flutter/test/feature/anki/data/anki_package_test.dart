import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_halkyon_flutter/src/feature/anki/data/anki_package.dart';
import 'package:halkyone_halkyon_flutter/src/feature/anki/data/file_anki_collection_opener.dart';
import 'package:halkyone_halkyon_flutter/src/feature/anki/data/isolate_anki_package_reader.dart';
import 'package:halkyone_halkyon_flutter/src/feature/anki/data/memory_anki_collection_opener.dart';
import 'package:halkyone_halkyon_flutter/src/feature/anki/model/anki_collection.dart';
import 'package:sqlite3/sqlite3.dart' show sqlite3;

/// The packages `tool/anki/make_fixtures.py` exported with Anki: one
/// collection in each format Anki has written.
const fixtures = {
  'the latest format': 'anki_latest.apkg',
  'the legacy format': 'anki_legacy.apkg',
  'the format before Anki 2.1.50': 'anki_before_2_1_50.apkg',
};

/// The fixture [name]'s bytes.
Uint8List fixture(String name) =>
    File('test/feature/anki/fixtures/$name').readAsBytesSync();

void main() {
  late Directory temp;

  setUp(() => temp = Directory.systemTemp.createTempSync('anki'));
  tearDown(() => temp.deleteSync(recursive: true));

  for (final MapEntry(key: format, value: name) in fixtures.entries) {
    group('A package in $format', () {
      late AnkiPackage package;
      late List<AnkiNote> notes;

      setUp(() {
        package = readAnkiPackage(
          fixture(name),
          open: FileAnkiCollectionOpener(temp),
        );
        notes = package.collection.notes;
      });

      test('has every note with its fields, tags, kind and deck', () {
        expect(
          [for (final note in notes) note.fields],
          [
            ['<b>猫</b>', 'cat<br>a pet<img src="cat.png">'],
            ['犬 [sound:neko.mp3]', 'dog'],
            ['{{c1::Tokyo}} is the capital of {{c2::Japan::country}}', 'extra'],
            ['<ul><li>one</li><li>two</li></ul>', '&lt;tag&gt; &amp; more'],
          ],
        );
        expect(
          [for (final note in notes) note.tags],
          [
            ['animal', 'JLPT::N5'],
            ['animal'],
            <String>[],
            <String>[],
          ],
        );
        expect(
          [for (final note in notes) note.kind],
          [
            AnkiNoteKind.standard,
            AnkiNoteKind.standard,
            AnkiNoteKind.cloze,
            AnkiNoteKind.standard,
          ],
        );
        expect([for (final note in notes) note.templateCount], [1, 2, 1, 1]);
        expect(
          [for (final note in notes) note.deckPath],
          [
            ['Japanese'],
            ['Japanese', 'Animals'],
            ['Japanese'],
            ['Japanese', 'Animals'],
          ],
        );
        expect(package.collection.deckPaths, hasLength(2));
      });

      test('has every card with its reviews, oldest first', () {
        final [cat, dog, cloze, list] = notes;
        expect([for (final card in dog.cards) card.ord], [0, 1]);
        expect([for (final card in cloze.cards) card.ord], [0, 1]);
        expect(list.cards.single.reviews, isEmpty);

        final [forward, reverse] = dog.cards;
        expect([for (final review in forward.reviews) review.ease], [1, 3]);
        expect([for (final review in reverse.reviews) review.ease], [4]);
        expect(
          forward.reviews.first.at.isBefore(forward.reviews.last.at),
          isTrue,
        );
        expect(forward.reviews.first.at.isUtc, isTrue);

        // Answered easy, then rescheduled by hand: no answer.
        expect(
          [
            for (final review in cat.cards.single.reviews)
              (review.ease, review.kind),
          ],
          [
            (4, AnkiReviewKind.learning),
            (0, AnkiReviewKind.manual),
          ],
        );
        expect(package.collection.hasReviews, isTrue);
      });

      test('ships its media by the names the notes use', () {
        expect(package.collection.mediaNames, {'cat.png', 'neko.mp3'});
        expect(
          package.mediaBytes('cat.png')?.sublist(0, 8),
          [0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a],
        );
        expect(package.mediaBytes('neko.mp3'), hasLength(4170));
        expect(package.mediaBytes('missing.png'), isNull);
      });

      test('leaves no file behind', () {
        expect(temp.listSync(), isEmpty);
      });
    });
  }

  test(
    'reads a package on an isolate of its own, and hands it over whole',
    () async {
      final package = await IsolateAnkiPackageReader().read(
        fixture('anki_latest.apkg'),
      );

      expect(package.collection.notes, hasLength(4));
      expect(package.mediaBytes('neko.mp3'), hasLength(4170));
    },
  );

  group("Read as a browser's worker reads it", () {
    for (final MapEntry(key: format, value: name) in fixtures.entries) {
      test('a package in $format, from memory, as on a device', () {
        final onDevice = readAnkiPackage(
          fixture(name),
          open: FileAnkiCollectionOpener(temp),
        );
        final inMemory = readAnkiPackage(
          fixture(name),
          open: MemoryAnkiCollectionOpener(sqlite3),
        );
        expect(inMemory.collection, onDevice.collection);
        expect(temp.listSync(), isEmpty);
      });

      test('a package in $format, its media decoded at once, as when read', () {
        final read = readAnkiPackage(
          fixture(name),
          open: FileAnkiCollectionOpener(temp),
        );
        final media = read.decodedMedia();
        expect(media.keys, unorderedEquals(read.collection.mediaNames));
        final decoded = AnkiPackage.decoded(read.collection, media);
        for (final name in read.collection.mediaNames) {
          expect(decoded.mediaBytes(name), read.mediaBytes(name));
          expect(decoded.mediaSize(name), read.mediaSize(name));
        }
        expect(decoded.mediaBytes('not shipped.png'), isNull);
        expect(decoded.mediaSize('not shipped.png'), isNull);
      });
    }

    test('a damaged collection refused from memory too', () {
      final legacy = ZipDecoder().decodeBytes(fixture('anki_legacy.apkg'));
      final collection = legacy.findFile('collection.anki21')!.readBytes()!;
      final archive = Archive()
        ..add(
          ArchiveFile.bytes(
            'collection.anki21',
            collection.sublist(0, collection.length ~/ 2),
          ),
        );
      expect(
        () => readAnkiPackage(
          Uint8List.fromList(ZipEncoder().encode(archive)),
          open: MemoryAnkiCollectionOpener(sqlite3),
        ),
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

  group('Refuses', () {
    Matcher refused(AnkiPackageProblem problem) => throwsA(
      isA<AnkiPackageException>().having((e) => e.problem, 'problem', problem),
    );

    Uint8List zip(Map<String, List<int>> files) {
      final archive = Archive();
      for (final MapEntry(:key, :value) in files.entries) {
        archive.add(ArchiveFile.bytes(key, value));
      }
      return Uint8List.fromList(ZipEncoder().encode(archive));
    }

    test('what is not a zip file', () {
      expect(
        () => readAnkiPackage(
          Uint8List.fromList([1, 2, 3]),
          open: FileAnkiCollectionOpener(temp),
        ),
        refused(AnkiPackageProblem.notAPackage),
      );
    });

    test('a zip file without a collection', () {
      expect(
        () => readAnkiPackage(
          zip({
            'notes.txt': [1],
          }),
          open: FileAnkiCollectionOpener(temp),
        ),
        refused(AnkiPackageProblem.notAPackage),
      );
    });

    test('a package of a format newer than this app knows', () {
      expect(
        () => readAnkiPackage(
          zip({
            'meta': [0x08, 0x04],
            'collection.anki21b': [1],
          }),
          open: FileAnkiCollectionOpener(temp),
        ),
        refused(AnkiPackageProblem.newerFormat),
      );
    });

    test('a damaged collection', () {
      expect(
        () => readAnkiPackage(
          zip({
            'collection.anki2': [1, 2, 3],
          }),
          open: FileAnkiCollectionOpener(temp),
        ),
        refused(AnkiPackageProblem.unreadable),
      );
      final latest = ZipDecoder().decodeBytes(fixture('anki_latest.apkg'));
      final collection = latest.findFile('collection.anki21b')!.readBytes()!;
      expect(
        () => readAnkiPackage(
          zip({
            'meta': latest.findFile('meta')!.readBytes()!,
            'collection.anki21b': collection.sublist(0, collection.length ~/ 2),
          }),
          open: FileAnkiCollectionOpener(temp),
        ),
        refused(AnkiPackageProblem.unreadable),
      );
    });
  });
}
