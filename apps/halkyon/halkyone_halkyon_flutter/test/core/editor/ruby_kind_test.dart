import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:halkyone_halkyon_flutter/src/core/editor/ruby.dart';

/// A line of [base] with [reading] above it.
RichContent _readOver(String base, String reading) => RichContent({
  'document': {
    'type': 'page',
    'children': [
      {
        'type': 'paragraph',
        'data': {
          'delta': [
            {
              'insert': base,
              'attributes': {rubyKey: reading},
            },
          ],
        },
      },
    ],
  },
});

/// What readings are, by what they are written in (the developer's, 17 Nov
/// 2026): kana furigana, zhuyin's signs zhuyin, Hangul Korean readings,
/// Latin letters pinyin, anything else text above.
void main() {
  test('kana are furigana', () {
    expect(rubyKindOf(_readOver('漢字', 'かんじ')), RubyKind.furigana);
  });

  test("zhuyin's signs are zhuyin", () {
    expect(rubyKindOf(_readOver('你好', 'ㄋㄧˇ ㄏㄠˇ')), RubyKind.zhuyin);
  });

  test('Hangul is a Korean reading', () {
    expect(rubyKindOf(_readOver('漢字', '한자')), RubyKind.hangul);
  });

  test('Latin letters are pinyin', () {
    expect(rubyKindOf(_readOver('汉字', 'hànzì')), RubyKind.pinyin);
  });

  test('anything else is text above', () {
    expect(rubyKindOf(_readOver('word', '—')), RubyKind.any);
  });
}
