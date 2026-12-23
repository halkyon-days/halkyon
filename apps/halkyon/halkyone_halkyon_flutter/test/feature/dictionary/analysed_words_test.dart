import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_halkyon_flutter/src/feature/dictionary/model/analysed_words.dart';
import 'package:halkyone_halkyon_flutter/src/feature/dictionary/model/mecab_tokens.dart';
import 'package:halkyone_halkyon_flutter/src/feature/dictionary/model/sentence_words.dart';
import 'package:halkyone_halkyon_flutter/src/feature/dictionary/model/ve_words.dart';

import '../../support/fake_dictionary_gateway.dart';
import '../../support/mecab_output.dart';

final words = [
  word('1', '今日', reading: 'きょう', pos: ['n', 'adv'], labels: ['common']),
  word('2', '今日は', reading: 'こんにちは', pos: ['int'], labels: ['common']),
  word('3', 'は', pos: ['prt'], labels: ['common']),
  word('4', 'いい', pos: ['adj-ix'], labels: ['common']),
  word('5', '天気', reading: 'てんき', pos: ['n'], labels: ['common']),
  word('6', 'です', pos: ['cop'], labels: ['common']),
  word('7', 'ね', pos: ['prt'], labels: ['common']),
  word('8', '食べる', reading: 'たべる', pos: ['v1', 'vt']),
  word('9', '静か', reading: 'しずか', pos: ['adj-na']),
  word('10', '部屋', reading: 'へや', pos: ['n']),
  word('11', '二十', reading: 'にじゅう', pos: ['num']),
  word('12', '五', reading: 'ご', pos: ['num']),
  word('13', '歳', reading: 'さい', pos: ['ctr']),
  word('14', '携帯', reading: 'けいたい', pos: ['n', 'vs']),
  word('15', '電話', reading: 'でんわ', pos: ['n', 'vs']),
  word('16', '携帯電話', reading: 'けいたいでんわ', pos: ['n']),
  word('17', 'を', pos: ['prt']),
  word('18', '買う', reading: 'かう', pos: ['v5u', 'vt']),
  word('19', 'だ', pos: ['cop']),
  word('20', 'よ', pos: ['prt']),
  word('21', 'さん', pos: ['suf']),
  word('22', 'が', pos: ['prt'], labels: ['common']),
  word('23', '来る', reading: 'くる', pos: ['vk']),
  word('24', 'オーケー', reading: 'ok', pos: ['int']),
  word('25', '𠮟る', reading: 'しかる', pos: ['v5r', 'vt']),
  word('26', '勉強', reading: 'べんきょう', pos: ['n', 'vs']),
  word('27', '寝る', reading: 'ねる', pos: ['v1', 'vi']),
  word('28', 'おはよう', pos: ['int']),
  word('29', 'と', pos: ['prt']),
  word('30', '言う', reading: 'いう', pos: ['v5u', 'vt']),
];

/// [sentence] cut into words on the device, with the dictionary [words]
/// as the fake gateway finds them by their keys.
Future<List<SentencePart>> partsOf(String sentence) async {
  final grouped = veWords(mecabTokens(sentence, mecabOutput[sentence]!));
  final keys = analysedSentenceKeys(sentence, grouped);
  final found = await FakeDictionaryGateway(
    words: words,
  ).withKeys(jmdict, keys.toList());
  return analysedSentenceParts(sentence, grouped, found);
}

List<String> textsOf(List<SentencePart> parts) => [
  for (final part in parts)
    if (part.isWord) part.text else '(${part.text})',
];

void main() {
  test('knows grammar the longest match doesn’t: 今日は is 今日 and は where '
      'the sentence goes on', () async {
    final parts = await partsOf('今日はいい天気ですね');

    expect(textsOf(parts), ['今日', 'は', 'いい', '天気', 'です', 'ね']);
    expect(parts.first.entries.first.headword, '今日');
    expect(parts[1].entries.first.headword, 'は');
    expect(
      parts.first.wider.single.entries.single.reading,
      'こんにちは',
      reason: 'the longer word is still offered',
    );
  });

  test('finds a conjugated word by its dictionary form, with how it is '
      'conjugated', () async {
    final [eat] = await partsOf('食べられなかった');

    expect(eat.text, '食べられなかった');
    expect(eat.entries.single.headword, '食べる');
    expect(eat.steps, isNotEmpty);
  });

  test('finds a word Ve joined with its ending by its dictionary form, '
      'where the dictionary lacks it as it stands', () async {
    final [quiet, room] = await partsOf('静かな部屋');

    expect(quiet.text, '静かな');
    expect(quiet.entries.single.headword, '静か');
    expect(room.entries.single.headword, '部屋');

    final [study] = await partsOf('勉強しなければならない');
    expect(study.text, '勉強しなければならない');
    expect(study.entries.single.headword, '勉強');
  });

  test('cuts a group the dictionary lacks into the longest words it holds, '
      'from token to token', () async {
    final parts = await partsOf('二十五歳です');

    expect(textsOf(parts), ['二十', '五', '歳', 'です']);
  });

  test(
    'offers the longer words running over a word into its neighbours',
    () async {
      final [mobile, phone, _, buy] = await partsOf('携帯電話を買った');

      expect(mobile.text, '携帯');
      expect(mobile.wider.single.text, '携帯電話');
      expect(phone.wider.single.text, '携帯電話');
      expect(phone.wider.single.start, 0);
      expect(buy.entries.single.headword, '買う');
    },
  );

  test(
    'leaves what is no word as text, never looking up romaji or meanings',
    () async {
      const sentence = 'OKだよ';
      final grouped = veWords(mecabTokens(sentence, mecabOutput[sentence]!));

      expect(analysedSentenceKeys(sentence, grouped), isNot(contains('OK')));
      expect(analysedSentenceKeys(sentence, grouped), isNot(contains('ok')));
      expect(textsOf(await partsOf(sentence)), ['(OK)', 'だ', 'よ']);
      expect(textsOf(await partsOf('「おはよう」と言った')), [
        '(「)',
        'おはよう',
        '(」)',
        'と',
        '言った',
      ]);
    },
  );

  test('keeps a name the dictionary lacks as text, and the suffix after it '
      'a word', () async {
    final parts = await partsOf('田中さんが来た');

    expect(textsOf(parts), ['(田中)', 'さん', 'が', '来た']);
    expect(parts.last.entries.single.headword, '来る');
  });

  test('places each part where it stands, characters beyond the basic plane '
      'counted as Dart counts them', () async {
    final [scold] = await partsOf('𠮟られた');

    expect(scold.text, '𠮟られた');
    expect(scold.start, 0);
    expect(scold.entries.single.headword, '𠮟る');

    final parts = await partsOf('食べて 寝た');
    expect(
      [for (final part in parts) (part.text, part.start)],
      [
        ('食べて', 0),
        (' ', 3),
        ('寝た', 4),
      ],
    );
  });

  test('asks for each stretch from token to token and each dictionary form, '
      'with the words they may be forms of', () {
    const sentence = '静かな部屋';
    final keys = analysedSentenceKeys(
      sentence,
      veWords(mecabTokens(sentence, mecabOutput[sentence]!)),
    );

    expect(keys, containsAll(['静か', '静かな', '静かな部屋', '部屋', 'な', 'な部屋']));
    expect(keys, isNot(contains('かな')), reason: 'no token starts there');
  });
}
