import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:halkyone_halkyon_flutter/src/core/editor/rich_content_markdown.dart';

void main() {
  RichContent document(List<Map<String, Object?>> blocks) => RichContent({
    'document': {'type': 'page', 'children': blocks},
  });

  Map<String, Object?> text(
    String type,
    List<Map<String, Object?>> delta, [
    Map<String, Object?> data = const {},
  ]) => {
    'type': type,
    'data': {...data, 'delta': delta},
  };

  Map<String, Object?> plain(String type, String insert) => text(type, [
    {'insert': insert},
  ]);

  final texts = (
    sound: 'Sound',
    video: 'YouTube video',
    spoiler: 'Spoiler',
    calloutName: (Object? kind) => kind == 'tip' ? 'Tip' : 'Note',
    unavailable: 'not on this device',
  );

  String markdown(List<Map<String, Object?>> blocks) => richContentToMarkdown(
    document(blocks),
    texts: texts,
    linkTo: (assetId) => assetId == 'gone' ? null : 'files/$assetId.bin',
  );

  test('sets paragraphs apart by a blank line, keeping their marks', () {
    expect(
      markdown([
        text('paragraph', [
          {
            'insert': 'hola',
            'attributes': {'bold': true},
          },
          {'insert': ' means hello'},
        ]),
        plain('paragraph', 'adiós means goodbye'),
      ]),
      '**hola** means hello\n\nadiós means goodbye',
    );
  });

  test('writes headings and lists as Markdown does', () {
    expect(
      markdown([
        text(
          'heading',
          [
            {'insert': 'Greetings'},
          ],
          {'level': 2},
        ),
        plain('bulleted_list', 'hola'),
        plain('numbered_list', 'adiós'),
      ]),
      '## Greetings\n\n* hola\n\n1. adiós',
    );
  });

  test('sets formulas between dollars, within a line and as a block', () {
    expect(
      markdown([
        text('paragraph', [
          {'insert': 'Area: '},
          {
            'insert': r'\pi r^2',
            'attributes': {'math': true},
          },
        ]),
        {
          'type': 'math',
          'data': {'formula': 'E = mc^2'},
        },
      ]),
      'Area: \$\\pi r^2\$\n\n\$\$\nE = mc^2\n\$\$',
    );
  });

  test("writes furigana as HTML's ruby", () {
    expect(
      markdown([
        text('paragraph', [
          {
            'insert': '漢字',
            'attributes': {'ruby': 'かんじ'},
          },
          {'insert': 'を読む'},
        ]),
      ]),
      '<ruby>漢字<rt>かんじ</rt></ruby>を読む',
    );
  });

  test('writes a reading once over text formatted in parts, each part '
      'keeping its marks; the reading as HTML text', () {
    expect(
      markdown([
        text('paragraph', [
          {
            'insert': '漢',
            'attributes': {'ruby': 'か<ん>じ', 'bold': true},
          },
          {
            'insert': '字',
            'attributes': {'ruby': 'か<ん>じ'},
          },
        ]),
      ]),
      '<ruby>**漢**字<rt>か&lt;ん&gt;じ</rt></ruby>',
    );
  });

  test('escapes what Markdown would read as its own syntax; code as it '
      'is, and blank lines kept in code blocks', () {
    expect(
      markdown([
        plain('paragraph', '1990. A *star* was _born_ <here> | there'),
        text('paragraph', [
          {
            'insert': 'a*b',
            'attributes': {'code': true},
          },
        ]),
        plain('paragraph', 'Fill in: ___'),
      ]),
      [
        r'1990\. A \*star\* was \_born\_ \<here\> \| there',
        '`a*b`',
        r'Fill in: \_\_\_',
      ].join('\n\n'),
    );
  });

  group("code (Halkyon's ADR 0062, D7)", () {
    Map<String, Object?> code(String source, [String? language]) => text(
      'code',
      [
        {'insert': source},
      ],
      {
        'language': ?language,
      },
    );

    test('is fenced with its language, as written', () {
      expect(
        markdown([
          code('if (a < b) {\n\n\n\n  *c*();\n}', 'dart'),
          plain('paragraph', 'After'),
          code('x'),
        ]),
        '```dart\nif (a < b) {\n\n\n\n  *c*();\n}\n```\n\nAfter\n\n```\nx\n```',
      );
    });

    test('by a longer fence than any in it, also within a callout', () {
      const source = 'Use\n```\nfences\n\n\n```';
      expect(markdown([code(source)]), '````\n$source\n````');
      expect(
        markdown([
          {
            'type': 'callout',
            'data': {'kind': 'tip'},
            'children': [code('a\nb', 'python')],
          },
        ]),
        '> **Tip**\n>\n> ```python\n> a\n> b\n> ```',
      );
    });

    test('empty is left out', () {
      expect(markdown([code(' '), plain('paragraph', 'After')]), 'After');
    });

    test('fenced and indented code read as code, the language as it is '
        'usually called', () {
      expect(
        markdownToRichDocument(
          'Before\n\n```py\nprint(1)\n\nprint(2)\n```\n\n    indented\n',
        ).toRichContent(),
        document([
          plain('paragraph', 'Before'),
          code('print(1)\n\nprint(2)', 'python'),
          code('indented'),
        ]),
      );
    });

    test('a round trip through Markdown changes nothing', () {
      final content = document([code('a\n```\n  b', 'rust')]);
      expect(
        markdownToRichDocument(
          richContentToMarkdown(
            content,
            texts: texts,
            linkTo: (assetId) => null,
          ),
        ).toRichContent(),
        content,
      );
    });
  });

  test("links the person's images and sounds to their files, other images "
      'to where they are', () {
    expect(
      markdown([
        {
          'type': 'image',
          'data': {'url': assetUrl('cat')},
        },
        {
          'type': 'image',
          'data': {'url': 'https://example.org/dog.png'},
        },
        {
          'type': 'audio',
          'data': {'url': assetUrl('meow')},
        },
      ]),
      '![](files/cat.bin)\n\n![](https://example.org/dog.png)\n\n'
      '[Sound](files/meow.bin)',
    );
  });

  test("says so where a file of the person can't be had", () {
    expect(
      markdown([
        {
          'type': 'image',
          'data': {'url': assetUrl('gone')},
        },
        {
          'type': 'audio',
          'data': {'url': assetUrl('gone')},
        },
      ]),
      '*(not on this device)*\n\n*(Sound: not on this device)*',
    );
  });

  test('links a YouTube video at where it starts, named by its caption', () {
    expect(
      markdown([
        {
          'type': 'youtube',
          'data': {'video': 'dQw4w9WgXcQ', 'start': 90, 'caption': 'Song'},
        },
        {
          'type': 'youtube',
          'data': {'video': 'dQw4w9WgXcQ'},
        },
      ]),
      '[Song](https://www.youtube.com/watch?v=dQw4w9WgXcQ&t=90s)\n\n'
      '[YouTube video](https://www.youtube.com/watch?v=dQw4w9WgXcQ)',
    );
  });

  test('quotes a callout under its title or its kind, and folds a spoiler '
      'away', () {
    expect(
      markdown([
        {
          'type': 'callout',
          'data': {'kind': 'tip'},
          'children': [
            plain('paragraph', 'Say it twice.'),
            plain('paragraph', 'Then once more.'),
          ],
        },
        plain('spoiler', 'The h is silent.'),
      ]),
      '> **Tip**\n>\n> Say it twice.\n>\n> Then once more.\n\n'
      '<details><summary>Spoiler</summary>\n\nThe h is silent.\n\n</details>',
    );
  });

  test('leaves out what means nothing outside the app: study buttons, and '
      'blocks of a newer app', () {
    expect(
      markdown([
        plain('paragraph', 'Before'),
        {
          'type': 'study_button',
          'data': {'label': 'Study'},
        },
        {'type': 'hologram', 'data': <String, Object?>{}},
        plain('paragraph', 'After'),
      ]),
      'Before\n\nAfter',
    );
  });
}
