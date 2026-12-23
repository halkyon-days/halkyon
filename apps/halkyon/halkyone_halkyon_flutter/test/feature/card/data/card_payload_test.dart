import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:halkyone_halkyon_core/core/content/payload.dart';
import 'package:halkyone_halkyon_core/feature/card/data/card_payload.dart';
import 'package:halkyone_halkyon_core/feature/card/model/card_content.dart';

void main() {
  ByteData bytes(Object json) =>
      ByteData.sublistView(utf8.encode(jsonEncode(json)));

  int schemaOf(ByteData payload) =>
      (jsonDecode(utf8.decode(Uint8List.sublistView(payload)))
              as Map<String, Object?>)['schemaVersion']!
          as int;

  RichContent text(String text) => RichContent({
    'document': {'type': 'page', 'note': text},
  });

  test('a card payload survives a round trip, Japanese included', () {
    final content = CardContent(front: text('猫'), back: text('cat'));

    expect(decodeCardPayload(encodeCardPayload(content)), content);
  });

  test('names where an imported card came from, beside its content', () {
    final content = CardContent(front: text('猫'), back: text('cat'));
    final imported = encodeCardPayload(content, origin: 'anki');

    expect(cardOriginOf(imported), 'anki');
    expect(decodeCardPayload(imported), content);
    expect(cardOriginOf(encodeCardPayload(content)), isNull);
    expect(cardOriginOf(redactedPayload), isNull);
  });

  test('refuses a schema newer than this app knows', () {
    expect(
      () => decodeCardPayload(
        bytes({
          'schemaVersion': cardSchemaVersion + 1,
          'front': RichContent.empty().toJson(),
          'back': RichContent.empty().toJson(),
        }),
      ),
      throwsFormatException,
    );
  });

  test('refuses what is not a card payload, a blanked one included', () {
    expect(() => decodeCardPayload(redactedPayload), throwsFormatException);
    expect(
      () => decodeCardPayload(
        bytes({'schemaVersion': cardSchemaVersion, 'front': 'no'}),
      ),
      throwsFormatException,
    );
  });

  test('every type survives a round trip with its fields', () {
    final contents = [
      CardContent(
        type: CardType.multipleChoice,
        front: text('Capital of Japan?'),
        back: RichContent.empty(),
        answers: [
          CardAnswer(content: text('Tokyo'), correct: true),
          CardAnswer(content: text('Kyoto')),
        ],
      ),
      CardContent(
        type: CardType.multipleChoice,
        front: text('Where is Tokyo?'),
        back: RichContent.empty(),
        answers: [
          CardAnswer(content: text('Tokyo'), correct: true, region: 'JP-13'),
        ],
        map: 'japan',
      ),
      CardContent(
        type: CardType.vocabulary,
        front: text('食べる'),
        back: RichContent.empty(),
        reading: 'たべる',
        meanings: const ['to eat', 'to live on'],
      ),
      CardContent(
        type: CardType.matching,
        front: text('Sort the animals'),
        back: RichContent.empty(),
        matching: const Matching(
          targets: ['mammal', 'bird'],
          items: [
            MatchingItem(text: 'cat', target: 0),
            MatchingItem(text: 'crow', target: 1),
          ],
        ),
      ),
    ];

    for (final content in contents) {
      expect(decodeCardPayload(encodeCardPayload(content)), content);
    }
  });

  test('leaves out the fields a card leaves empty', () {
    final payload = encodeCardPayload(
      CardContent(front: text('猫'), back: text('cat')),
    );

    expect(decodePayload(payload, newestSchema: cardSchemaVersion).keys, {
      'schemaVersion',
      'type',
      'front',
      'back',
    });
  });

  test('reads a card of the first schema as a front/back card', () {
    final content = decodeCardPayload(
      bytes({
        'schemaVersion': 1,
        'front': text('猫').toJson(),
        'back': text('cat').toJson(),
      }),
    );

    expect(content, CardContent(front: text('猫'), back: text('cat')));
  });

  test('a card tied to a page of a PDF keeps it, whatever its type', () {
    final content = CardContent(
      front: text('猫'),
      back: text('cat'),
      source: (pdfId: 'grammar-pdf', page: 12),
    );

    final decoded = decodeCardPayload(encodeCardPayload(content));

    expect(decoded, content);
    expect(decoded.source, (pdfId: 'grammar-pdf', page: 12));
    expect(content.normalized.source, (pdfId: 'grammar-pdf', page: 12));
  });

  test('a card tied to a passage of a web source keeps it in schema 10; '
      'one without is written in schema 9, which older apps read', () {
    final web = CardContent(
      front: text('猫'),
      back: text('cat'),
      web: (
        webId: 'book',
        address: 'https://example.org/ch1',
        quote: 'a cat',
      ),
    );
    final plain = CardContent(front: text('猫'), back: text('cat'));

    expect(decodeCardPayload(encodeCardPayload(web)), web);
    expect(web.normalized.web, web.web);
    expect(schemaOf(encodeCardPayload(web)), 10);
    expect(schemaOf(encodeCardPayload(plain)), 9);
  });

  test('hints, an explanation and a report go with any type of card, and '
      'a word keeps its senses', () {
    final content = CardContent(
      type: CardType.vocabulary,
      front: text('食べる'),
      back: RichContent.empty(),
      reading: 'たべる',
      meanings: const ['to eat', 'to live on'],
      senses: const [
        VocabularySense(glosses: ['to eat'], pos: ['v1', 'vt']),
        VocabularySense(
          glosses: ['to live on'],
          label: 'figurative',
          misc: ['uk'],
          field: ['food'],
          dialect: ['ksb'],
        ),
      ],
      hints: [text('a verb'), text('ichidan')],
      explanation: text('食 means food.'),
      report: CardReport(
        category: ReportCategory.typo,
        note: 'Reading is off',
        at: DateTime.utc(2026, 10, 7, 12),
      ),
    );

    expect(cardSchemaVersion, greaterThanOrEqualTo(5));
    expect(decodeCardPayload(encodeCardPayload(content)), content);
  });

  test('a word keeps the dictionary entry it was made from (schema 6); one '
      'from before has none', () {
    final content = CardContent(
      type: CardType.vocabulary,
      front: text('食べる'),
      back: RichContent.empty(),
      reading: 'たべる',
      meanings: const ['to eat'],
      entry: (source: 'jmdict', id: '1358280'),
    );

    expect(cardSchemaVersion, greaterThanOrEqualTo(6));
    expect(decodeCardPayload(encodeCardPayload(content)), content);
    expect(
      decodeCardPayload(
        bytes({
          'schemaVersion': 5,
          'type': 'vocabulary',
          'front': text('食べる').toJson(),
          'back': RichContent.empty().toJson(),
        }),
      ).entry,
      isNull,
    );
  });

  test('a character keeps its meanings and its on and kun readings '
      '(schema 7); a card from before has no readings', () {
    final content = CardContent(
      type: CardType.character,
      front: text('食'),
      back: RichContent.empty(),
      meanings: const ['eat', 'food'],
      onReadings: const ['ショク', 'ジキ'],
      kunReadings: const ['く.う', 'た.べる'],
      entry: (source: 'kanjidic', id: '食'),
    );

    expect(cardSchemaVersion, greaterThanOrEqualTo(7));
    expect(decodeCardPayload(encodeCardPayload(content)), content);
    expect(
      decodePayload(
        encodeCardPayload(content),
        newestSchema: cardSchemaVersion,
      ),
      containsPair('on', ['ショク', 'ジキ']),
    );
    final before = decodeCardPayload(
      bytes({
        'schemaVersion': 6,
        'type': 'frontBack',
        'front': text('猫').toJson(),
        'back': text('cat').toJson(),
      }),
    );
    expect(before.onReadings, isEmpty);
    expect(before.kunReadings, isEmpty);
  });

  test('a card keeps the version of the entry it took (schema 8); one from '
      'before has none', () {
    final content = CardContent(
      type: CardType.vocabulary,
      front: text('食べる'),
      back: RichContent.empty(),
      meanings: const ['to eat'],
      entry: (source: 'jmdict', id: '1358280'),
      entryVersion: '0123456789abcdef',
    );

    expect(cardSchemaVersion, greaterThanOrEqualTo(8));
    expect(decodeCardPayload(encodeCardPayload(content)), content);
    expect(
      decodeCardPayload(
        bytes({
          'schemaVersion': 7,
          'type': 'vocabulary',
          'front': text('食べる').toJson(),
          'back': RichContent.empty().toJson(),
          'dictionary': {'source': 'jmdict', 'id': '1358280'},
        }),
      ).entryVersion,
      isNull,
    );
  });

  test('reads a report of a category it does not know as "other"', () {
    final content = decodeCardPayload(
      bytes({
        'schemaVersion': 5,
        'type': 'frontBack',
        'front': text('猫').toJson(),
        'back': text('cat').toJson(),
        'report': {'category': 'offensive', 'at': '2026-10-07T12:00:00Z'},
      }),
    );

    expect(content.report?.category, ReportCategory.other);
    expect(content.report?.note, '');
  });

  test('refuses a type this app does not know', () {
    expect(
      () => decodeCardPayload(
        bytes({
          'schemaVersion': cardSchemaVersion,
          'type': 'hologram',
          'front': RichContent.empty().toJson(),
          'back': RichContent.empty().toJson(),
        }),
      ),
      throwsFormatException,
    );
  });
}
