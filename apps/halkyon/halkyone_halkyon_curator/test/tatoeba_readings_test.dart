import 'dart:convert';
import 'dart:io';

import 'package:halkyone_halkyon_curator/src/sources/tatoeba_readings.dart';
import 'package:test/test.dart';

void main() {
  Stream<String> lines(String fixture) =>
      File('test/fixtures/$fixture')
          .openRead()
          .transform(utf8.decoder)
          .transform(const LineSplitter());

  group('Japanese', () {
    test('a reading over each kanji where Tatoeba gives one each, over the '
        'whole word where it gives one for all', () {
      expect(rubyOf('ja', '僕は脚本家で食べる。', '[僕|ぼく]は[脚本|きゃく|ほん][家|か]で[食|た]べる。'), [
        (0, 1, 'ぼく'),
        (2, 3, 'きゃく'),
        (3, 4, 'ほん'),
        (4, 5, 'か'),
        (6, 7, 'た'),
      ]);
      expect(rubyOf('ja', '一人いくら？', '[一人|ひとり]いくら？'), [(0, 2, 'ひとり')]);
    });

    test('none for a transcription of another sentence than the example, '
        'nor for one without any reading', () {
      expect(rubyOf('ja', '僕は行く。', '[俺|おれ]は[行|い]く。'), isNull);
      expect(rubyOf('ja', 'ごめん。', 'ごめん。'), isNull);
      expect(rubyOf('ja', '僕。', '[僕|ぼく。'), isNull);
    });
  });

  group('Chinese', () {
    test('pinyin with tone marks over each word, its syllables counted '
        "against the sentence's characters, whichever script", () {
      expect(rubyOf('zh', '我学习。', 'Wo3 xue2xi2.'), [
        (0, 1, 'wǒ'),
        (1, 3, 'xuéxí'),
      ]);
      expect(rubyOf('zh', '您學習嗎？', 'Nin2 xue2xi2 ma5?'), [
        (0, 1, 'nín'),
        (1, 3, 'xuéxí'),
        (3, 4, 'ma'),
      ]);
      expect(rubyOf('zh', '我妹妹去了', 'wo3 mei4mei5 qu4 le5'), [
        (0, 1, 'wǒ'),
        (1, 3, 'mèimei'),
        (3, 4, 'qù'),
        (4, 5, 'le'),
      ]);
    });

    test('marks the vowel pinyin marks: a or e first, the o of ou, else the '
        'last; ü written u: or v', () {
      expect(rubyOf('zh', '好够对女绿', 'hao3 gou4 dui4 nu:3 lv4'), [
        (0, 1, 'hǎo'),
        (1, 2, 'gòu'),
        (2, 3, 'duì'),
        (3, 4, 'nǚ'),
        (4, 5, 'lǜ'),
      ]);
    });

    test("none where the syllables don't match the characters in number", () {
      expect(rubyOf('zh', '我有3个', 'wo3 you3 san1 ge4'), isNull);
      expect(rubyOf('zh', '我学习', 'wo3 xue2'), isNull);
    });
  });

  test('another language has none', () {
    expect(rubyOf('ko', '집', 'jip'), isNull);
  });

  test("reads Tatoeba's transcriptions of one script, those no one wrote or "
      'checked (MeCab, or the automatic pinyin) unreviewed', () async {
    final japanese = await readTatoebaTranscriptions(
      lines('tatoeba-jpn_transcriptions.tsv'),
    );
    expect(japanese[193344], (
      text: 'もっと[果物|くだ|もの]を[食|た]べるべきです。',
      reviewed: true,
    ));
    expect(japanese[81964]?.reviewed, isFalse);

    final chinese = await readTatoebaTranscriptions(
      lines('tatoeba-cmn_transcriptions.tsv'),
    );
    expect(chinese.keys, unorderedEquals([750344, 332662, 4456365, 333376]));
    expect(chinese[750344], (text: 'Wo3 xue2xi2.', reviewed: false));
    expect(chinese[332662]?.reviewed, isTrue);
  });

  test("puts readings on a dictionary's examples by their Tatoeba ID, those "
      'unreviewed marked, other lines as they were', () async {
    final header = jsonEncode({
      'format': 'halkyon-dictionary',
      'language': 'zh-Hans',
      'credits': <Object?>[],
    });
    String entry(List<Map<String, Object?>> examples) => jsonEncode({
      'headword': '学习',
      'entry': {
        'senses': [
          {
            'gloss': ['to learn'],
            'examples': examples,
          },
          {
            'gloss': ['study'],
            'examples': [
              {'text': '学习', 'zh-Hans': '您学习吗？', 'tatoeba': '332662'},
            ],
          },
        ],
      },
    });
    final written = [
      for (final line in await withTatoebaReadings(
        Stream.fromIterable([
          header,
          entry([
            {
              'text': '学习',
              'zh-Hans': '我学习。',
              'en': 'I study.',
              'tatoeba': 750344,
            },
            {'text': '学习', 'zh-Hans': '我学。', 'tatoeba': 4456365},
            {'text': '学习', 'zh-Hans': '我学习。'},
          ]),
        ]),
        {
          750344: (text: 'Wo3 xue2xi2.', reviewed: false),
          332662: (text: 'Nin2 xue2xi2 ma5?', reviewed: true),
          4456365: (text: 'Ta1 xue2xi2 shu4xue2', reviewed: false),
        },
      ).toList())
        jsonDecode(line) as Map<String, Object?>,
    ];

    expect(written.first, jsonDecode(header));
    final senses = (written[1]['entry']! as Map)['senses']! as List;
    final [first, second, third] = (senses[0] as Map)['examples']! as List;
    expect(first, {
      'text': '学习',
      'zh-Hans': '我学习。',
      'en': 'I study.',
      'tatoeba': 750344,
      'ruby': [
        [0, 1, 'wǒ'],
        [1, 3, 'xuéxí'],
      ],
      'rubyUnreviewed': true,
    });
    expect(second, isNot(contains('ruby')));
    expect(third, isNot(contains('ruby')));
    final [other] = (senses[1] as Map)['examples']! as List;
    expect((other as Map)['ruby'], [
      [0, 1, 'nín'],
      [1, 3, 'xuéxí'],
      [3, 4, 'ma'],
    ]);
    expect(other, isNot(contains('rubyUnreviewed')));
  });
}
