import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:halkyone_halkyon_core/feature/card/data/card_repository.dart';
import 'package:halkyone_halkyon_core/feature/card/model/card_content.dart';
import 'package:halkyone_halkyon_core/feature/studyset/data/studyset_payload.dart';
import 'package:halkyone_halkyon_core/feature/studyset/data/studyset_repository.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset_content.dart';
import 'package:halkyone_halkyon_core/testing.dart';
import 'package:halkyone_halkyon_flutter/src/core/editor/ruby_marks.dart';
import 'package:halkyone_halkyon_flutter/src/feature/dictionary/data/dictionary_repository.dart';
import 'package:halkyone_halkyon_flutter/src/feature/dictionary/data/hint_readings_adder.dart';
import 'package:halkyone_halkyon_flutter/src/feature/dictionary/model/dictionary.dart';
import 'package:halkyone_halkyon_flutter/src/feature/dictionary/model/hint_readings.dart';
import 'package:halkyone_halkyon_flutter/src/feature/dictionary/model/sentence_words.dart';

import '../../support/fake_device_dictionaries.dart';
import '../../support/fake_dictionary_gateway.dart';

/// 食べる with one of Tatoeba's sentences, transcribed.
const taberu = DictionaryWord(
  ref: (source: 'jmdict', id: '1358280'),
  headword: '食べる',
  reading: 'たべる',
  labels: ['common'],
  senses: [
    VocabularySense(glosses: ['to eat'], pos: ['v1', 'vt']),
  ],
  examples: [
    (
      form: '食べた',
      sentence: '彼は食べた。',
      translation: 'He ate.',
      ruby: [
        (start: 0, end: 1, reading: 'かれ'),
        (start: 2, end: 3, reading: 'た'),
      ],
      rubyUnreviewed: false,
    ),
  ],
);

const sushi = DictionaryWord(
  ref: (source: 'jmdict', id: '1385430'),
  headword: '寿司',
  reading: 'すし',
  labels: ['common'],
  senses: [
    VocabularySense(glosses: ['sushi']),
  ],
);

/// A hint of a paragraph per line, as the person wrote it.
RichContent hint(String text) => RichContent.plain(text);

/// The readings over [content]'s text, each with the text under it.
List<(String, String)> rubyOf(RichContent content) => [
  for (final block
      in (content.editorJson['document']! as Map)['children']! as List)
    for (final op in ((block as Map)['data']! as Map)['delta']! as List)
      if ((op as Map)['attributes'] case {'ruby': final String reading})
        (op['insert']! as String, reading),
];

bool unreviewed(RichContent content) => readingsUnreviewed(content);

void main() {
  group('a hint', () {
    test('whose sentence Tatoeba transcribed takes its readings, whitespace '
        'aside', () {
      final ruby = tatoebaRuby('彼は 食べた。', [sushi, taberu])!;

      final read = hintWithReadings(hint('彼は 食べた。\nHe ate.'), {
        '彼は 食べた。': ruby,
      });

      expect(rubyOf(read), [('彼', 'かれ'), ('食', 'た')]);
      expect(unreviewed(read), isTrue);
      expect(read.plainText, '彼は 食べた。\nHe ate.');
    });

    test('without one gets automatic readings over its words, okurigana '
        'outside', () {
      expect(tatoebaRuby('寿司を食べた。', [sushi, taberu]), isNull);
      final ruby = automaticRuby(const [
        SentencePart(text: '寿司', start: 0, entries: [sushi]),
        SentencePart(text: 'を', start: 2),
        SentencePart(text: '食べた', start: 3, entries: [taberu]),
        SentencePart(text: '。', start: 6),
      ], HintReadingsLanguage.japanese);

      final read = hintWithReadings(hint('寿司を食べた。'), {'寿司を食べた。': ruby});

      expect(rubyOf(read), [('寿司', 'すし'), ('食', 'た')]);
      expect(unreviewed(read), isTrue);
    });

    test('in Chinese gets pinyin over each hanzi', () {
      const xuexi = DictionaryWord(
        ref: (source: 'cc-cedict-hans', id: '学习'),
        headword: '学习',
        reading: 'xué xí',
        labels: [],
        senses: [],
        language: 'zh-Hans',
      );

      expect(
        automaticRuby(const [
          SentencePart(text: '我', start: 0),
          SentencePart(text: '学习', start: 1, entries: [xuexi]),
        ], HintReadingsLanguage.chinese),
        [
          (start: 1, end: 2, reading: 'xué'),
          (start: 2, end: 3, reading: 'xí'),
        ],
      );
    });

    test('keeps its own formatting under the readings', () {
      final bold = RichContent({
        'document': {
          'type': 'page',
          'children': [
            {
              'type': 'paragraph',
              'data': {
                'delta': [
                  {'insert': '彼は'},
                  {
                    'insert': '食べた',
                    'attributes': {'bold': true},
                  },
                  {'insert': '。'},
                ],
              },
            },
          ],
        },
      });

      final read = hintWithReadings(bold, {
        '彼は食べた。': tatoebaRuby('彼は食べた。', [taberu])!,
      });

      final delta =
          (((read.editorJson['document']! as Map)['children']! as List).single
                  as Map)['data']!
              as Map;
      expect(delta['delta'], [
        {
          'insert': '彼',
          'attributes': {'ruby': 'かれ'},
        },
        {'insert': 'は'},
        {
          'insert': '食',
          'attributes': {'bold': true, 'ruby': 'た'},
        },
        {
          'insert': 'べた',
          'attributes': {'bold': true},
        },
        {'insert': '。'},
      ]);
    });

    test('with readings already is left alone', () {
      final read = hintWithReadings(hint('彼は食べた。'), {
        '彼は食べた。': tatoebaRuby('彼は食べた。', [taberu])!,
      });

      expect(hintSentences(read), isEmpty);
    });

    test(
      'in Latin letters alone is left alone, as is its translation line',
      () {
        expect(hintSentences(hint('He ate.')), isEmpty);
        expect(hintSentences(hint('彼は食べた。\nHe ate.')), ['彼は食べた。']);
      },
    );
  });

  group('adding readings to a studyset', () {
    late CardRepository cards;
    late StudysetRepository studysets;
    late HintReadingsAdder adder;

    setUp(() {
      cards = CardRepository(FakeCardGateway());
      // Japanese › N5, and English beside.
      studysets = StudysetRepository(
        FakeStudysetGateway()
          ..receiveRemoteChange(
            'japanese',
            encodeStudysetPayload(
              StudysetContent(
                title: 'Japanese',
                description: RichContent.empty(),
                frontLanguage: 'ja',
                backLanguage: 'en',
              ),
            ),
          )
          ..receiveRemoteChange(
            'n5',
            encodeStudysetPayload(StudysetContent.titled('N5')),
            parentId: 'japanese',
          )
          ..receiveRemoteChange(
            'english',
            encodeStudysetPayload(
              StudysetContent(
                title: 'English',
                description: RichContent.empty(),
                frontLanguage: 'en',
                backLanguage: 'de',
              ),
            ),
            position: 'a1',
          ),
      );
      adder = HintReadingsAdder(
        DictionaryRepository(
          FakeDictionaryGateway(words: [taberu, sushi]),
          noDeviceDictionaries(),
        ),
        cards,
        studysets,
      );
    });
    tearDown(() async {
      await cards.dispose();
      await studysets.dispose();
    });

    CardContent vocabulary(
      String front,
      List<String> hints, {
      DictionaryRef? entry,
    }) => CardContent(
      type: CardType.vocabulary,
      front: RichContent.plain(front),
      back: RichContent.empty(),
      meanings: const ['x'],
      hints: [for (final text in hints) hint(text)],
      entry: entry,
    );

    test('adds them to the hints in its topics too, Tatoeba first, and says '
        'how many; a second run adds nothing', () async {
      final eat = await cards.create(
        'japanese',
        vocabulary('食べる', [
          '彼は食べた。\nHe ate.',
          'Eat up!',
        ], entry: taberu.ref),
      );
      final sushiCard = await cards.create(
        'n5',
        vocabulary('寿司', ['寿司を食べた。']),
      );
      await cards.create('english', vocabulary('eat', ['寿司を食べた。']));
      final progress = <(int, int)>[];

      final added = await adder.addTo(
        'japanese',
        onProgress: (done, total) => progress.add((done, total)),
      );

      expect(added, (total: 3, tatoeba: 1, automatic: 1, none: 1));
      expect(progress.first, (0, 3));
      expect(progress.last, (3, 3));
      final eatHints = (await cards.byId(eat))!.content.hints;
      expect(rubyOf(eatHints.first), [('彼', 'かれ'), ('食', 'た')]);
      expect(unreviewed(eatHints.first), isTrue);
      expect(eatHints.last, hint('Eat up!'));
      final sushiHint = (await cards.byId(sushiCard))!.content.hints.single;
      expect(rubyOf(sushiHint), [('寿司', 'すし'), ('食', 'た')]);
      expect(unreviewed(sushiHint), isTrue);

      final again = await adder.addTo('japanese');

      expect(again, (total: 3, tatoeba: 0, automatic: 0, none: 3));
      expect((await cards.byId(sushiCard))!.content.hints.single, sushiHint);
    });

    test('adds them only to the cards named, when some are: those the card '
        'browser shows', () async {
      final shown = await cards.create(
        'japanese',
        vocabulary('寿司', ['寿司を食べた。']),
      );
      final hidden = await cards.create(
        'n5',
        vocabulary('寿司', ['寿司を食べた。']),
      );

      final added = await adder.addTo('japanese', only: {shown});

      expect(added.total, 1);
      expect(rubyOf((await cards.byId(shown))!.content.hints.single), [
        ('寿司', 'すし'),
        ('食', 'た'),
      ]);
      expect(
        (await cards.byId(hidden))!.content.hints.single,
        hint('寿司を食べた。'),
      );
    });

    test('says whether a hint in Japanese or Chinese, in it or its topics, '
        'still lacks readings', () async {
      expect(await adder.hasHintsWithoutReadings('japanese'), isFalse);
      await cards.create('english', vocabulary('eat', ['寿司を食べた。']));
      expect(
        await adder.hasHintsWithoutReadings('english'),
        isFalse,
        reason: 'not Japanese or Chinese',
      );
      await cards.create('n5', vocabulary('寿司', ['寿司を食べた。']));
      expect(await adder.hasHintsWithoutReadings('japanese'), isTrue);

      await adder.addTo('japanese');

      expect(await adder.hasHintsWithoutReadings('japanese'), isFalse);
    });

    test('leaves a studyset in another language alone', () async {
      final id = await cards.create(
        'english',
        vocabulary('eat', ['寿司を食べた。']),
      );

      final added = await adder.addTo('english');

      expect(added, (total: 1, tatoeba: 0, automatic: 0, none: 1));
      expect((await cards.byId(id))!.content.hints.single, hint('寿司を食べた。'));
    });
  });
}
