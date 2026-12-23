import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:halkyone_halkyon_core/feature/card/model/card_content.dart';

void main() {
  RichContent text(String text) => RichContent({
    'document': {
      'type': 'page',
      'children': [
        {
          'type': 'paragraph',
          'data': {
            'delta': [
              {'insert': text},
            ],
          },
        },
      ],
    },
  });

  final none = RichContent.empty();

  group('A card is complete', () {
    test('front/back: with both sides', () {
      expect(CardContent(front: text('猫'), back: text('cat')).isComplete, true);
      expect(CardContent(front: text('猫'), back: none).isComplete, false);
    });

    test('multiple choice: with two answers or more, every one written, '
        'one of them right', () {
      CardContent question(List<CardAnswer> answers) => CardContent(
        type: CardType.multipleChoice,
        front: text('Capital of Japan?'),
        back: none,
        answers: answers,
      );
      final tokyo = CardAnswer(content: text('Tokyo'), correct: true);
      final kyoto = CardAnswer(content: text('Kyoto'));

      expect(question([tokyo, kyoto]).isComplete, true);
      expect(question([tokyo]).isComplete, false);
      expect(question([kyoto, kyoto]).isComplete, false);
      expect(question([tokyo, CardAnswer(content: none)]).isComplete, false);
    });

    test('on a map: with a prompt and the region to point at', () {
      final where = CardContent(
        type: CardType.multipleChoice,
        front: text('Where is Tokyo?'),
        back: none,
        answers: [
          CardAnswer(content: text('Tokyo'), correct: true, region: 'JP-13'),
        ],
        map: 'japan',
      );

      expect(where.isComplete, true);
      expect(
        where.withField(CardField.answers, <CardAnswer>[]).isComplete,
        false,
      );
    });

    test('vocabulary: with the expression and a meaning', () {
      final word = CardContent(
        type: CardType.vocabulary,
        front: text('食べる'),
        back: none,
        meanings: const ['to eat'],
      );

      expect(word.isComplete, true);
      expect(word.withField(CardField.meanings, const [' ']).isComplete, false);
    });

    test('character: with the character and a meaning or a reading; a '
        "kana's romaji is its meaning", () {
      final kanji = CardContent(
        type: CardType.character,
        front: text('食'),
        back: none,
        onReadings: const ['ショク'],
      );
      final kana = CardContent(
        type: CardType.character,
        front: text('あ'),
        back: none,
        meanings: const ['a'],
      );

      expect(kanji.isComplete, true);
      expect(kana.isComplete, true);
      expect(
        kanji.withField(CardField.onReadings, const <String>[]).isComplete,
        false,
      );
      expect(kana.withField(CardField.front, none).isComplete, false);
      expect(
        kanji
            .withField(CardField.onReadings, const <String>[])
            .withField(CardField.front, none)
            .isBlank,
        true,
      );
    });

    test('matching: with two targets and two items at least, every item in '
        'a target and no target empty', () {
      CardContent sorting(List<int> targets) => CardContent(
        type: CardType.matching,
        front: none,
        back: none,
        matching: Matching(
          targets: const ['mammal', 'bird'],
          items: [
            for (final (i, target) in targets.indexed)
              MatchingItem(text: 'animal $i', target: target),
          ],
        ),
      );

      expect(sorting([0, 1]).isComplete, true);
      expect(sorting([0, 0]).isComplete, false);
      expect(sorting([0, 2]).isComplete, false);
      expect(sorting([0, -1, 1]).isComplete, false);
      expect(sorting([0]).isComplete, false);
    });
  });

  test("a map question's region is its right answer's; other cards have "
      'none', () {
    final where = CardContent(
      type: CardType.multipleChoice,
      front: text('Where is Tokyo?'),
      back: none,
      answers: [
        CardAnswer(content: text('Tokyo'), correct: true, region: 'JP-13'),
      ],
      map: 'japan',
    );

    expect(where.mapRegion, 'JP-13');
    expect(where.withField(CardField.map, null).mapRegion, isNull);
    expect(CardContent(front: text('猫'), back: none).mapRegion, isNull);
  });

  test('previews the answer as its type has it', () {
    expect(
      CardContent(
        type: CardType.vocabulary,
        front: text('食べる'),
        back: none,
        reading: 'たべる',
        meanings: const ['to eat', 'to live on'],
      ).answerPreview,
      'たべる · to eat; to live on',
    );
    expect(
      CardContent(
        type: CardType.multipleChoice,
        front: text('Capital?'),
        back: none,
        answers: [
          CardAnswer(content: text('Tokyo'), correct: true),
          CardAnswer(content: text('Kyoto')),
        ],
      ).answerPreview,
      'Tokyo',
    );
    expect(
      CardContent(
        type: CardType.character,
        front: text('食'),
        back: none,
        meanings: const ['eat', 'food'],
        onReadings: const ['ショク', 'ジキ'],
        kunReadings: const ['た.べる'],
      ).answerPreview,
      'eat; food · ショク、ジキ · た.べる',
    );
  });

  test("a character's readings, typed on one line, split at commas, "
      'Japanese commas and spaces', () {
    expect(splitReadings('ショク、ジキ'), ['ショク', 'ジキ']);
    expect(splitReadings(' く.う, た.べる  は.む '), ['く.う', 'た.べる', 'は.む']);
    expect(splitReadings(''), isEmpty);
  });

  test('uses only the fields of its type', () {
    expect(
      CardContent(front: none, back: none).fields,
      {CardField.front, CardField.back},
    );
    expect(
      CardContent(
        type: CardType.multipleChoice,
        front: none,
        back: none,
        map: 'japan',
      ).fields,
      {CardField.front, CardField.answers, CardField.map},
    );
    expect(
      CardContent(type: CardType.character, front: none, back: none).fields,
      {
        CardField.front,
        CardField.meanings,
        CardField.onReadings,
        CardField.kunReadings,
      },
    );
  });

  test('normalized drops blank hints and a blank explanation, and takes a '
      "word's meanings from its senses", () {
    final content = CardContent(
      type: CardType.vocabulary,
      front: text('食べる'),
      back: RichContent.empty(),
      meanings: const ['stale'],
      senses: const [
        VocabularySense(glosses: ['to eat', ' ']),
        VocabularySense(glosses: ['to live on']),
      ],
      hints: [text('a verb'), RichContent.empty()],
      explanation: RichContent.empty(),
    ).normalized;

    expect(content.hints, [text('a verb')]);
    expect(content.explanation, isNull);
    expect(content.meanings, ['to eat', 'to live on']);
    expect(content.senses.first.glosses, ['to eat']);
  });

  test('a word is usually written in kana when its first sense says so', () {
    CardContent word(List<VocabularySense> senses) => CardContent(
      type: CardType.vocabulary,
      front: text('蛙'),
      back: RichContent.empty(),
      senses: senses,
    );

    expect(
      word(const [
        VocabularySense(glosses: ['frog'], misc: ['uk']),
      ]).usuallyKana,
      isTrue,
    );
    expect(
      word(const [
        VocabularySense(glosses: ['frog']),
        VocabularySense(glosses: ['x'], misc: ['uk']),
      ]).usuallyKana,
      isFalse,
    );
  });

  test('normalized keeps only the fields of its type', () {
    final switched = CardContent(
      type: CardType.vocabulary,
      front: text('食べる'),
      back: text('to eat'),
      answers: [CardAnswer(content: text('Tokyo'), correct: true)],
      reading: 'たべる',
      meanings: const ['to eat'],
    );

    expect(
      switched.normalized,
      CardContent(
        type: CardType.vocabulary,
        front: text('食べる'),
        back: none,
        reading: 'たべる',
        meanings: const ['to eat'],
      ),
    );
  });
}
