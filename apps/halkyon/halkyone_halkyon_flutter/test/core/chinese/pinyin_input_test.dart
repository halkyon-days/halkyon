import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_halkyon_flutter/src/core/chinese/pinyin_input.dart';

void main() {
  test('tone numbers become tone marks: on a or e, on the o of ou, else on '
      'the last vowel; ü typed as v or u:; the neutral tone unmarked', () {
    expect(withToneMarks('ni3hao3'), 'nǐhǎo');
    expect(withToneMarks('xue2xi2'), 'xuéxí');
    expect(withToneMarks('dou1'), 'dōu');
    expect(withToneMarks('gui4'), 'guì');
    expect(withToneMarks('liu2'), 'liú');
    expect(withToneMarks('lv4'), 'lǜ');
    expect(withToneMarks('nu:3'), 'nǚ');
    expect(withToneMarks('ma5'), 'ma');
    expect(withToneMarks('Bei3jing1'), 'Běijīng');
    expect(withToneMarks('xuéxí'), 'xuéxí');
  });

  test('pinyin compares with its tones, whatever its case, spaces and '
      'numbers', () {
    expect(pinyinKey('Xué xí'), 'xuéxí');
    expect(pinyinKey('xue2 xi2'), 'xuéxí');
    expect(pinyinKey("Xi1'an1"), 'xīān');
    expect(givenPinyin('xíng, háng'), {'xíng', 'háng'});
    expect(givenPinyin('xíng').contains(pinyinKey('xing2')), isTrue);
    expect(givenPinyin('xíng').contains(pinyinKey('xing1')), isFalse);
  });

  test("a saying's comma is part of its reading, as CC-CEDICT writes it "
      'between spaces; a comma after a reading separates readings', () {
    final saying = givenPinyin('bù pà màn , jiù pà zhàn');

    expect(saying.contains(pinyinKey('bu4 pa4 man4 jiu4 pa4 zhan4')), isTrue);
    expect(saying.contains(pinyinKey('bu4pa4man4, jiu4pa4zhan4')), isTrue);
    expect(saying.contains(pinyinKey('bu4 pa4 man4')), isFalse);
    expect(saying.contains(pinyinKey('jiu4 pa4 zhan4')), isFalse);
    expect(givenPinyin('xíng，háng'), {'xíng', 'háng'});
  });

  test("pinyin is told from kana and from words' own letters", () {
    expect(isPinyin('xué xí', language: 'zh'), isTrue);
    expect(isPinyin('shuō', language: 'zh'), isTrue);
    expect(isPinyin('たべる', language: 'zh'), isFalse);
    expect(isPinyin('가치', language: 'zh'), isFalse);
    expect(isPinyin('', language: 'zh'), isFalse);
  });

  test('a proper noun, capitalised with its tone mark, is pinyin too', () {
    expect(isPinyin('Ōu zhōu', language: 'zh'), isTrue);
    expect(isPinyin('Ào mén', language: 'zh'), isTrue);
    expect(isPinyin('É yǔ', language: 'zh'), isTrue);
    expect(isPinyin('Lǘ', language: 'zh'), isTrue);
    expect(givenPinyin('Ōu zhōu').contains(pinyinKey('ou1zhou1')), isTrue);
  });

  test("only a Chinese word's reading is pinyin, in any script or region; "
      "a Japanese word's romaji is not", () {
    expect(isPinyin('xué xí', language: 'zh-Hans'), isTrue);
    expect(isPinyin('xué xí', language: 'zh-Hant-TW'), isTrue);
    expect(isPinyin('Tōkyō', language: 'ja'), isFalse);
    expect(isPinyin('toukyou', language: 'ja'), isFalse);
    expect(isPinyin('xué xí', language: null), isFalse);
  });

  test('typing turns a syllable and its tone into the marked syllable, the '
      'caret where it was typed', () {
    const formatter = PinyinInputFormatter();
    final value = formatter.formatEditUpdate(
      const TextEditingValue(text: 'ni'),
      const TextEditingValue(
        text: 'ni3',
        selection: TextSelection.collapsed(offset: 3),
      ),
    );

    expect(value.text, 'nǐ');
    expect(value.selection, const TextSelection.collapsed(offset: 2));
  });
}
