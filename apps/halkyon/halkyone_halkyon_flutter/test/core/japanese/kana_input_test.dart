import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_halkyon_flutter/src/core/japanese/kana_input.dart';

void main() {
  test('romaji become hiragana as far as they spell kana', () {
    expect(romajiToHiragana('taberu'), 'たべる');
    expect(romajiToHiragana('tab'), 'たb');
    expect(romajiToHiragana('kitte'), 'きって');
    expect(romajiToHiragana('matcha'), 'まっちゃ');
    expect(romajiToHiragana('shinbun'), 'しんぶn');
    expect(romajiToHiragana('shinbun', finished: true), 'しんぶん');
    expect(romajiToHiragana('konnnichiha'), 'こんにちは');
    expect(romajiToHiragana("kan'i"), 'かんい');
    expect(romajiToHiragana('toukyou'), 'とうきょう');
    expect(romajiToHiragana('si ti tu hu zi'), 'し ち つ ふ じ');
    expect(romajiToHiragana('Kaado'), 'かあど');
    expect(romajiToHiragana('ra-men'), 'らーめn');
    expect(romajiToHiragana('たべru'), 'たべる');
  });

  test('Hepburn as learners type it: a doubled n before a vowel or y is ん '
      'and the n-row, m before b, p and m is ん; keyboards spell ん before '
      "a vowel as n' or nn typed once more", () {
    expect(romajiToHiragana('onna'), 'おんな');
    expect(romajiToHiragana('minna'), 'みんな');
    expect(romajiToHiragana('konnichiwa'), 'こんにちわ');
    expect(romajiToHiragana('annai'), 'あんない');
    expect(romajiToHiragana('shinnyuusei'), 'しんにゅうせい');
    expect(romajiToHiragana('konnnichiha'), 'こんにちは');
    expect(romajiToHiragana("kon'ya"), 'こんや');
    expect(romajiToHiragana('kon’ya'), 'こんや');
    expect(romajiToHiragana('shimbun', finished: true), 'しんぶん');
    expect(romajiToHiragana('tempura'), 'てんぷら');
    expect(romajiToHiragana('tsudzuku'), 'つづく');
    // A last nn waits for the next letter, unless that was the last.
    expect(romajiToHiragana('onn'), 'おnn');
    expect(romajiToHiragana('honn', finished: true), 'ほん');
  });

  test('a typed reading counts in each way it can be read: macrons as two '
      'vowels either way; a reading field may give several', () {
    expect(typedReadings('tōkyō'), contains('とうきょう'));
    expect(typedReadings('ōkii'), contains('おおきい'));
    expect(typedReadings('タベル'), {'たべる'});
    expect(givenReadings('いく、ゆく'), {'いく', 'ゆく'});
    expect(givenReadings(' カード '), {'かーど'});
  });

  test('katakana count as hiragana', () {
    expect(katakanaToHiragana('タベル'), 'たべる');
    expect(katakanaToHiragana('ラーメン'), 'らーめん');
  });

  test("typing turns romaji into kana, leaving the device's own Japanese "
      'input alone', () {
    const formatter = KanaInputFormatter();
    final typed = formatter.formatEditUpdate(
      TextEditingValue.empty,
      const TextEditingValue(text: 'tabe'),
    );
    expect(typed.text, 'たべ');
    expect(typed.selection, const TextSelection.collapsed(offset: 2));

    // Typed in the middle, the caret stays after what was typed there.
    final middle = formatter.formatEditUpdate(
      TextEditingValue.empty,
      const TextEditingValue(
        text: 'たkaべ',
        selection: TextSelection.collapsed(offset: 3),
      ),
    );
    expect(middle.text, 'たかべ');
    expect(middle.selection, const TextSelection.collapsed(offset: 2));

    const composing = TextEditingValue(
      text: 'tabe',
      composing: TextRange(start: 0, end: 4),
    );
    expect(
      formatter.formatEditUpdate(TextEditingValue.empty, composing),
      composing,
    );
  });
}
