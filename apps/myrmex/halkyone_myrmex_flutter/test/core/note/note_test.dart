import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:halkyone_myrmex_flutter/src/core/note/note.dart';

void main() {
  group('a note read from a payload', () {
    test('of text from before D38 becomes a document, lines and links '
        'kept', () {
      final note = readNote('Ask the vet\nsee https://example.org/a.')!;

      expect(note.plainText, 'Ask the vet\nsee https://example.org/a.');
      expect(jsonEncode(note.toJson()), contains('"href"'));
    });

    test('of a document comes back as written', () {
      final note = noteOf('Bring the mat');

      expect(readNote(jsonDecode(jsonEncode(writeNote(note)))), note);
    });

    test('of nothing is none', () {
      expect(readNote(null), isNull);
      expect(readNote(''), isNull);
    });

    test('of a newer format is refused, not read half', () {
      expect(
        () => readNote({'formatVersion': 99, 'editor': <String, Object?>{}}),
        throwsFormatException,
      );
    });
  });

  group('a note written to a payload', () {
    test('holding nothing is left out', () {
      expect(writeNote(null), isNull);
      expect(writeNote(RichContent.empty()), isNull);
      expect(writeNote(noteOf('   ')), isNull);
    });
  });

  group('links', () {
    String hrefs(RichContent note) =>
        RegExp('"href":"([^"]*)"')
            .allMatches(jsonEncode(note.toJson()))
            .map((match) => match[1])
            .join(' ');

    test('only http and https become links', () {
      expect(hrefs(noteOf('javascript:alert(1) file:///etc tel:123')), isEmpty);
      expect(
        hrefs(noteOf('See http://a.org and https://b.org')),
        'http://a.org https://b.org',
      );
    });

    test('text around a link keeps its formats; a link stays as it is', () {
      final note = withLinks(
        RichContent({
          'document': {
            'type': 'page',
            'children': [
              {
                'type': 'paragraph',
                'data': {
                  'delta': [
                    {
                      'insert': 'bold https://a.org',
                      'attributes': {'bold': true},
                    },
                    {
                      'insert': 'mine',
                      'attributes': {'href': 'https://b.org'},
                    },
                  ],
                },
              },
            ],
          },
        }),
      );

      expect(hrefs(note), 'https://a.org https://b.org');
      expect(note.plainText, 'bold https://a.orgmine');
      expect(jsonEncode(note.toJson()), contains('"bold":true'));
    });
  });

  group('what a note says', () {
    test('none says nothing', () {
      const RichContent? none = null;

      expect(none.text, isEmpty);
      expect(none.isNone, isTrue);
      expect(noteOf('First\nSecond').firstLine, 'First');
    });
  });
}
