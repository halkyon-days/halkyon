import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_halkyon_flutter/src/feature/dictionary/model/mecab_tokens.dart';
import 'package:halkyone_halkyon_flutter/src/feature/dictionary/model/ve_words.dart';

import '../../support/mecab_output.dart';

/// [sentence] grouped into words, from MeCab's output for it.
List<VeWord> wordsOf(String sentence) =>
    veWords(mecabTokens(sentence, mecabOutput[sentence]!));

/// Each word as it stands, then its dictionary form where that differs.
List<String> grouped(String sentence) => [
  for (final word in wordsOf(sentence))
    if (word.lemma == word.surface)
      word.surface
    else
      '${word.surface}=${word.lemma}',
];

void main() {
  group('mecabTokens', () {
    test('reads each token with its part of speech, conjugation, dictionary '
        'form and reading, where it stands in the text', () {
      const sentence = '食べられなかった';
      final tokens = mecabTokens(sentence, mecabOutput[sentence]!);

      expect(
        [for (final token in tokens) token.surface],
        [
          '食べ',
          'られ',
          'なかっ',
          'た',
        ],
      );
      expect(
        tokens.first,
        const MecabToken(
          surface: '食べ',
          start: 0,
          pos: '動詞',
          pos2: '自立',
          conjugationType: '一段',
          conjugationForm: '未然形',
          lemma: '食べる',
          reading: 'タベ',
        ),
      );
      expect([for (final token in tokens) token.start], [0, 2, 4, 7]);
      expect(tokens.last.end, sentence.length);
    });

    test('places tokens after spaces MeCab skipped, and characters beyond '
        'the basic plane as Dart counts them', () {
      const spaced = '食べて 寝た';
      expect(
        [
          for (final token in mecabTokens(spaced, mecabOutput[spaced]!))
            token.start,
        ],
        [0, 2, 4, 5],
      );

      const scolded = '𠮟られた';
      final tokens = mecabTokens(scolded, mecabOutput[scolded]!);
      expect([for (final token in tokens) token.start], [0, 2, 4]);
      expect(tokens.first.end, 2);
    });

    test('takes a word IPADIC lacks as its own dictionary form, without a '
        'reading', () {
      const sentence = 'OKだよ';
      final ok = mecabTokens(sentence, mecabOutput[sentence]!).first;

      expect(ok.surface, 'OK');
      expect(ok.lemma, 'OK');
      expect(ok.reading, isNull);
    });

    test('leaves out what is no token: the end, and empty lines', () {
      expect(mecabTokens('', 'EOS\n'), isEmpty);
      expect(mecabTokens('今日', '\n今日\t名詞,副詞可能,*,*,*,*,今日\nEOS'), hasLength(1));
    });
  });

  group('veWords', () {
    test('joins a verb with its endings and auxiliaries, as its dictionary '
        'form', () {
      expect(grouped('食べられなかった'), ['食べられなかった=食べる']);
      expect(grouped('見ていなかった'), ['見ていなかった=見る']);
      expect(grouped('学校に行きます'), ['学校', 'に', '行きます=行く']);
      expect(grouped('読めば分かる'), ['読めば=読む', '分かる']);
      expect(grouped('食べて、寝た'), ['食べて=食べる', '、', '寝た=寝る']);
    });

    test('joins a noun with the する it takes, as a verb', () {
      final [study] = wordsOf('勉強している');

      expect(study.surface, '勉強している');
      expect(study.lemma, '勉強する');
      expect(study.pos, VePos.verb);
      expect(grouped('勉強しなければならない'), ['勉強しなければならない=勉強する']);
    });

    test('joins a na-adjective with its な, as the adjective, and a ない '
        'adjective with its ない', () {
      final [quiet, room] = wordsOf('静かな部屋');

      expect(quiet.surface, '静かな');
      expect(quiet.lemma, '静か');
      expect(quiet.pos, VePos.adjective);
      expect(room.surface, '部屋');
      expect(grouped('申し訳ない'), ['申し訳ない']);
    });

    test('keeps particles, the copula and です words of their own, but for '
        'て, で and ば after a verb', () {
      expect(grouped('今日はいい天気ですね'), ['今日', 'は', 'いい', '天気', 'です', 'ね']);
      expect(grouped('お前がもうろくだよ'), ['お前', 'が', 'もうろく', 'だ', 'よ']);
      expect(grouped('彼は先生だ'), ['彼', 'は', '先生', 'だ']);
      expect(grouped('東京都に住んでいます'), ['東京都', 'に', '住んでいます=住む']);
      expect(grouped('がまだ'), ['が', 'まだ']);
      expect(grouped('綺麗じゃない'), ['綺麗', 'じゃない=じゃ']);
    });

    test('joins a suffix to its noun, but keeps one after a name apart', () {
      expect(grouped('子供たちが遊んでいる'), ['子供たち', 'が', '遊んでいる=遊ぶ']);
      expect(grouped('田中さんが来た'), ['田中', 'さん', 'が', '来た=来る']);
    });

    test('joins numbers with each other and their counter', () {
      expect(grouped('三人で行った'), ['三人', 'で', '行った=行う']);
      expect(grouped('二十五歳です'), ['二十五歳', 'です']);
    });

    test('joins ため with its に, and keeps symbols apart', () {
      expect(grouped('私のために'), ['私', 'の', 'ために']);
      final words = wordsOf('「おはよう」と言った');
      expect(
        [for (final word in words) word.surface],
        [
          '「',
          'おはよう',
          '」',
          'と',
          '言った',
        ],
      );
      expect(words.first.pos, VePos.symbol);
      expect(words[1].pos, VePos.interjection);
    });

    test('keeps two nouns MeCab cut apart as two words', () {
      expect(grouped('携帯電話を買った'), ['携帯', '電話', 'を', '買った=買う']);
    });

    test('places each word where it stands', () {
      final words = wordsOf('学校に行きます');

      expect(
        [for (final word in words) (word.start, word.end)],
        [
          (0, 2),
          (2, 3),
          (3, 7),
        ],
      );
    });
  });
}
