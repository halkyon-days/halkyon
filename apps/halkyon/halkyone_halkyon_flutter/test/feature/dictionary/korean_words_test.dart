import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_halkyon_core/feature/card/model/card_content.dart';
import 'package:halkyone_halkyon_flutter/src/feature/dictionary/data/dictionary_repository.dart';
import 'package:halkyone_halkyon_flutter/src/feature/dictionary/model/dictionary.dart';
import 'package:halkyone_halkyon_flutter/src/feature/dictionary/model/text_words.dart';

import '../../support/fake_device_dictionaries.dart';
import '../../support/fake_dictionary_gateway.dart';

/// Korean words with English meanings from Wiktionary, as an instance that
/// loaded them lists them.
const wiktionaryKo = Dictionary(
  source: 'wiktionary-ko',
  sourceVersion: '2026-10-03',
  kind: DictionaryKind.words,
  language: 'ko',
  glossLanguage: 'en',
  license: 'CC-BY-SA-4.0',
  credits: [],
  entryCount: 4,
);

DictionaryWord korean(
  String headword,
  String pos, {
  List<String> forms = const [],
}) => DictionaryWord(
  ref: (source: 'wiktionary-ko', id: '$headword/$pos'),
  headword: headword,
  reading: null,
  labels: const [],
  senses: [
    VocabularySense(glosses: const ['…'], pos: [pos]),
  ],
  partOfSpeech: pos,
  inflections: [for (final form in forms) WordInflection(form, const [])],
  language: 'ko',
);

final koreanWords = [
  korean('집', 'noun'),
  korean('학생', 'noun'),
  korean('아이', 'noun'),
  korean('먹다', 'verb', forms: ['먹어요', '먹었어요']),
];

void main() {
  late DictionaryRepository repository;

  setUp(
    () => repository = DictionaryRepository(
      FakeDictionaryGateway(
        available: const [jmdict, wiktionaryKo],
        words: koreanWords,
      ),
      noDeviceDictionaries(),
    ),
  );

  test('Korean is cut at its spaces, a word the dictionary lacks as it '
      'stands taken without its particle, which stays text', () async {
    const sentence = '학생이 집에서 먹었어요.';

    final parts = (await repository.wordsOf(wiktionaryKo, [sentence])).single;

    expect(
      [for (final part in parts) part.text],
      [
        '학생',
        '이 ',
        '집',
        '에서 ',
        '먹었어요',
        '.',
      ],
    );
    expect(parts[2].entries.single.headword, '집');
    expect(parts[2].start, sentence.indexOf('집'));
    expect(parts[4].entries.single.headword, '먹다');
    expect(WordCutting.of('ko'), WordCutting.spacesKorean);
  });

  test('a word that is one as it stands keeps what looks like a particle: '
      '아이, a child, not 아 and 이', () async {
    final parts = (await repository.wordsOf(wiktionaryKo, ['아이'])).single;

    expect(parts.single.text, '아이');
    expect(parts.single.entries.single.headword, '아이');
  });

  test(
    'a stretch chosen by hand is looked up with its particles taken off',
    () async {
      expect(
        (await repository.wordOfStretch(
          wiktionaryKo,
          '집에서',
        )).entries.single.headword,
        '집',
      );
    },
  );
}
