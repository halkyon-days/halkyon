import 'dart:convert';
import 'dart:math';

import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:halkyone_halkyon_core/core/citation/model/source.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/data/learning_path_repository.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/model/exercise.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/model/learning_path.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/model/step_content.dart';

// The import format of a learning path (decided 2026-10-02): hand-written
// JSON, its content in simple blocks that are turned into rich text here, so
// a change of the editor's own format never breaks a file written before.
//
// {
//   "path": {
//     "title": "Particles", "secondary_title": "助詞", "description": "…",
//     "steps": [
//       {"title": "…", "type": "info", "content": [blocks]},
//       {"title": "…", "type": "single_choice", "content": [blocks],
//        "options": ["…"], "correct_option_index": 0,
//        "correct_feedback": [blocks], "incorrect_feedback": [blocks]},
//       {"type": "multiple_choice", "options": […], "correct_option_indices": […]},
//       {"type": "drag_and_drop", "items": […], "targets": […],
//        "correct_pairing": {"0": [0, 2], "1": [1]}},
//       {"type": "fill_in_the_blank", "passage": "… ___ …", "blanks": ["…"]}
//     ]
//   }
// }
//
// Any step may cite "sources": each an object of text parts, as Source.toJson
// writes them ("citation" counts as "container", as files of before name
// it), or text, kept as the citation it is.
//
// Blocks: {"type": "paragraph" | "heading" (with "level") | "quote" |
// "spoiler", "text": "…"} or with "runs": [{"text", "bold", "italic",
// "underline", "strike", "link", "ruby" (the text's furigana), "color"
// ("#rrggbb"), "math"}]; a line break is a "\n" in the text;
// "bulleted_list" and "numbered_list" with "items" (text or {"runs"});
// "divider"; "table" with "rows", each a list of cells (text or {"runs"}),
// all as long; "callout" with "kind" (note, info, tip, success, question,
// warning, danger, quote; note if missing), an optional "title" and its
// "content" (blocks, but no table or callout); "math" ("formula") as a
// formula on its own line, and a run's "math" as one within the line;
// "code" ("code") as a block of code, in its "language" if it names one.
// "image" and "lottie" are left out, keeping an "alt" caption: their files
// would have to be fetched from the web, which the app never does.

/// What is wrong with a file in the import format.
enum PathImportProblem() {
  notJson,
  noPath,
  noTitle,
  descriptionNotText,
  notAnObject,
  unknownStepType,
  rightOptionMissing,
  rightOptionsMissing,
  noPairing,
  pairingTargetMissing,
  pairingIncomplete,
  noPassage,
  blanksMismatch,
  blockWithoutType,
  malformedLevel,
  malformedListItem,
  malformedMath,
  malformedCode,
  unknownBlock,
  textlessBlock,
  malformedRun,
  listExpected,
  notText,
  tooFew,
  malformedNumber,
  titleNotText,
  malformedSource,
  malformedTable,
  malformedCallout,
  notInCallout,
}

/// A file in the import format that couldn't be read: the [problem], the
/// [step] it is in, and what it names ([detail]: a field, a type, a
/// number); the app says it in its language.
final class const PathImportException(
  /// What is wrong.
  final PathImportProblem problem, {

  /// The step it is in, counting from 1; null for the path itself.
  final int? step,

  /// What the problem names, as written in the file.
  final String detail = '',
}) implements Exception {
  @override
  String toString() =>
      'PathImportException: ${problem.name} in ${step ?? 'the path'}: $detail';
}

/// A path read from the import format, not stored yet.
typedef ParsedPath = ({
  LearningPathContent content,
  List<({StepKind kind, StepContent content})> steps,
  int skippedBlocks,
});

/// What an import stored: the path, how many steps, how many blocks were
/// left out.
typedef ImportedPath = ({String pathId, int steps, int skippedBlocks});

/// Stores learning paths from files in the import format.
class PathImporter(final LearningPathRepository _paths) {
  /// Reads [source] and stores its path at the end of [studysetId], with its
  /// steps; a [PathImportException] for a file it can't read, before
  /// anything is stored.
  Future<ImportedPath> import(String studysetId, String source) =>
      store(studysetId, parsePathImport(source));

  /// Stores [parsed], a path read already, at the end of [studysetId], with
  /// its steps; [onStored] with how many of its parts were stored, after
  /// the path and after its steps, which are stored together.
  Future<ImportedPath> store(
    String studysetId,
    ParsedPath parsed, {
    void Function(int parts)? onStored,
  }) async {
    final pathId = await _paths.createPath(studysetId, parsed.content);
    onStored?.call(1);
    await _paths.createSteps(pathId, parsed.steps);
    onStored?.call(parsed.steps.length);
    return (
      pathId: pathId,
      steps: parsed.steps.length,
      skippedBlocks: parsed.skippedBlocks,
    );
  }
}

/// The path in [source], in the import format; a [PathImportException]
/// saying what is wrong otherwise.
ParsedPath parsePathImport(String source) {
  final Object? json;
  try {
    json = jsonDecode(source);
  } on FormatException catch (error) {
    throw PathImportException(PathImportProblem.notJson, detail: error.message);
  }
  final path = switch (json) {
    {'path': final Map<String, Object?> path} => path,
    _ => throw const PathImportException(PathImportProblem.noPath),
  };
  final title = switch (path['title']) {
    final String title when title.trim().isNotEmpty => title,
    _ => throw const PathImportException(PathImportProblem.noTitle),
  };
  final blocks = _Blocks();
  final steps = [
    for (final (index, step) in _list(path['steps'], null).indexed)
      _step(step, index + 1, blocks),
  ];
  return (
    content: LearningPathContent(
      title: title,
      secondaryTitle: _optionalString(path['secondary_title'], null),
      description: switch (path['description']) {
        null => RichContent.empty(),
        final String text => RichContent.plain(text),
        _ => throw const PathImportException(
          PathImportProblem.descriptionNotText,
        ),
      },
    ).normalized,
    steps: steps,
    skippedBlocks: blocks.skipped,
  );
}

({StepKind kind, StepContent content}) _step(
  Object? json,
  int number,
  _Blocks blocks,
) {
  final where = number;
  final step = switch (json) {
    final Map<String, Object?> step => step,
    _ => throw PathImportException(PathImportProblem.notAnObject, step: where),
  };
  final kind = switch (step['type']) {
    'info' => StepKind.info,
    'single_choice' => StepKind.singleChoice,
    'multiple_choice' => StepKind.multipleChoice,
    'drag_and_drop' => StepKind.dragAndDrop,
    'fill_in_the_blank' => StepKind.fillInTheBlank,
    final type => throw PathImportException(
      PathImportProblem.unknownStepType,
      step: where,
      detail: '$type',
    ),
  };
  final exercise = switch (kind) {
    StepKind.info => null,
    StepKind.singleChoice => () {
      final options = _strings(step['options'], where, 'options');
      final correct = _int(step['correct_option_index'], where);
      if (correct >= options.length) {
        throw PathImportException(
          PathImportProblem.rightOptionMissing,
          step: where,
          detail: '$correct',
        );
      }
      return SingleChoice(options: options, correct: correct);
    }(),
    StepKind.multipleChoice => () {
      final options = _strings(step['options'], where, 'options');
      final correct = {
        for (final index in _list(step['correct_option_indices'], where))
          _int(index, where),
      };
      if (correct.any((index) => index >= options.length)) {
        throw PathImportException(
          PathImportProblem.rightOptionsMissing,
          step: where,
        );
      }
      return MultipleChoice(options: options, correct: correct);
    }(),
    StepKind.dragAndDrop => () {
      final items = _strings(step['items'], where, 'items');
      final targets = _strings(step['targets'], where, 'targets');
      final targetOf = <int, int>{};
      final pairing = switch (step['correct_pairing']) {
        final Map<String, Object?> pairing => pairing,
        _ => throw PathImportException(
          PathImportProblem.noPairing,
          step: where,
        ),
      };
      for (final MapEntry(key: target, value: placed) in pairing.entries) {
        final at = int.tryParse(target);
        if (at == null || at >= targets.length) {
          throw PathImportException(
            PathImportProblem.pairingTargetMissing,
            step: where,
            detail: target,
          );
        }
        for (final item in _list(placed, where)) {
          targetOf[_int(item, where)] = at;
        }
      }
      if (targetOf.length != items.length ||
          targetOf.keys.any((item) => item >= items.length)) {
        throw PathImportException(
          PathImportProblem.pairingIncomplete,
          step: where,
        );
      }
      return DragAndDrop(
        targets: targets,
        items: [
          for (final (index, item) in items.indexed)
            DragItem(text: item, target: targetOf[index]!),
        ],
      );
    }(),
    StepKind.fillInTheBlank => () {
      final passage = switch (step['passage']) {
        final String passage => passage,
        _ => throw PathImportException(
          PathImportProblem.noPassage,
          step: where,
        ),
      };
      final exercise = FillInTheBlank(
        passage: passage,
        blanks: _strings(step['blanks'], where, 'blanks'),
      );
      if (!exercise.isComplete) {
        throw PathImportException(
          PathImportProblem.blanksMismatch,
          step: where,
        );
      }
      return exercise;
    }(),
  };
  final title = _optionalString(step['title'], where) ?? '';
  return (
    kind: kind,
    content: StepContent(
      title: title,
      // The title shows above the text: a first heading repeating it is
      // left out (decided 2026-10-16).
      body: blocks.read(step['content'], where).withoutHeading(title),
      exercise: exercise,
      rightFeedback: blocks.read(step['correct_feedback'], where),
      wrongFeedback: blocks.read(step['incorrect_feedback'], where),
      sources: [
        for (final json in _list(step['sources'], where))
          if (_source(json, where) case final source when !source.isEmpty)
            source,
      ],
    ).normalized,
  );
}

Source _source(Object? json, int where) {
  try {
    return switch (json) {
      final String text => Source(raw: text),
      final Map<String, Object?> source => Source.fromJson({
        'container': ?source['citation'],
        ...source,
      }),
      _ => throw const FormatException('A source is an object or text.'),
    }.trimmed();
  } on FormatException {
    throw PathImportException(PathImportProblem.malformedSource, step: where);
  }
}

/// Turns the format's blocks into rich text, counting what it leaves out.
class _Blocks() {
  /// How many blocks were left out.
  int skipped = 0;

  RichContent read(Object? json, int? where) {
    if (json == null) {
      return RichContent.empty();
    }
    final nodes = _all(json, where, inCallout: false);
    return nodes.isEmpty
        ? RichContent.empty()
        : RichContent({
            'document': {'type': 'page', 'children': nodes},
          });
  }

  /// The editor's nodes for the blocks in [json].
  List<Map<String, Object?>> _all(
    Object? json,
    int? where, {
    required bool inCallout,
  }) => [
    for (final block in _list(json, where))
      ...?_nodes(block, where, inCallout: inCallout),
  ];

  /// The editor's nodes for [block]; null for a block left out.
  List<Map<String, Object?>>? _nodes(
    Object? block,
    int? where, {
    required bool inCallout,
  }) {
    final type = switch (block) {
      {'type': final String type} => type,
      _ => throw PathImportException(
        PathImportProblem.blockWithoutType,
        step: where,
      ),
    };
    final json = block as Map<String, Object?>;
    switch (type) {
      case 'paragraph':
        return [_text('paragraph', json, where)];
      case 'heading':
        final node = _text('heading', json, where);
        final level = switch (json['level']) {
          final int level when level >= 1 && level <= 6 => level,
          null => 2,
          _ => throw PathImportException(
            PathImportProblem.malformedLevel,
            step: where,
          ),
        };
        return [
          {
            'type': 'heading',
            'data': {
              'level': level,
              ...(node['data']! as Map<String, Object?>),
            },
          },
        ];
      case 'quote':
        return [_text('quote', json, where)];
      case 'spoiler':
        return [_text(spoilerBlockType, json, where)];
      case 'divider':
        return [
          {'type': 'divider'},
        ];
      case 'table':
        if (inCallout) {
          throw PathImportException(
            PathImportProblem.notInCallout,
            step: where,
            detail: type,
          );
        }
        return [_table(json, where)];
      case 'callout':
        if (inCallout) {
          throw PathImportException(
            PathImportProblem.notInCallout,
            step: where,
            detail: type,
          );
        }
        return [_callout(json, where)];
      case 'bulleted_list' || 'numbered_list':
        return [
          for (final item in _list(json['items'], where))
            {
              'type': type,
              'data': {
                'delta': switch (item) {
                  final String text => _plain(text),
                  {'runs': final Object? runs} => _runs(runs, where),
                  _ => throw PathImportException(
                    PathImportProblem.malformedListItem,
                    step: where,
                  ),
                },
              },
            },
        ];
      case 'math':
        final formula = json['formula'];
        if (formula is! String) {
          throw PathImportException(
            PathImportProblem.malformedMath,
            step: where,
          );
        }
        return [
          {
            'type': mathBlockType,
            'data': {mathFormulaKey: formula},
          },
        ];
      case 'code':
        final source = json['code'];
        if (source is! String) {
          throw PathImportException(
            PathImportProblem.malformedCode,
            step: where,
          );
        }
        final language = json['language'];
        return [
          {
            'type': codeBlockType,
            'data': {
              codeLanguageKey: ?codeLanguageOf(
                language is String ? language : null,
              ),
              'delta': [
                if (source.isNotEmpty) {'insert': source},
              ],
            },
          },
        ];
      case 'image' || 'lottie':
        skipped++;
        return switch (json['alt']) {
          final String alt when alt.trim().isNotEmpty => [
            {
              'type': 'paragraph',
              'data': {
                'delta': [
                  {
                    'insert': alt,
                    'attributes': {'italic': true},
                  },
                ],
              },
            },
          ],
          _ => null,
        };
      default:
        throw PathImportException(
          PathImportProblem.unknownBlock,
          step: where,
          detail: type,
        );
    }
  }

  /// A table: a cell for each column of each row, as the editor keeps
  /// them, by column and row.
  Map<String, Object?> _table(Map<String, Object?> json, int? where) {
    final rows = [
      for (final row in _list(json['rows'], where))
        [
          for (final cell in _list(row, where))
            switch (cell) {
              final String text => _plain(text),
              {'runs': final Object? runs} => _runs(runs, where),
              _ => throw PathImportException(
                PathImportProblem.malformedTable,
                step: where,
              ),
            },
        ],
    ];
    final columns = rows.firstOrNull?.length ?? 0;
    if (columns == 0 || rows.any((row) => row.length != columns)) {
      throw PathImportException(PathImportProblem.malformedTable, step: where);
    }
    final natural = [
      for (var column = 0; column < columns; column++)
        _columnWidth([for (final row in rows) row[column]]),
    ];
    // A table wider than a phone's text narrows, every column alike, its
    // cells wrapping their lines.
    final total = natural.fold<double>(0, (sum, width) => sum + width);
    final scale = min(1, _phoneWidth / total);
    final widths = [
      for (final width in natural)
        max(_narrowest, width * scale).roundToDouble(),
    ];
    return {
      'type': 'table',
      // As the editor sizes a table it makes: its rows and columns, the
      // height of a row and the width a column takes at least.
      'data': {
        'colsLen': columns,
        'rowsLen': rows.length,
        'colDefaultWidth': 160.0,
        'rowDefaultHeight': 40.0,
        'colMinimumWidth': 40.0,
      },
      'children': [
        for (var column = 0; column < columns; column++)
          for (var row = 0; row < rows.length; row++)
            {
              'type': 'table/cell',
              'data': {
                'colPosition': column,
                'rowPosition': row,
                'width': widths[column],
              },
              'children': [
                {
                  'type': 'paragraph',
                  'data': {'delta': rows[row][column]},
                },
              ],
            },
      ],
    };
  }

  /// About how wide a column must be for its longest line, in logical
  /// pixels, as the editor keeps it on the column's cells: a wide character
  /// (Chinese, Japanese, Korean) an em of the editor's text, any other
  /// about half of one, with the cell's padding; at least as wide as a short
  /// word, at most as half a phone's width, wrapping longer lines.
  double _columnWidth(List<List<Map<String, Object?>>> cells) {
    var widest = 0.0;
    for (final delta in cells) {
      final text = [for (final op in delta) op['insert']]
          .whereType<String>()
          .join();
      for (final line in text.split('\n')) {
        var ems = 0.0;
        for (final rune in line.runes) {
          ems += rune >= 0x2e80 ? 1 : 0.6;
        }
        widest = max(widest, ems);
      }
    }
    return (widest * 16 + 24).clamp(_narrowest, 200).roundToDouble();
  }

  /// How narrow a column gets: a short word.
  static const _narrowest = 48.0;

  /// How wide a table may be on a phone, beside the step's margins.
  static const _phoneWidth = 312.0;

  /// A callout of a kind, with a title or its kind's name, holding blocks.
  Map<String, Object?> _callout(Map<String, Object?> json, int? where) {
    final kind = switch (json['kind']) {
      null => calloutKinds.first,
      final String kind when calloutKinds.contains(kind) => kind,
      _ => throw PathImportException(
        PathImportProblem.malformedCallout,
        step: where,
        detail: 'kind',
      ),
    };
    final title = switch (json['title']) {
      null => null,
      final String title => title.trim(),
      _ => throw PathImportException(
        PathImportProblem.malformedCallout,
        step: where,
        detail: 'title',
      ),
    };
    final children = _all(json['content'], where, inCallout: true);
    return {
      'type': calloutBlockType,
      'data': {
        calloutKindKey: kind,
        if (title != null && title.isNotEmpty) calloutTitleKey: title,
      },
      // An empty callout gets a line to write in, as the editor's has.
      'children': children.isEmpty
          ? [
              {
                'type': 'paragraph',
                'data': {'delta': <Object?>[]},
              },
            ]
          : children,
    };
  }

  Map<String, Object?> _text(
    String type,
    Map<String, Object?> json,
    int? where,
  ) => {
    'type': type,
    'data': {
      'delta': switch (json) {
        {'text': final String text} => _plain(text),
        {'runs': final Object? runs} => _runs(runs, where),
        _ => throw PathImportException(
          PathImportProblem.textlessBlock,
          step: where,
          detail: type,
        ),
      },
    },
  };

  List<Map<String, Object?>> _plain(String text) => [
    if (text.isNotEmpty) {'insert': text},
  ];

  List<Map<String, Object?>> _runs(Object? json, int? where) => [
    for (final run in _list(json, where))
      switch (run) {
        {'math': final String formula} => {
          'insert': formula,
          'attributes': {inlineMathKey: true},
        },
        {'text': final String text} => {
          'insert': text,
          if (_attributes(run as Map<String, Object?>, where)
              case final attributes when attributes.isNotEmpty)
            'attributes': attributes,
        },
        _ => throw PathImportException(
          PathImportProblem.malformedRun,
          step: where,
        ),
      },
  ];
}

/// The editor's marks for a run of text: its style, link, reading and
/// colour; a [PathImportException] for a malformed reading or colour.
Map<String, Object?> _attributes(Map<String, Object?> run, int? where) {
  final reading = switch (run['ruby']) {
    null => null,
    final String reading => reading.trim(),
    _ => throw PathImportException(PathImportProblem.malformedRun, step: where),
  };
  final color = switch (run['color']) {
    null => null,
    final String color when _hexColor.hasMatch(color) =>
      '0xff${color.substring(1).toLowerCase()}',
    _ => throw PathImportException(PathImportProblem.malformedRun, step: where),
  };
  return {
    if (run['bold'] == true) 'bold': true,
    if (run['italic'] == true) 'italic': true,
    if (run['underline'] == true) 'underline': true,
    if (run['strike'] == true) 'strikethrough': true,
    if (run['link'] case final String link) 'href': link,
    if (reading != null && reading.isNotEmpty) rubyKey: reading,
    // As the editor keeps a text colour: opaque, in hexadecimal.
    'font_color': ?color,
  };
}

final _hexColor = RegExp(r'^#[0-9a-fA-F]{6}$');

List<Object?> _list(Object? json, int? where) => switch (json) {
  final List<Object?> list => list,
  null => const [],
  _ => throw PathImportException(PathImportProblem.listExpected, step: where),
};

List<String> _strings(Object? json, int? where, String field) {
  final strings = [
    for (final value in _list(json, where))
      switch (value) {
        final String text => text,
        _ => throw PathImportException(
          PathImportProblem.notText,
          step: where,
          detail: field,
        ),
      },
  ];
  if (strings.length < 2 && field != 'blanks' && field != 'items') {
    throw PathImportException(
      PathImportProblem.tooFew,
      step: where,
      detail: field,
    );
  }
  return strings;
}

int _int(Object? json, int? where) => switch (json) {
  final int number when number >= 0 => number,
  _ => throw PathImportException(
    PathImportProblem.malformedNumber,
    step: where,
  ),
};

String? _optionalString(Object? json, int? where) => switch (json) {
  null => null,
  final String text => text,
  _ => throw PathImportException(PathImportProblem.titleNotText, step: where),
};
