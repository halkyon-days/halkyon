import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:halkyone_halkyon_core/core/citation/model/source.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/data/learning_path_repository.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/model/exercise.dart';
import 'package:halkyone_halkyon_core/testing.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/feature/learning_path/data/path_import.dart';
import 'package:halkyone_halkyon_flutter/src/feature/learning_path/widget/path_import_texts.dart';
import 'package:material_ui/material_ui.dart';

const _lesson = '''
{
  "path": {
    "title": "Particles",
    "secondary_title": "助詞",
    "description": "は, が and を",
    "steps": [
      { "title": "Read", "type": "info", "content": [
        { "type": "heading", "level": 2, "text": "Topic" },
        { "type": "paragraph", "runs": [
          { "text": "は marks " },
          { "text": "the topic", "bold": true },
          { "text": ", see " },
          { "text": "the guide", "link": "https://guidetojapanese.org" },
          { "math": "x_1" } ] },
        { "type": "bulleted_list", "items": ["one", { "runs": [{ "text": "two", "italic": true }] }] },
        { "type": "image", "src": "https://example.org/x.png", "alt": "A cat" },
        { "type": "lottie", "src": "https://example.org/x.json" },
        { "type": "math", "formula": "x^2" }
      ] },
      { "title": "One", "type": "single_choice", "content": [],
        "options": ["は", "が"], "correct_option_index": 0,
        "correct_feedback": [{ "type": "paragraph", "text": "Yes." }],
        "incorrect_feedback": [{ "type": "paragraph", "text": "No." }] },
      { "title": "All", "type": "multiple_choice", "content": [],
        "options": ["は", "が", "を"], "correct_option_indices": [0, 2] },
      { "title": "Sort", "type": "drag_and_drop", "content": [],
        "items": ["は", "が"], "targets": ["Topic", "Subject"],
        "correct_pairing": { "0": [0], "1": [1] } },
      { "title": "Fill", "type": "fill_in_the_blank", "content": [],
        "passage": "私___学生です。", "blanks": ["は"] }
    ]
  }
}
''';

Map<String, Object?> paragraph(List<Map<String, Object?>> delta) => {
  'type': 'paragraph',
  'data': {'delta': delta},
};

void main() {
  test("a step's first heading repeating its title is left out of its "
      'text, as the title shows above it', () {
    final parsed = parsePathImport('''
{ "path": { "title": "Kanji", "steps": [
  { "title": "What is Kanji?", "type": "info", "content": [
    { "type": "heading", "level": 1, "text": "What is Kanji?" },
    { "type": "paragraph", "text": "In Japanese…" } ] },
  { "title": "Readings", "type": "info", "content": [
    { "type": "heading", "level": 1, "text": "On and kun" },
    { "type": "paragraph", "text": "Two kinds." } ] }
] } }''');

    final [first, second] = parsed.steps;
    expect(first.content.body.plainText, 'In Japanese…');
    expect(second.content.body.plainText, 'On and kun\nTwo kinds.');
  });

  test('reads a path of every kind of step', () {
    final parsed = parsePathImport(_lesson);

    expect(parsed.content.title, 'Particles');
    expect(parsed.content.secondaryTitle, '助詞');
    expect(parsed.content.description, RichContent.plain('は, が and を'));
    expect(
      [for (final step in parsed.steps) step.kind],
      [
        StepKind.info,
        StepKind.singleChoice,
        StepKind.multipleChoice,
        StepKind.dragAndDrop,
        StepKind.fillInTheBlank,
      ],
    );
    expect(
      parsed.steps[1].content.exercise,
      const SingleChoice(options: ['は', 'が'], correct: 0),
    );
    expect(parsed.steps[1].content.rightFeedback, RichContent.plain('Yes.'));
    expect(
      parsed.steps[2].content.exercise,
      const MultipleChoice(options: ['は', 'が', 'を'], correct: {0, 2}),
    );
    expect(
      parsed.steps[3].content.exercise,
      const DragAndDrop(
        targets: ['Topic', 'Subject'],
        items: [
          DragItem(text: 'は', target: 0),
          DragItem(text: 'が', target: 1),
        ],
      ),
    );
    expect(
      parsed.steps[4].content.exercise,
      const FillInTheBlank(passage: '私___学生です。', blanks: ['は']),
    );
  });

  test("code is a block of code, in the language it names (Halkyon's ADR "
      '0062, D7)', () {
    final parsed = parsePathImport(
      r'''
{ "path": { "title": "Code", "steps": [
  { "title": "Run", "type": "info", "content": [
    { "type": "code", "code": "main() {\n}", "language": "Dart" },
    { "type": "code", "code": "x" } ] }
] } }''',
    );
    final document =
        parsed.steps.single.content.body.editorJson['document']!
            as Map<String, Object?>;

    expect(document['children'], [
      {
        'type': 'code',
        'data': {
          'language': 'dart',
          'delta': [
            {'insert': 'main() {\n}'},
          ],
        },
      },
      {
        'type': 'code',
        'data': {
          'delta': [
            {'insert': 'x'},
          ],
        },
      },
    ]);
  });

  test('turns text blocks into rich text, and leaves out what it would '
      'fetch from the web', () {
    final parsed = parsePathImport(_lesson);
    final document =
        parsed.steps.first.content.body.editorJson['document']!
            as Map<String, Object?>;

    expect(document['children'], [
      {
        'type': 'heading',
        'data': {
          'level': 2,
          'delta': [
            {'insert': 'Topic'},
          ],
        },
      },
      paragraph([
        {'insert': 'は marks '},
        {
          'insert': 'the topic',
          'attributes': {'bold': true},
        },
        {'insert': ', see '},
        {
          'insert': 'the guide',
          'attributes': {'href': 'https://guidetojapanese.org'},
        },
        {
          'insert': 'x_1',
          'attributes': {inlineMathKey: true},
        },
      ]),
      {
        'type': 'bulleted_list',
        'data': {
          'delta': [
            {'insert': 'one'},
          ],
        },
      },
      {
        'type': 'bulleted_list',
        'data': {
          'delta': [
            {
              'insert': 'two',
              'attributes': {'italic': true},
            },
          ],
        },
      },
      // The image's caption stays; the image and the animation don't.
      paragraph([
        {
          'insert': 'A cat',
          'attributes': {'italic': true},
        },
      ]),
      {
        'type': mathBlockType,
        'data': {mathFormulaKey: 'x^2'},
      },
    ]);
    expect(parsed.skippedBlocks, 2);
  });

  test('reads tables, callouts, spoilers, quotes, dividers, and text with '
      'readings, colours, underlines and strikes', () {
    final parsed = parsePathImport(r'''
{"path": {"title": "x", "steps": [{"title": "a", "type": "info", "content": [
  {"type": "paragraph", "runs": [
    {"text": "学生", "ruby": " がくせい "},
    {"text": "だ", "color": "#E8590C"},
    {"text": "い", "strike": true, "underline": true},
    {"text": "\n", "ruby": " "}]},
  {"type": "table", "rows": [["", {"runs": [{"text": "Positive", "bold": true}]}],
                             ["Past", "学生だった"]]},
  {"type": "callout", "kind": "info", "title": " Summary ", "content": [
    {"type": "numbered_list", "items": ["Attach だ"]}]},
  {"type": "callout", "content": []},
  {"type": "spoiler", "text": "これだ"},
  {"type": "quote", "text": "A: 元気？"},
  {"type": "divider"}
]}]}}''');
    final document =
        parsed.steps.single.content.body.editorJson['document']!
            as Map<String, Object?>;

    expect(document['children'], [
      paragraph([
        {
          'insert': '学生',
          'attributes': {rubyKey: 'がくせい'},
        },
        {
          'insert': 'だ',
          'attributes': {'font_color': '0xffe8590c'},
        },
        {
          'insert': 'い',
          'attributes': {'underline': true, 'strikethrough': true},
        },
        // A reading of nothing but spaces is none.
        {'insert': '\n'},
      ]),
      {
        'type': 'table',
        'data': {
          'colsLen': 2,
          'rowsLen': 2,
          'colDefaultWidth': 160.0,
          'rowDefaultHeight': 40.0,
          'colMinimumWidth': 40.0,
        },
        // By column, then row, as the editor keeps them.
        'children': [
          for (final (column, row, delta) in [
            (0, 0, <Object?>[]),
            (
              0,
              1,
              [
                {'insert': 'Past'},
              ],
            ),
            (
              1,
              0,
              [
                {
                  'insert': 'Positive',
                  'attributes': {'bold': true},
                },
              ],
            ),
            (
              1,
              1,
              [
                {'insert': '学生だった'},
              ],
            ),
          ])
            {
              'type': 'table/cell',
              'data': {
                'colPosition': column,
                'rowPosition': row,
                // Each column as wide as its longest line: "Past", four
                // narrow letters; "学生だった", five wide ones.
                'width': [62.0, 104.0][column],
              },
              'children': [paragraph(delta.cast())],
            },
        ],
      },
      {
        'type': calloutBlockType,
        'data': {calloutKindKey: 'info', calloutTitleKey: 'Summary'},
        'children': [
          {
            'type': 'numbered_list',
            'data': {
              'delta': [
                {'insert': 'Attach だ'},
              ],
            },
          },
        ],
      },
      // A note, with a line to write in.
      {
        'type': calloutBlockType,
        'data': {calloutKindKey: 'note'},
        'children': [paragraph([])],
      },
      {
        'type': spoilerBlockType,
        'data': {
          'delta': [
            {'insert': 'これだ'},
          ],
        },
      },
      {
        'type': 'quote',
        'data': {
          'delta': [
            {'insert': 'A: 元気？'},
          ],
        },
      },
      {'type': 'divider'},
    ]);
  });

  test('narrows a table wider than a phone, every column alike', () {
    final parsed = parsePathImport(
      '{"path": {"title": "x", "steps": [{"title": "a", "type": "info", '
      '"content": [{"type": "table", "rows": [["", "Positive", "", '
      '"Negative", ""], ["Non-Past", "学生（だ）", "Is student", '
      '"学生じゃない", "Is not student"]]}]}]}}',
    );
    final document =
        parsed.steps.single.content.body.editorJson['document']!
            as Map<String, Object?>;
    final table =
        (document['children']! as List<Object?>).single!
            as Map<String, Object?>;
    final widths = {
      for (final cell
          in (table['children']! as List<Object?>).cast<Map<String, Object?>>())
        (cell['data']! as Map<String, Object?>)['colPosition']:
            (cell['data']! as Map<String, Object?>)['width']! as double,
    };

    expect(widths.values.reduce((a, b) => a + b), lessThanOrEqualTo(314));
    expect(widths.values, everyElement(greaterThanOrEqualTo(48)));
    // The widest column stays the widest.
    expect(widths[4], widths.values.reduce(max));
  });

  test("reads a step's sources: their parts, \"citation\" as what they are "
      'part of, and text as a citation to keep as it is', () {
    final parsed = parsePathImport('''
{"path": {"title": "x", "steps": [{"title": "a", "type": "info", "sources": [
  {"authors": "Tae Kim", "year": 2014, "title": "A Guide",
   "citation": "Online", "isbn": "978-1", "url": "https://guidetojapanese.org"},
  {"title": " Genki ", "publisher": "The Japan Times"},
  "Banno, E. (2020). Genki I.",
  {}
]}]}}''');

    expect(parsed.steps.single.content.sources, const [
      Source(
        authors: 'Tae Kim',
        year: '2014',
        title: 'A Guide',
        container: 'Online',
        isbn: '978-1',
        url: 'https://guidetojapanese.org',
      ),
      Source(title: 'Genki', publisher: 'The Japan Times'),
      Source(raw: 'Banno, E. (2020). Genki I.'),
    ]);
  });

  group('refuses, saying why,', () {
    void refuses(String source, PathImportProblem problem, {int? step}) =>
        expect(
          () => parsePathImport(source),
          throwsA(
            isA<PathImportException>()
                .having((e) => e.problem, 'problem', problem)
                .having((e) => e.step, 'step', step),
          ),
        );

    test('what is no JSON', () => refuses('{', PathImportProblem.notJson));

    test('a path without a title', () {
      refuses('{"path": {"steps": []}}', PathImportProblem.noTitle);
    });

    test('a step of an unknown type', () {
      refuses(
        '{"path": {"title": "x", "steps": [{"title": "a", "type": "quiz"}]}}',
        PathImportProblem.unknownStepType,
        step: 1,
      );
    });

    test('a right option that is not there', () {
      refuses(
        '{"path": {"title": "x", "steps": [{"title": "a", '
        '"type": "single_choice", "options": ["a", "b"], '
        '"correct_option_index": 5}]}}',
        PathImportProblem.rightOptionMissing,
        step: 1,
      );
    });

    test('a source that is neither an object nor text, or has a part that '
        'is no text', () {
      for (final source in ['3', '{"title": true}']) {
        refuses(
          '{"path": {"title": "x", "steps": [{"title": "a", "type": "info", '
          '"sources": [$source]}]}}',
          PathImportProblem.malformedSource,
          step: 1,
        );
      }
    });

    test('a table whose rows differ in length, or without rows', () {
      for (final rows in ['[["a", "b"], ["c"]]', '[]', '[[{"text": "a"}]]']) {
        refuses(
          '{"path": {"title": "x", "steps": [{"title": "a", "type": "info", '
          '"content": [{"type": "table", "rows": $rows}]}]}}',
          PathImportProblem.malformedTable,
          step: 1,
        );
      }
    });

    test('a callout of an unknown kind, or with a title that is no text', () {
      for (final callout in ['"kind": "aside"', '"title": 3']) {
        refuses(
          '{"path": {"title": "x", "steps": [{"title": "a", "type": "info", '
          '"content": [{"type": "callout", $callout}]}]}}',
          PathImportProblem.malformedCallout,
          step: 1,
        );
      }
    });

    test('a table or a callout inside a callout', () {
      for (final block in [
        '{"type": "table", "rows": [["a"]]}',
        '{"type": "callout"}',
      ]) {
        refuses(
          '{"path": {"title": "x", "steps": [{"title": "a", "type": "info", '
          '"content": [{"type": "callout", "content": [$block]}]}]}}',
          PathImportProblem.notInCallout,
          step: 1,
        );
      }
    });

    test('a colour that is not #rrggbb, or a reading that is no text', () {
      for (final run in ['"color": "orange"', '"color": "#fff"', '"ruby": 1']) {
        refuses(
          '{"path": {"title": "x", "steps": [{"title": "a", "type": "info", '
          '"content": [{"type": "paragraph", "runs": [{"text": "a", $run}]}]}]}}',
          PathImportProblem.malformedRun,
          step: 1,
        );
      }
    });

    test('blanks that do not fit the gaps', () {
      refuses(
        '{"path": {"title": "x", "steps": [{"title": "a", '
        '"type": "fill_in_the_blank", "passage": "a ___ b ___", '
        '"blanks": ["x"]}]}}',
        PathImportProblem.blanksMismatch,
        step: 1,
      );
    });
  });

  test("says what is wrong in the app's language", () {
    const atStep = PathImportException(
      PathImportProblem.unknownStepType,
      step: 2,
      detail: 'quiz',
    );
    const ofPath = PathImportException(PathImportProblem.noTitle);

    final english = lookupAppLocalizations(const Locale('en', 'GB'));
    final german = lookupAppLocalizations(const Locale('de'));
    expect(
      english.pathImportProblemText(atStep),
      'Step 2: unknown "type": quiz.',
    );
    expect(english.pathImportProblemText(ofPath), 'The path has no "title".');
    expect(
      german.pathImportProblemText(atStep),
      'Schritt 2: unbekannter „type“: quiz.',
    );
    expect(
      german.pathImportProblemText(ofPath),
      'Der Pfad hat keinen „title“.',
    );
  });

  test('imports a path with its steps into a studyset', () async {
    final paths = LearningPathRepository(FakeLearningPathGateway());
    addTearDown(paths.dispose);

    final imported = await PathImporter(paths).import('japanese', _lesson);

    expect(imported.steps, 5);
    expect(imported.skippedBlocks, 2);
    final stored = await paths.stepsOf(imported.pathId);
    expect(
      [for (final step in stored) step.content.title],
      ['Read', 'One', 'All', 'Sort', 'Fill'],
    );
    expect((await paths.pathsOf('japanese')).single.content.title, 'Particles');
  });
}
