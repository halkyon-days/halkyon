import 'package:halkyone_content/rich_text.dart';
import 'package:test/test.dart';

void main() {
  /// The blocks [markdown] reads as.
  List<Object?> blocks(String markdown) =>
      (RichMarkdown.read(markdown).editorJson['document']!
              as Map<String, Object?>)['children']!
          as List<Object?>;

  RichContent page(List<Map<String, Object?>> children) => RichContent({
    'document': {'type': 'page', 'children': children},
  });

  Map<String, Object?> paragraph(List<Map<String, Object?>> delta) => {
    'type': 'paragraph',
    'data': {'delta': delta},
  };

  /// [markdown] read and written again comes out as it was.
  void roundTrips(String markdown) =>
      expect(RichMarkdown.write(RichMarkdown.read(markdown)), markdown);

  group('reading', () {
    test('paragraphs, headings and formats within a line', () {
      expect(
        blocks('# Title\n\nSome **bold**, *italic*, ~~gone~~ and `code`.'),
        [
          {
            'type': 'heading',
            'data': {
              'level': 1,
              'delta': [
                {'insert': 'Title'},
              ],
            },
          },
          paragraph([
            {'insert': 'Some '},
            {
              'insert': 'bold',
              'attributes': {'bold': true},
            },
            {'insert': ', '},
            {
              'insert': 'italic',
              'attributes': {'italic': true},
            },
            {'insert': ', '},
            {
              'insert': 'gone',
              'attributes': {'strikethrough': true},
            },
            {'insert': ' and '},
            {
              'insert': 'code',
              'attributes': {'code': true},
            },
            {'insert': '.'},
          ]),
        ],
      );
    });

    test('a line break with a backslash; a lone newline is a space', () {
      expect(blocks('one\\\ntwo\nthree'), [
        paragraph([
          {'insert': 'one\ntwo three'},
        ]),
      ]);
    });

    test('links, with formats inside them', () {
      expect(blocks('[the **docs**](https://docs.serverpod.dev/)'), [
        paragraph([
          {
            'insert': 'the ',
            'attributes': {'href': 'https://docs.serverpod.dev/'},
          },
          {
            'insert': 'docs',
            'attributes': {'href': 'https://docs.serverpod.dev/', 'bold': true},
          },
        ]),
      ]);
    });

    test('code blocks keep their language, as the editor names it', () {
      expect(blocks('```dart\nvoid main() {}\n```'), [
        {
          'type': codeBlockType,
          'data': {
            'delta': [
              {'insert': 'void main() {}'},
            ],
            codeLanguageKey: 'dart',
          },
        },
      ]);
    });

    test('lists, nested, numbered from where they start, and tasks', () {
      expect(blocks('- a\n  - b\n\n3. c\n4. d\n\n- [x] done\n- [ ] not'), [
        {
          'type': 'bulleted_list',
          'data': {
            'delta': [
              {'insert': 'a'},
            ],
          },
          'children': [
            {
              'type': 'bulleted_list',
              'data': {
                'delta': [
                  {'insert': 'b'},
                ],
              },
            },
          ],
        },
        {
          'type': 'numbered_list',
          'data': {
            'number': 3,
            'delta': [
              {'insert': 'c'},
            ],
          },
        },
        {
          'type': 'numbered_list',
          'data': {
            'delta': [
              {'insert': 'd'},
            ],
          },
        },
        {
          'type': 'todo_list',
          'data': {
            'checked': true,
            'delta': [
              {'insert': 'done'},
            ],
          },
        },
        {
          'type': 'todo_list',
          'data': {
            'checked': false,
            'delta': [
              {'insert': 'not'},
            ],
          },
        },
      ]);
    });

    test("Halkyon's own: callouts, formulas, readings, scripts", () {
      expect(
        blocks(
          '> [!tip]- Remember\n> Endpoints are **classes**.\n\n'
          '```math\ne^{i\\pi} + 1 = 0\n```\n\n'
          r'{漢字|かんじ}, H<sub>2</sub>O, x<sup>2</sup>, <u>this</u>, $a^2$',
        ),
        [
          {
            'type': calloutBlockType,
            'data': {
              calloutKindKey: 'tip',
              calloutTitleKey: 'Remember',
              calloutFoldedKey: true,
            },
            'children': [
              paragraph([
                {'insert': 'Endpoints are '},
                {
                  'insert': 'classes',
                  'attributes': {'bold': true},
                },
                {'insert': '.'},
              ]),
            ],
          },
          {
            'type': mathBlockType,
            'data': {mathFormulaKey: r'e^{i\pi} + 1 = 0'},
          },
          paragraph([
            {
              'insert': '漢字',
              'attributes': {rubyKey: 'かんじ'},
            },
            {'insert': ', H'},
            {
              'insert': '2',
              'attributes': {'subscript': true},
            },
            {'insert': 'O, x'},
            {
              'insert': '2',
              'attributes': {'superscript': true},
            },
            {'insert': ', '},
            {
              'insert': 'this',
              'attributes': {'underline': true},
            },
            {'insert': ', '},
            {
              'insert': 'a^2',
              'attributes': {inlineMathKey: true},
            },
          ]),
        ],
      );
    });

    test('dollars of prices stay text', () {
      expect(blocks(r'It costs $5 and $10.'), [
        paragraph([
          {'insert': r'It costs $5 and $10.'},
        ]),
      ]);
    });

    test('images, videos, tables, dividers and empty paragraphs', () {
      expect(
        blocks(
          '![](asset:0190)\n\n'
          '![Intro](https://www.youtube.com/watch?v=abcdefghijk&t=30s)\n\n'
          '| A | B |\n| --- | --- |\n| 1 | **2** |\n\n'
          '---\n\n<br>',
        ),
        [
          {
            'type': 'image',
            'data': {'url': 'asset:0190', 'align': 'center'},
          },
          {
            'type': youtubeBlockType,
            'data': {
              youtubeVideoKey: 'abcdefghijk',
              youtubeStartKey: 30,
              youtubeCaptionKey: 'Intro',
            },
          },
          {
            'type': 'table',
            'data': {'colsLen': 2, 'rowsLen': 2},
            'children': [
              for (final (column, row, delta) in [
                (
                  0,
                  0,
                  [
                    {'insert': 'A'},
                  ],
                ),
                (
                  0,
                  1,
                  [
                    {'insert': '1'},
                  ],
                ),
                (
                  1,
                  0,
                  [
                    {'insert': 'B'},
                  ],
                ),
                (
                  1,
                  1,
                  [
                    {
                      'insert': '2',
                      'attributes': {'bold': true},
                    },
                  ],
                ),
              ])
                {
                  'type': 'table/cell',
                  'data': {'colPosition': column, 'rowPosition': row},
                  'children': [paragraph(delta)],
                },
            ],
          },
          {'type': 'divider'},
          paragraph(const []),
        ],
      );
    });

    test('a block fenced as halkyon is the JSON it holds', () {
      expect(
        blocks(
          '```halkyon\n{"type": "study_button", "data": {"studyset": "s1"}}\n```',
        ),
        [
          {
            'type': studyButtonBlockType,
            'data': {studyButtonStudysetKey: 's1'},
          },
        ],
      );
    });

    test('refuses what it would lose, saying what', () {
      Matcher refusal(String about) => throwsA(
        isA<RichMarkdownRefused>().having(
          (refusal) => refusal.reason,
          'reason',
          contains(about),
        ),
      );
      expect(() => blocks('<div>x</div>'), refusal('HTML'));
      expect(() => blocks('a <span>b</span>'), refusal('HTML'));
      expect(() => blocks('text ![](asset:1) text'), refusal('within a line'));
      expect(() => blocks('```halkyon\nnot json\n```'), refusal('no JSON'));
      expect(() => blocks('```halkyon\n[1]\n```'), refusal('"type"'));
      expect(() => blocks('a[^1]\n\n[^1]: note'), refusal('Footnotes'));
    });

    test('an autolink and an address in angle brackets stay links', () {
      expect(blocks('<https://serverpod.dev>'), [
        paragraph([
          {
            'insert': 'https://serverpod.dev',
            'attributes': {'href': 'https://serverpod.dev'},
          },
        ]),
      ]);
    });
  });

  group('writing', () {
    test('Markdown written as the editor reads it comes out as it was', () {
      roundTrips('# Endpoints\n\nAn **endpoint** is a *class*.');
      roundTrips('- a\n  - b\n- c\n\n1. one\n2. two');
      roundTrips('- [x] done\n- [ ] not');
      roundTrips('> quoted\n>\n> - a list in it');
      roundTrips('> [!warning] Careful\n> Never edit generated code.');
      roundTrips('```dart\nclass A {}\n```\n\n```math\nx^2\n```');
      roundTrips('| A | B |\n| --- | --- |\n| 1 | 2 |');
      roundTrips(r'{漢字|かんじ} and $x$ and H<sub>2</sub>O');
      roundTrips('[the **docs**](https://docs.serverpod.dev/)');
      roundTrips('![](asset:0190)\n\n---\n\n<br>');
      roundTrips('![Intro](https://www.youtube.com/watch?v=abcdefghijk&t=30s)');
    });

    test('text Markdown would read as its own is escaped', () {
      final content = page([
        paragraph([
          {'insert': r'1. not a list, *not* bold, a_b, [x], $5, {a|b} & <c>'},
        ]),
      ]);
      final markdown = RichMarkdown.write(content);
      expect(markdown, startsWith(r'1\. not a list, \*not\* bold'));
      expect(RichMarkdown.read(markdown), content);
    });

    test('formats meeting at spaces move the spaces outside', () {
      final content = page([
        paragraph([
          {
            'insert': 'bold ',
            'attributes': {'bold': true},
          },
          {
            'insert': 'both',
            'attributes': {'bold': true, 'italic': true},
          },
          {'insert': ' plain'},
        ]),
      ]);
      expect(RichMarkdown.write(content), '**bold *both*** plain');
      expect(RichMarkdown.read(RichMarkdown.write(content)), content);
    });

    test('numbers a list on from where it starts', () {
      final content = page([
        for (final (text, number) in [('c', 3), ('d', null)])
          {
            'type': 'numbered_list',
            'data': {
              'delta': [
                {'insert': text},
              ],
              'number': number,
            },
          },
      ]);
      expect(RichMarkdown.write(content), '3. c\n4. d');
    });

    test("what Markdown can't say goes as the block's JSON, so nothing is "
        'lost', () {
      final content = page([
        {
          'type': studyButtonBlockType,
          'data': {studyButtonStudysetKey: 's1', studyButtonLabelKey: 'Go'},
        },
        {
          'type': 'paragraph',
          'data': {
            'align': 'center',
            'delta': [
              {'insert': 'centred'},
            ],
          },
        },
        paragraph([
          {
            'insert': 'red',
            'attributes': {'font_color': '0xffff0000'},
          },
        ]),
        {
          'type': 'image',
          'data': {'url': 'asset:1', 'pdf': 'p1', 'page': 3},
        },
      ]);
      final markdown = RichMarkdown.write(content);
      expect(markdown, contains('```halkyon\n'));
      expect(RichMarkdown.read(markdown), content);
    });

    test('a table as the editor sizes it is written as a table', () {
      final content = page([
        {
          'type': 'table',
          'data': {
            'colsLen': 1,
            'rowsLen': 2,
            'colDefaultWidth': 160.0,
            'rowDefaultHeight': 40.0,
            'colMinimumWidth': 40.0,
          },
          'children': [
            for (final (row, text) in [(0, 'Head'), (1, 'Cell')])
              {
                'type': 'table/cell',
                'data': {'colPosition': 0, 'rowPosition': row, 'width': 80.0},
                'children': [
                  paragraph([
                    {'insert': text},
                  ]),
                ],
              },
          ],
        },
      ]);
      expect(RichMarkdown.write(content), '| Head |\n| --- |\n| Cell |');
    });

    test('an image the editor centred, with sizes unset, is an image', () {
      expect(
        RichMarkdown.write(
          page([
            {
              'type': 'image',
              'data': {
                'url': 'asset:1',
                'align': 'center',
                'width': null,
                'height': null,
              },
            },
          ]),
        ),
        '![](asset:1)',
      );
    });

    test('nothing for empty content', () {
      expect(RichMarkdown.write(RichContent.empty()), '');
      expect(RichMarkdown.read(''), page(const []));
    });
  });
}
