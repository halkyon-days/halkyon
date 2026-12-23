import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_halkyon_core/feature/card/model/card_content.dart';
import 'package:halkyone_halkyon_flutter/src/feature/dictionary/bloc/dictionary_bloc.dart';
import 'package:halkyone_halkyon_flutter/src/feature/dictionary/data/dictionary_repository.dart';
import 'package:halkyone_halkyon_flutter/src/feature/dictionary/model/dictionary.dart';
import 'package:halkyone_halkyon_flutter/src/feature/dictionary/model/pinyin_ruby.dart';
import 'package:halkyone_halkyon_flutter/src/feature/dictionary/model/text_words.dart';
import 'package:halkyone_halkyon_flutter/src/feature/dictionary/model/word_levels.dart';

import '../../support/fake_device_dictionaries.dart';
import '../../support/fake_dictionary_gateway.dart';

/// CC-CEDICT in simplified characters, as an instance that loaded it lists
/// it.
const cedictHans = Dictionary(
  source: 'cc-cedict-hans',
  sourceVersion: '2026-10-13',
  kind: DictionaryKind.words,
  language: 'zh-Hans',
  glossLanguage: 'en',
  license: 'CC-BY-SA-4.0',
  credits: [],
  entryCount: 6,
);

DictionaryWord chinese(
  String headword,
  String reading, {
  List<String> glosses = const [],
  List<String> labels = const [],
}) => DictionaryWord(
  ref: (source: 'cc-cedict-hans', id: headword),
  headword: headword,
  reading: reading,
  labels: labels,
  senses: [VocabularySense(glosses: glosses)],
  language: 'zh-Hans',
);

final chineseWords = [
  chinese('我', 'wǒ', glosses: ['I'], labels: ['hsk:1']),
  chinese('学习', 'xué xí', glosses: ['to learn'], labels: ['hsk:1']),
  chinese('学', 'xué', glosses: ['to learn'], labels: ['hsk:1']),
  chinese('习', 'xí', glosses: ['to practise']),
  chinese('中文', 'Zhōng wén', glosses: ['Chinese'], labels: ['hsk:1']),
  chinese('文学', 'wén xué', glosses: ['literature'], labels: ['hsk:4']),
  chinese('银行', 'yín háng', glosses: ['bank'], labels: ['hsk:7']),
];

void main() {
  late DictionaryRepository repository;

  setUp(
    () => repository = DictionaryRepository(
      FakeDictionaryGateway(
        available: const [jmdict, cedictHans],
        words: chineseWords,
      ),
      noDeviceDictionaries(),
    ),
  );

  test('Chinese is cut by its longest words, what no word starts with kept '
      'as text, each word knowing the longer words running over it', () async {
    const sentence = '我学习中文学，OK。';

    final parts = (await repository.wordsOf(cedictHans, [sentence])).single;

    expect(
      [for (final part in parts) part.text],
      [
        '我',
        '学习',
        '中文',
        '学',
        '，OK。',
      ],
    );
    expect(parts[1].entries.single.headword, '学习');
    expect(parts[1].start, sentence.indexOf('学'));
    // 文学, running from 中文 into 学, is offered on both.
    expect([for (final wider in parts[3].wider) wider.text], ['文学']);
    expect(WordCutting.of('zh-Hant'), WordCutting.longestChinese);
  });

  test('a stretch chosen by hand is looked up as one word', () async {
    expect(
      (await repository.wordOfStretch(
        cedictHans,
        '文学',
      )).entries.single.headword,
      '文学',
    );
    expect(
      (await repository.wordOfStretch(cedictHans, '学OK')).isWord,
      isFalse,
    );
  });

  test('pinyin stands over each character, a syllable each; the whole word '
      "under the whole reading when they don't pair up", () {
    expect(pinyinRuby('学习', 'xué xí'), [
      (text: '学', reading: 'xué'),
      (text: '习', reading: 'xí'),
    ]);
    expect(pinyinRuby('学习', 'xuéxí'), [(text: '学习', reading: 'xuéxí')]);
    expect(pinyinRuby('3D', null), [(text: '3D', reading: null)]);
  });

  test('HSK levels: to add whole, named, tagged, and filtered by', () {
    expect(levelLabelsOf(cedictHans), [
      'hsk:1',
      'hsk:2',
      'hsk:3',
      'hsk:4',
      'hsk:5',
      'hsk:6',
      'hsk:7',
      'common',
    ]);
    final yinhang = chineseWords.last;
    expect(yinhang.hsk, 7);
    expect(yinhang.tagNames, ['HSK-7-9']);
    expect(isDictionaryTagName('hsk-1'), isTrue);
    expect(levelOf(yinhang), 7);
    expect(WordLevels.of('zh-Hans').nameOf(7), 'HSK 7–9');
    expect(WordLevels.of('de'), WordLevels.none);
    expect(levelOf(chineseWords[3]), isNull);
  });
}
