import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_halkyon_flutter/src/feature/dictionary/data/dictionary_repository.dart';
import 'package:halkyone_halkyon_flutter/src/feature/dictionary/model/dictionary.dart';
import 'package:halkyone_halkyon_flutter/src/feature/dictionary/model/spaced_words.dart';
import 'package:halkyone_halkyon_flutter/src/feature/dictionary/model/text_words.dart';
import 'package:halkyone_halkyon_flutter/src/feature/dictionary/model/word_links.dart';

import '../../support/fake_device_dictionaries.dart';
import '../../support/fake_dictionary_gateway.dart';

final germanWords = [
  germanWord('wir', pos: 'pronoun', glosses: ['we']),
  germanWord(
    'essen',
    pos: 'verb',
    glosses: ['to eat'],
    forms: ['isst', 'aß', 'aßen', 'gegessen'],
  ),
  germanWord(
    'Essen',
    pos: 'noun',
    glosses: ['food', 'meal'],
    genders: ['n'],
  ),
  germanWord(
    'Haus',
    pos: 'noun',
    glosses: ['house, building'],
    genders: ['n'],
    forms: ['Hauses', 'Häuser', 'Häusern'],
  ),
];

void main() {
  late DictionaryRepository repository;

  setUp(
    () => repository = DictionaryRepository(
      FakeDictionaryGateway(
        available: const [jmdict, wiktionaryDe],
        words: germanWords,
      ),
      noDeviceDictionaries(),
    ),
  );

  group('a language written with spaces', () {
    test('is cut at its spaces, each word as it stands or as the form of '
        'one, what lies between them and words without entries kept as '
        'text', () async {
      const sentence = 'Wir aßen im Haus, gestern.';

      final parts = (await repository.wordsOf(wiktionaryDe, [
        sentence,
      ])).single;

      expect(
        [for (final part in parts) part.text],
        [
          'Wir',
          ' ',
          'aßen',
          ' im ',
          'Haus',
          ', gestern.',
        ],
      );
      expect(parts[2].entries.single.headword, 'essen');
      expect(parts[2].start, sentence.indexOf('aßen'));
      expect(parts[4].entries.single.headword, 'Haus');
      expect(parts[3].isWord, isFalse);
    });

    test('a word written as it stands comes before one written so in '
        'another case: the noun Essen, the verb essen', () async {
      final [noun, verb] = await repository.wordsOf(wiktionaryDe, [
        'Das Essen ist gut.',
        'Wir essen.',
      ]);

      expect(noun.firstWhere((part) => part.text == 'Essen').entries, [
        germanWords[2],
        germanWords[1],
      ]);
      expect(verb.firstWhere((part) => part.text == 'essen').entries, [
        germanWords[1],
        germanWords[2],
      ]);
    });

    test('asks for each word once, in lower case', () {
      expect(spacedSentenceKeys('Haus und haus, don’t E-Mail'), {
        'haus',
        'und',
        "don't",
        'e-mail',
      });
    });

    test('a stretch chosen by hand is looked up as one word; more than one '
        'finds nothing', () async {
      expect(
        (await repository.wordOfStretch(
          wiktionaryDe,
          'Häusern',
          start: 3,
        )).entries.single.headword,
        'Haus',
      );
      expect(
        (await repository.wordOfStretch(wiktionaryDe, 'im Haus')).isWord,
        isFalse,
      );
    });
  });

  test('Japanese is cut by its longest words, the rest at their spaces', () {
    expect(WordCutting.of('ja'), WordCutting.longestJapanese);
    expect(WordCutting.of('de'), WordCutting.spacesGerman);
    expect(WordCutting.of('el'), WordCutting.spaces);
    expect(WordCutting.of('en-GB'), WordCutting.spaces);
  });

  test('words are looked up on Jisho in Japanese, on Wiktionary at their '
      "language's section otherwise", () {
    expect(wordSiteOf('ja').name, 'Jisho');
    expect(
      wordSiteOf('ja').entry('食べる'),
      Uri.https('jisho.org', '/search/食べる'),
    );
    final german = wordSiteOf('de');
    expect(german.name, 'Wiktionary');
    expect(
      german.entry('Haus').toString(),
      'https://en.wiktionary.org/wiki/Haus#German',
    );
    expect(
      german.search('im Haus').toString(),
      'https://en.wiktionary.org/w/index.php?search=im+Haus',
    );
  });

  group('the dictionary of a studyset', () {
    test("is of its front's language, with meanings in its back's, else in "
        'English', () async {
      expect(
        await repository.dictionaryFor((front: 'de', back: 'en')),
        wiktionaryDe,
      );
      expect(
        await repository.dictionaryFor((front: 'de', back: 'fr')),
        wiktionaryDe,
      );
      expect(await repository.dictionaryFor((front: 'el', back: 'en')), isNull);
    });

    test("is of its front's language alone where none is of its tag "
        '(zh for zh-Hans)', () async {
      const chinese = Dictionary(
        source: 'cc-cedict',
        sourceVersion: '2026-10-13',
        kind: DictionaryKind.words,
        language: 'zh',
        glossLanguage: 'en',
        license: 'CC-BY-SA-4.0',
        credits: [],
        entryCount: 1,
      );
      final chineseRepository = DictionaryRepository(
        FakeDictionaryGateway(available: const [jmdict, chinese]),
        noDeviceDictionaries(),
      );

      expect(
        await chineseRepository.dictionaryFor((front: 'zh-Hans', back: 'en')),
        chinese,
      );
    });
  });

  group('a word of Wiktionary', () {
    final haus = DictionaryWord.fromEntry(
      ref: (source: 'wiktionary-de', id: 'Haus/noun'),
      headword: 'Haus',
      reading: null,
      labels: const ['common'],
      language: 'de',
      entry:
          '{"pos":"noun","genders":["n"],"ipa":"[haʊ̯s]",'
          '"inflections":[{"text":"Hauses","tags":["genitive"]},'
          '{"text":"Häuser","tags":["plural"]}],'
          '"senses":[{"glosses":["house, building"],"examples":[{"text":'
          '"Haus","de":"In dem Haus haben wir mal gewohnt.","en":"We used '
          'to live in that house."}]},{"glosses":["theatre"],'
          '"tags":["colloquial"]}]}',
    );

    test('reads its part of speech, gender, forms and pronunciation', () {
      expect(haus.partOfSpeech, 'noun');
      expect(haus.genders, ['n']);
      expect(haus.inflections, const [
        WordInflection('Hauses', ['genitive']),
        WordInflection('Häuser', ['plural']),
      ]);
      expect(haus.ipa, '[haʊ̯s]');
      expect(haus.senses.first.pos, ['noun']);
      expect(haus.senses.last.misc, ['colloquial']);
    });

    test('becomes a card with its article, its word class as a tag, and its '
        'examples in its language as hints', () {
      final card = haus.card;
      expect(card.front.plainText.trim(), 'das Haus');
      expect(card.meanings, ['house, building', 'theatre']);
      expect(haus.tagNames, ['Noun']);
      expect(
        card.hints.single.plainText,
        'In dem Haus haben wir mal gewohnt.\nWe used to live in that house.',
      );
    });

    test('an English word with German translations shows the meaning each '
        'is of as its label', () {
      final house = DictionaryWord.fromEntry(
        ref: (source: 'wiktionary-en', id: 'house/noun/1'),
        headword: 'house',
        reading: null,
        labels: const [],
        language: 'en',
        glossLanguage: 'de',
        entry:
            '{"pos":"noun","senses":[{"glosses":["Haus"],"info":["human '
            'abode"]},{"glosses":["Haus","Kammer"],"info":["debating '
            'chamber"]}]}',
      );

      expect(house.senses.first.label, 'human abode');
      expect(house.card.front.plainText.trim(), 'house');
      expect(house.card.meanings, ['Haus', 'Haus', 'Kammer']);
    });
  });
}
