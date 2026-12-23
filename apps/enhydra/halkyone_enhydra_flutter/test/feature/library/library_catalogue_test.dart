import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_enhydra_flutter/src/feature/library/model/library_catalogue.dart';

/// `library.json` as Serverpod's generated client wrote it (ADR 0080, D3:
/// files already on devices must still read): a `__className__` at every
/// level, absent optional fields left out, the time in UTC as ISO 8601.
const _writtenByServerpod = '''
{
  "__className__": "LibraryCatalogue",
  "items": [
    {
      "__className__": "LibraryItem",
      "id": "body-scan",
      "title": "Body scan",
      "category": "meditation",
      "description": "Lying down, from the feet up.",
      "language": "en",
      "audio": [
        {
          "__className__": "LibraryAudio",
          "file": "a1b2.mp3",
          "label": "10 minutes",
          "durationSeconds": 600,
          "size": 9600000
        },
        {
          "__className__": "LibraryAudio",
          "file": "c3d4.mp3",
          "durationSeconds": 1200,
          "size": 19200000
        }
      ],
      "licence": "CC BY 4.0",
      "credit": "Anna",
      "licenceUrl": "https://creativecommons.org/licenses/by/4.0/"
    }
  ],
  "courses": [
    {
      "__className__": "LibraryCourse",
      "id": "basics",
      "title": "Basics",
      "category": "meditation",
      "language": "en",
      "image": "e5f6.jpg",
      "lessons": [
        {"__className__": "LibraryLesson", "item": "body-scan"},
        {"__className__": "LibraryLesson", "item": "body-scan", "title": "Again"}
      ]
    }
  ],
  "categories": [
    {
      "__className__": "LibraryCategory",
      "key": "yoga-nidra",
      "english": "Yoga nidra",
      "german": "Yoga Nidra"
    }
  ],
  "filesUrl": "https://enhydra.li/library",
  "access": "signed",
  "accessUntil": "2026-12-12T18:30:00.000Z"
}
''';

LibraryCatalogue _read(String json) =>
    LibraryCatalogue.fromJson(jsonDecode(json) as Map<String, dynamic>);

void main() {
  group('LibraryCatalogue', () {
    test("reads library.json as Serverpod's client wrote it", () {
      final catalogue = _read(_writtenByServerpod);

      final item = catalogue.items.single;
      expect(item.id, 'body-scan');
      expect(item.title, 'Body scan');
      expect(item.category, 'meditation');
      expect(item.description, 'Lying down, from the feet up.');
      expect(item.speaker, isNull);
      expect(item.language, 'en');
      expect(item.image, isNull);
      expect(item.licence, 'CC BY 4.0');
      expect(item.credit, 'Anna');
      expect(
        item.licenceUrl,
        'https://creativecommons.org/licenses/by/4.0/',
      );
      expect(
        [for (final audio in item.audio) (audio.file, audio.label)],
        [('a1b2.mp3', '10 minutes'), ('c3d4.mp3', null)],
      );
      expect(item.audio.first.durationSeconds, 600);
      expect(item.audio.first.size, 9600000);

      final course = catalogue.courses.single;
      expect(course.id, 'basics');
      expect(course.description, isNull);
      expect(course.image, 'e5f6.jpg');
      expect(
        [for (final lesson in course.lessons) (lesson.item, lesson.title)],
        [('body-scan', null), ('body-scan', 'Again')],
      );

      final category = catalogue.categories.single;
      expect(
        (category.key, category.english, category.german),
        ('yoga-nidra', 'Yoga nidra', 'Yoga Nidra'),
      );

      expect(catalogue.filesUrl, 'https://enhydra.li/library');
      expect(catalogue.access, 'signed');
      expect(catalogue.accessUntil, DateTime.utc(2026, 12, 12, 18, 30));
      expect(catalogue.accessUntil!.isUtc, isTrue);
    });

    test('reads a catalogue without a library: nothing, nowhere', () {
      final catalogue = _read(
        '{"__className__": "LibraryCatalogue", '
        '"items": [], "courses": [], "categories": []}',
      );
      expect(catalogue.items, isEmpty);
      expect(catalogue.filesUrl, isNull);
      expect(catalogue.access, isNull);
      expect(catalogue.accessUntil, isNull);
    });

    test('reads a time given in milliseconds, as Serverpod also did', () {
      final catalogue = _read(
        '{"items": [], "courses": [], "categories": [], '
        '"accessUntil": 1797100200000}',
      );
      expect(
        catalogue.accessUntil,
        DateTime.fromMillisecondsSinceEpoch(1797100200000, isUtc: true),
      );
    });

    test('writes what it reads back the same', () {
      final catalogue = _read(_writtenByServerpod);
      final again = _read(jsonEncode(catalogue.toJson()));
      expect(again, catalogue);
    });

    test('writes the time in UTC, as ISO 8601', () {
      final catalogue = LibraryCatalogue(
        items: const [],
        courses: const [],
        categories: const [],
        accessUntil: DateTime.utc(2026, 12, 12, 18, 30).toLocal(),
      );
      expect(catalogue.toJson()['accessUntil'], '2026-12-12T18:30:00.000Z');
    });

    test('leaves absent optional fields out, as before', () {
      final json = _read(_writtenByServerpod).toJson();
      final item = (json['items'] as List).single as Map<String, dynamic>;
      expect(item.containsKey('speaker'), isFalse);
      expect(item.containsKey('image'), isFalse);
    });

    test('compares by content', () {
      expect(_read(_writtenByServerpod), _read(_writtenByServerpod));
      final other = _read(
        _writtenByServerpod.replaceFirst('"signed"', '"renewed"'),
      );
      expect(other, isNot(_read(_writtenByServerpod)));
    });
  });
}
