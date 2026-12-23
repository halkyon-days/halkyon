import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/model/answer.dart';
import 'package:halkyone_halkyon_flutter/src/feature/learning_path/model/progress.dart';

void main() {
  var next = 0;
  StepAnswer answer(
    String step,
    int minute,
    AnswerOutcome outcome, [
    ExerciseAnswer? answer,
  ]) => StepAnswer(
    id: 'a-${(next++).toString().padLeft(4, '0')}',
    stepId: step,
    at: DateTime.utc(2026, 10, 3, 9, minute),
    outcome: outcome,
    answer: answer,
  );

  test('a step answered wrong, then right, is done with the right '
      'answer', () {
    final progress = progressOf([
      answer('s1', 0, AnswerOutcome.wrong, const SingleChoiceAnswer(2)),
      answer('s1', 1, AnswerOutcome.right, const SingleChoiceAnswer(0)),
    ]);

    expect(
      progress['s1'],
      StepProgress(
        done: true,
        answer: const SingleChoiceAnswer(0),
        doneAt: DateTime.utc(2026, 10, 3, 9, 1),
      ),
    );
  });

  test('an info step passed is done', () {
    expect(
      progressOf([answer('s1', 0, AnswerOutcome.continued)])['s1']!.done,
      isTrue,
    );
  });

  test('only wrong answers leave a step undone', () {
    expect(
      progressOf([answer('s1', 0, AnswerOutcome.wrong)])['s1']!.done,
      isFalse,
    );
  });

  test('a fresh start undoes what came before, not what follows', () {
    expect(
      progressOf([
        answer('s1', 0, AnswerOutcome.right),
        answer('s1', 1, AnswerOutcome.reset),
      ])['s1']!.done,
      isFalse,
    );
    expect(
      progressOf([
        answer('s2', 0, AnswerOutcome.right),
        answer('s2', 1, AnswerOutcome.reset),
        answer('s2', 2, AnswerOutcome.continued),
      ])['s2']!.done,
      isTrue,
    );
  });

  test('answers from two devices count in time order, whatever order they '
      'arrive in', () {
    final progress = progressOf([
      answer('s1', 5, AnswerOutcome.reset),
      answer('s1', 3, AnswerOutcome.right),
    ]);

    expect(progress['s1']!.done, isFalse);
  });

  test('keeps every step apart', () {
    final progress = progressOf([
      answer('s1', 0, AnswerOutcome.right),
      answer('s2', 0, AnswerOutcome.wrong),
    ]);

    expect(progress['s1']!.done, isTrue);
    expect(progress['s2']!.done, isFalse);
  });
}
