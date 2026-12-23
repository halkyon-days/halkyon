import 'dart:convert';
import 'dart:typed_data';

import 'package:halkyone_content/rich_text.dart';
import 'package:halkyone_halkyon_core/core/citation/model/source.dart';
import 'package:halkyone_halkyon_core/core/content/payload.dart';
import 'package:halkyone_halkyon_core/core/content/published_ref.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/model/answer.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/model/exercise.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/model/step_content.dart';

// A step revision's content as its synced row stores it (see
// core/content/payload). Schema 1: {title, body, exercise, rightFeedback,
// wrongFeedback, sources}. The exercise's JSON is its kind's, which the step's
// row holds:
//
// - single choice:     {"options": ["…"], "correct": 0}
// - multiple choice:   {"options": ["…"], "correct": [0, 2]}
// - drag and drop:     {"targets": ["…"], "items": [{"text": "…", "target": 0}]}
// - fill in the blank: {"passage": "… ___ …", "blanks": ["…"]}
//
// An info step has none. A source is {"authors", "year", "title", "url"}, each
// left out when empty but the title. Schema 2 added a source's "container"
// (what it is a part of), "publisher", "isbn" and "raw" (a citation as a file
// brought it), and lets every part of it be left out (see Source.toJson);
// schema 1 reads as schema 2 without them. Schema 3 added where a copy's
// step came from (`published`, see published_ref.dart), left out for a step
// of its own. Schema 4 gave a source its kind (`kind`: `website` or
// `video`, left out for a book or an article).

/// The schema this app writes.
const stepSchemaVersion = 4;

/// Encodes a step's content into a revision's payload.
ByteData encodeStepPayload(StepContent content) =>
    encodePayload(stepSchemaVersion, {
      'title': content.title,
      'body': content.body.toJson(),
      'exercise': ?switch (content.exercise) {
        null => null,
        final exercise => exerciseToJson(exercise),
      },
      'rightFeedback': content.rightFeedback.toJson(),
      'wrongFeedback': content.wrongFeedback.toJson(),
      'sources': [for (final source in content.sources) source.toJson()],
      if (content.published case final published?)
        'published': publishedRefToJson(published),
    });

/// Decodes a step revision's payload, its exercise as one of [kind]'s.
///
/// Throws a [FormatException] for anything else, including content written
/// by a newer app version in a schema this one doesn't know.
StepContent decodeStepPayload(ByteData payload, StepKind kind) {
  final json = decodePayload(payload, newestSchema: stepSchemaVersion);
  if (json case {
    'title': final String title,
    'body': final Map<String, Object?> body,
    'rightFeedback': final Map<String, Object?> rightFeedback,
    'wrongFeedback': final Map<String, Object?> wrongFeedback,
    'sources': final List<Object?> sources,
  }) {
    return StepContent(
      title: title,
      body: RichContent.fromJson(body),
      exercise: switch (json['exercise']) {
        null when !kind.isExercise => null,
        final Object exercise when kind.isExercise => exerciseFromJson(
          kind,
          exercise,
        ),
        _ => throw FormatException('A $kind step with a malformed exercise.'),
      },
      rightFeedback: RichContent.fromJson(rightFeedback),
      wrongFeedback: RichContent.fromJson(wrongFeedback),
      sources: [for (final source in sources) Source.fromJson(source)],
      published: publishedRefFromJson(json['published']),
    );
  }
  throw const FormatException('Not a learning path step payload.');
}

/// [exercise] as its kind's JSON.
Map<String, Object?> exerciseToJson(Exercise exercise) => switch (exercise) {
  SingleChoice(:final options, :final correct) => {
    'options': options,
    'correct': correct,
  },
  MultipleChoice(:final options, :final correct) => {
    'options': options,
    'correct': [...correct]..sort(),
  },
  DragAndDrop(:final targets, :final items) => {
    'targets': targets,
    'items': [
      for (final item in items) {'text': item.text, 'target': item.target},
    ],
  },
  FillInTheBlank(:final passage, :final blanks) => {
    'passage': passage,
    'blanks': blanks,
  },
};

/// The exercise of [kind] in [json]; a [FormatException] for anything else.
Exercise exerciseFromJson(StepKind kind, Object json) => switch ((kind, json)) {
  (
    StepKind.singleChoice,
    {'options': final List<Object?> options, 'correct': final int? correct},
  ) =>
    SingleChoice(options: _strings(options), correct: correct),
  (
    StepKind.multipleChoice,
    {
      'options': final List<Object?> options,
      'correct': final List<Object?> correct,
    },
  ) =>
    MultipleChoice(options: _strings(options), correct: _ints(correct).toSet()),
  (
    StepKind.dragAndDrop,
    {
      'targets': final List<Object?> targets,
      'items': final List<Object?> items,
    },
  ) =>
    DragAndDrop(
      targets: _strings(targets),
      items: [
        for (final item in items)
          switch (item) {
            {'text': final String text, 'target': final int target} => DragItem(
              text: text,
              target: target,
            ),
            _ => throw const FormatException('A malformed item.'),
          },
      ],
    ),
  (
    StepKind.fillInTheBlank,
    {'passage': final String passage, 'blanks': final List<Object?> blanks},
  ) =>
    FillInTheBlank(passage: passage, blanks: _strings(blanks)),
  _ => throw FormatException('Not a $kind exercise.'),
};

/// [answer] as the answer log stores it: its kind's JSON.
String encodeAnswer(ExerciseAnswer answer) => jsonEncode(switch (answer) {
  SingleChoiceAnswer(:final selected) => {'selected': selected},
  MultipleChoiceAnswer(:final selected) => {
    'selected': [...selected]..sort(),
  },
  DragAndDropAnswer(:final placements) => {
    'placements': {
      for (final MapEntry(key: item, value: target) in placements.entries)
        '$item': target,
    },
  },
  FillInTheBlankAnswer(:final words) => {'words': words},
});

/// The answer to a step of [kind] in [text], as [encodeAnswer] wrote it; a
/// [FormatException] for anything else.
ExerciseAnswer decodeAnswer(StepKind kind, String text) =>
    switch ((kind, jsonDecode(text))) {
      (StepKind.singleChoice, {'selected': final int selected}) =>
        SingleChoiceAnswer(selected),
      (StepKind.multipleChoice, {'selected': final List<Object?> selected}) =>
        MultipleChoiceAnswer(_ints(selected).toSet()),
      (
        StepKind.dragAndDrop,
        {'placements': final Map<String, Object?> placements},
      ) =>
        DragAndDropAnswer({
          for (final MapEntry(key: item, value: target) in placements.entries)
            int.parse(item): switch (target) {
              final int target => target,
              _ => throw const FormatException('A malformed placement.'),
            },
        }),
      (StepKind.fillInTheBlank, {'words': final List<Object?> words}) =>
        FillInTheBlankAnswer([
          for (final word in words)
            switch (word) {
              null => null,
              final String word => word,
              _ => throw const FormatException('A malformed word.'),
            },
        ]),
      _ => throw FormatException('Not an answer to a $kind step.'),
    };

List<String> _strings(List<Object?> json) => [
  for (final value in json)
    switch (value) {
      final String text => text,
      _ => throw const FormatException('Text expected.'),
    },
];

List<int> _ints(List<Object?> json) => [
  for (final value in json)
    switch (value) {
      final int number => number,
      _ => throw const FormatException('A number expected.'),
    },
];
