import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_halkyon_core/feature/pdf_source/model/pdf_source.dart';
import 'package:halkyone_halkyon_flutter/src/feature/pdf_source/data/markdown_document.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  // Eleven blocks: a heading, a paragraph, two items of a list, a code
  // block holding a `#` line, then another heading and five more.
  const markdown = '''
# Kana

Hiragana first.

- あ
- い

```
# not a heading
```

# Particles

は marks the topic.

が marks the subject.

## Topic and subject

Both at once.

The end.
''';

  test('reads in 100 parts, a part of each block by where it stands', () {
    final document = MarkdownDocument(markdown);

    expect(document.pageCount, markdownParts);
    expect(document.blockCount, 11);
    expect(document.partOf(0), 1);
    expect(document.partOf(5), 46);
    expect(document.partOf(10), 91);
    expect(document.firstBlockOf(46), 5);
    expect(document.firstBlockOf(47), 6);
    expect(document.firstBlockOf(100), 10);
  });

  test('its chapters are its top-level headings, the outermost level it '
      'has, not lines in code', () async {
    expect(await MarkdownDocument(markdown).chapters(), [
      (title: 'Kana', page: 1),
      (title: 'Particles', page: 46),
    ]);
    expect(
      await MarkdownDocument(
        '## Kana\n\nあ\n\n### Hiragana\n\n## Kanji\n',
      ).chapters(),
      [(title: 'Kana', page: 1), (title: 'Kanji', page: 76)],
    );
    expect(await MarkdownDocument('Just text.').chapters(), isEmpty);
  });

  test("a part's text is that of its blocks, code as written; a part "
      'without a block of its own has none', () async {
    final document = MarkdownDocument(markdown);

    expect(await document.pageText(1), 'Kana');
    expect(await document.pageText(19), 'あ');
    expect(await document.pageText(37), '# not a heading');
    expect(await document.pageText(46), 'Particles');
    expect(await document.pageText(2), isEmpty);
    expect(await document.pageText(101), isEmpty);
    expect(await document.renderRegion(1, Rect.zero), isNull);
  });
}
