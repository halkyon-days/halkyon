import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_halkyon_core/feature/card/model/card_content.dart';
import 'package:halkyone_halkyon_flutter/src/feature/dictionary/data/dictionary_repository.dart';
import 'package:halkyone_halkyon_flutter/src/feature/dictionary/model/dictionary.dart';
import 'package:halkyone_halkyon_flutter/src/feature/dictionary/model/furigana.dart';
import 'package:halkyone_halkyon_flutter/src/feature/dictionary/model/sentence_words.dart';

import '../../support/fake_device_dictionaries.dart';
import '../../support/fake_dictionary_gateway.dart';

final words = [
  word('1', '昨日', reading: 'きのう', pos: ['n', 'adv']),
  word('2', '駅', reading: 'えき', pos: ['n']),
  word('3', 'で', pos: ['prt']),
  word('4', '友達', reading: 'ともだち', pos: ['n']),
  word('5', 'に', pos: ['prt']),
  word('6', '会う', reading: 'あう', pos: ['v5u', 'vi']),
  word('7', '食べる', reading: 'たべる', pos: ['v1', 'vt']),
  word('8', 'ケーキ', pos: ['n']),
  word('9', '食べ物', reading: 'たべもの', pos: ['n']),
  // Kana that is also the stem of a verb no one meant: 会い as ある's?
  word('10', 'ある', pos: ['v5r-i']),
];

void main() {
  group('sentenceParts', () {
    test('cuts a sentence into its words, conjugated ones too, and keeps '
        'what is between them as text', () async {
      const sentence = '昨日、駅で友達に会いました。';
      final repository = DictionaryRepository(
        FakeDictionaryGateway(words: words),
        noDeviceDictionaries(),
      );

      final parts = (await repository.wordsOf(jmdict, [sentence])).single;

      expect(
        [for (final part in parts) part.text],
        [
          '昨日',
          '、',
          '駅',
          'で',
          '友達',
          'に',
          '会いました',
          '。',
        ],
      );
      final meet = parts[6];
      expect(meet.entries.single.headword, '会う');
      expect(meet.steps, ['polite past']);
      expect(meet.start, sentence.indexOf('会'));
      expect(parts[1].isWord, isFalse);
    });

    test(
      'takes the longest word, and a form only for a word of its class',
      () async {
        final repository = DictionaryRepository(
          FakeDictionaryGateway(words: words),
          noDeviceDictionaries(),
        );

        final [food, cake] = await repository.wordsOf(jmdict, [
          '食べ物',
          '食べられなかったケーキ',
        ]);

        expect(food.single.entries.single.headword, '食べ物');
        expect(cake.first.text, '食べられなかった');
        expect(cake.first.entries.single.headword, '食べる');
        expect(cake.last.text, 'ケーキ');
      },
    );

    test('reads kana as the words written so, a common one before an '
        'uncommon longer one', () async {
      final repository = DictionaryRepository(
        FakeDictionaryGateway(
          words: [
            word('20', '値', reading: 'ね', pos: ['n'], labels: ['common']),
            word('21', 'ね', pos: ['prt'], labels: ['common']),
            word('22', 'が', pos: ['prt'], labels: ['common']),
            word('23', 'がま', pos: ['n']),
            const DictionaryWord(
              ref: (source: 'jmdict', id: '24'),
              headword: '未だ',
              reading: 'まだ',
              labels: ['common'],
              senses: [
                VocabularySense(glosses: ['still'], pos: ['adv'], misc: ['uk']),
              ],
            ),
            word('25', 'だ', pos: ['cop'], labels: ['common']),
            word('26', '値段', reading: 'ねだん', pos: ['n'], labels: ['common']),
          ],
        ),
        noDeviceDictionaries(),
      );

      final [particle, still, price] = await repository.wordsOf(jmdict, [
        'だね',
        'がまだ',
        '値段',
      ]);

      expect(
        [for (final part in particle) part.entries.first.headword],
        [
          'だ',
          'ね',
        ],
      );
      expect([for (final part in still) part.text], ['が', 'まだ']);
      expect(price.single.entries.single.headword, '値段');
    });

    test('a kana word of four or more is one word even if uncommon: '
        'もうろく, not もう and ろく; が and まだ stay apart', () async {
      final repository = DictionaryRepository(
        FakeDictionaryGateway(
          words: [
            word('30', 'お前', reading: 'おまえ', pos: ['pn'], labels: ['common']),
            word('31', 'が', pos: ['prt'], labels: ['common']),
            word('32', 'もう', pos: ['adv'], labels: ['common']),
            word('33', 'ろく', pos: ['adj-na']),
            word('34', '耄碌', reading: 'もうろく', pos: ['n', 'vs']),
            word('35', 'だ', pos: ['cop'], labels: ['common']),
            word('36', 'よ', pos: ['prt'], labels: ['common']),
            word('37', 'がま', pos: ['n']),
            const DictionaryWord(
              ref: (source: 'jmdict', id: '38'),
              headword: '未だ',
              reading: 'まだ',
              labels: ['common'],
              senses: [
                VocabularySense(glosses: ['still'], pos: ['adv'], misc: ['uk']),
              ],
            ),
          ],
        ),
        noDeviceDictionaries(),
      );

      final [senile, still] = await repository.wordsOf(jmdict, [
        'お前がもうろくだよ',
        'がまだ',
      ]);

      expect(
        [for (final part in senile) part.text],
        ['お前', 'が', 'もうろく', 'だ', 'よ'],
      );
      expect(senile[2].entries.first.headword, '耄碌');
      expect([for (final part in still) part.text], ['が', 'まだ']);
    });

    test('a word knows the longer words running over it into its '
        'neighbours, the longest first: が in がまだ is also がま', () async {
      final repository = DictionaryRepository(
        FakeDictionaryGateway(
          words: [
            word('31', 'が', pos: ['prt'], labels: ['common']),
            word('37', 'がま', pos: ['n']),
            const DictionaryWord(
              ref: (source: 'jmdict', id: '38'),
              headword: '未だ',
              reading: 'まだ',
              labels: ['common'],
              senses: [
                VocabularySense(glosses: ['still'], pos: ['adv'], misc: ['uk']),
              ],
            ),
          ],
        ),
        noDeviceDictionaries(),
      );

      final [still] = await repository.wordsOf(jmdict, ['がまだ']);

      expect([for (final wider in still.first.wider) wider.text], ['がま']);
      expect(still.first.wider.single.entries.single.headword, 'がま');
      expect(still.last.wider, isEmpty);
    });

    test(
      'asks once for a sentence, and for several sentences at once',
      () async {
        final gateway = FakeDictionaryGateway(words: words);
        final repository = DictionaryRepository(
          gateway,
          noDeviceDictionaries(),
        );

        await repository.wordsOf(jmdict, ['駅で', '友達に']);
        await repository.wordsOf(jmdict, ['駅で']);

        expect(gateway.keysAsked, hasLength(1));
        expect(
          gateway.keysAsked.single,
          lessThan(DictionaryRepository.keysAtOnce),
        );
      },
    );

    test('asks for no Latin text, digits or punctuation', () {
      final keys = sentenceKeys('OK, 2回!');
      expect(keys, contains('回'));
      expect(
        keys.where((key) => key.contains(RegExp('[A-Za-z0-9,! ]'))),
        isEmpty,
      );
    });

    test('a line of subtitles asks for a few thousand keys at most', () {
      expect(
        sentenceKeys('食べられなかったケーキがまだ残っている。').length,
        lessThan(DictionaryRepository.keysAtOnce),
      );
    });
  });

  group('a stretch chosen by hand', () {
    final greetings = [
      word('30', '今日', reading: 'きょう', pos: ['n', 'adv']),
      word('31', '今日は', reading: 'こんにちは', pos: ['int']),
      word('32', 'は', pos: ['prt']),
      ...words,
    ];

    test('is looked up whole, also inside a word the cut took longer: 今日 '
        'out of 今日は', () async {
      final repository = DictionaryRepository(
        FakeDictionaryGateway(words: greetings),
        noDeviceDictionaries(),
      );
      final [line] = await repository.wordsOf(jmdict, ['今日は']);
      expect(line.single.entries.first.headword, '今日は');

      final chosen = await repository.wordOfStretch(jmdict, '今日');

      expect(chosen.text, '今日');
      expect(chosen.start, 0);
      expect(chosen.entries.single.headword, '今日');
    });

    test('as it stands or as a form of a word: 会い of 会う', () async {
      final repository = DictionaryRepository(
        FakeDictionaryGateway(words: greetings),
        noDeviceDictionaries(),
      );

      final chosen = await repository.wordOfStretch(jmdict, '会い', start: 8);

      // A stem goes back to its word in no step of its own.
      expect(chosen.entries.first.headword, '会う');
      expect(chosen.start, 8);
    });

    test('is nothing the dictionary has when it is no word, or holds '
        'punctuation', () async {
      final repository = DictionaryRepository(
        FakeDictionaryGateway(words: greetings),
        noDeviceDictionaries(),
      );

      expect((await repository.wordOfStretch(jmdict, '駅で')).isWord, isFalse);
      expect((await repository.wordOfStretch(jmdict, '昨日、駅')).isWord, isFalse);
    });

    test('is asked for once', () async {
      final gateway = FakeDictionaryGateway(words: greetings);
      final repository = DictionaryRepository(gateway, noDeviceDictionaries());

      await repository.wordOfStretch(jmdict, '今日');
      await repository.wordOfStretch(jmdict, '今日');

      expect(gateway.keysAsked, hasLength(1));
    });
  });

  group('furigana', () {
    test('reads the kanji of a word as its dictionary form gives them', () {
      expect(furigana('食べられなかった', '食べる', 'たべる'), [
        (text: '食', reading: 'た'),
        (text: 'べられなかった', reading: null),
      ]);
      expect(furigana('取り消す', '取り消す', 'とりけす'), [
        (text: '取', reading: 'と'),
        (text: 'り', reading: null),
        (text: '消', reading: 'け'),
        (text: 'す', reading: null),
      ]);
      expect(furigana('友達', '友達', 'ともだち'), [
        (text: '友達', reading: 'ともだち'),
      ]);
    });

    test("kana and readings that don't fit stay as they are", () {
      expect(furigana('ケーキ', 'ケーキ', null), [
        (text: 'ケーキ', reading: null),
      ]);
      expect(furigana('たべる', '食べる', 'たべる'), [
        (text: 'たべる', reading: null),
      ]);
      expect(furigana('解る', '分かる', 'わかる'), [
        (text: '解る', reading: null),
      ]);
    });
  });
}
