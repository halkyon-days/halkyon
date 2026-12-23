import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:halkyone_halkyon_core/core/citation/model/source.dart';
import 'package:halkyone_halkyon_core/core/content/payload.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/data/learning_path_payload.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/data/learning_path_step_payload.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/model/answer.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/model/exercise.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/model/learning_path.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/model/step_content.dart';

void main() {
  ByteData bytes(Object json) =>
      ByteData.sublistView(utf8.encode(jsonEncode(json)));

  group('A path', () {
    test('survives a round trip, with and without a secondary title', () {
      final full = LearningPathContent(
        title: 'Particles',
        secondaryTitle: '助詞',
        description: RichContent.plain('は, が and を'),
      );
      final plain = LearningPathContent.titled('Verbs');

      expect(decodeLearningPathPayload(encodeLearningPathPayload(full)), full);
      expect(
        decodeLearningPathPayload(encodeLearningPathPayload(plain)),
        plain,
      );
    });

    test('refuses a newer schema and a blanked payload', () {
      expect(
        () => decodeLearningPathPayload(
          bytes({
            'schemaVersion': learningPathSchemaVersion + 1,
            'title': 'x',
            'description': RichContent.empty().toJson(),
          }),
        ),
        throwsFormatException,
      );
      expect(
        () => decodeLearningPathPayload(redactedPayload),
        throwsFormatException,
      );
    });
  });

  group('A step', () {
    StepContent content(Exercise? exercise) => StepContent(
      title: 'は or が?',
      body: RichContent.plain('Which particle marks the topic?'),
      exercise: exercise,
      rightFeedback: RichContent.plain('Yes: は marks the topic.'),
      wrongFeedback: RichContent.plain('Look at the topic again.'),
      sources: const [
        Source(
          authors: 'Tae Kim',
          year: '2014',
          title: 'A Guide to Japanese Grammar',
          container: 'Self-published',
          isbn: '978-1-4499-5422-3',
          url: 'https://guidetojapanese.org',
        ),
        Source(title: 'Class notes'),
        Source(raw: 'Kim, T. (2014). A Guide to Japanese Grammar.'),
      ],
    );

    final exercises = {
      StepKind.info: null,
      StepKind.singleChoice: const SingleChoice(
        options: ['は', 'が'],
        correct: 0,
      ),
      StepKind.multipleChoice: const MultipleChoice(
        options: ['は', 'が', 'を'],
        correct: {2, 0},
      ),
      StepKind.dragAndDrop: const DragAndDrop(
        targets: ['Topic', 'Subject'],
        items: [
          DragItem(text: 'は', target: 0),
          DragItem(text: 'が', target: 1),
        ],
      ),
      StepKind.fillInTheBlank: const FillInTheBlank(
        passage: '私___学生です。',
        blanks: ['は'],
      ),
    };

    for (final MapEntry(key: kind, value: exercise) in exercises.entries) {
      test('of kind ${kind.value} survives a round trip', () {
        final original = content(exercise);

        expect(
          decodeStepPayload(encodeStepPayload(original), kind),
          original,
        );
      });
    }

    test("refuses an exercise that is not its kind's", () {
      final payload = encodeStepPayload(
        content(const SingleChoice(options: ['a', 'b'], correct: 0)),
      );

      expect(
        () => decodeStepPayload(payload, StepKind.dragAndDrop),
        throwsFormatException,
      );
      expect(
        () => decodeStepPayload(payload, StepKind.info),
        throwsFormatException,
      );
    });

    test('of schema 1 reads its sources', () {
      final content = decodeStepPayload(
        bytes({
          'schemaVersion': 1,
          'title': '',
          'body': RichContent.empty().toJson(),
          'rightFeedback': RichContent.empty().toJson(),
          'wrongFeedback': RichContent.empty().toJson(),
          'sources': [
            {'authors': 'Tae Kim', 'year': '2014', 'title': 'A Guide'},
          ],
        }),
        StepKind.info,
      );

      expect(content.sources, const [
        Source(authors: 'Tae Kim', year: '2014', title: 'A Guide'),
      ]);
    });

    test('refuses a newer schema and a blanked payload', () {
      expect(
        () => decodeStepPayload(
          encodePayload(stepSchemaVersion + 1, {'title': ''}),
          StepKind.info,
        ),
        throwsFormatException,
      );
      expect(
        () => decodeStepPayload(redactedPayload, StepKind.info),
        throwsFormatException,
      );
    });
  });

  group('An answer', () {
    final answers = {
      StepKind.singleChoice: const SingleChoiceAnswer(1),
      StepKind.multipleChoice: const MultipleChoiceAnswer({2, 0}),
      StepKind.dragAndDrop: const DragAndDropAnswer({0: 1, 1: 0}),
      StepKind.fillInTheBlank: const FillInTheBlankAnswer(['は', null]),
    };

    for (final MapEntry(key: kind, value: answer) in answers.entries) {
      test('to a step of kind ${kind.value} survives a round trip', () {
        expect(decodeAnswer(kind, encodeAnswer(answer)), answer);
      });
    }

    test('refuses an answer of another kind', () {
      expect(
        () => decodeAnswer(
          StepKind.dragAndDrop,
          encodeAnswer(const SingleChoiceAnswer(0)),
        ),
        throwsFormatException,
      );
    });
  });
}
