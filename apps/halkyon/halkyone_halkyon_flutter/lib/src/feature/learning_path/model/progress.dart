import 'package:equatable/equatable.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/model/answer.dart';

/// How an answer to a step came out (decided 2026-10-02).
enum AnswerOutcome(
  /// The value the answer log stores.
  final String value,
) {
  /// An exercise answered right.
  right('right'),

  /// An exercise answered wrong.
  wrong('wrong'),

  /// An info step read and passed.
  continued('continued'),

  /// No answer but a fresh start: the step's progress counts only what
  /// follows.
  reset('reset');

  /// The outcome stored as [value], or null for one this app doesn't know.
  static AnswerOutcome? of(String value) =>
      values.where((outcome) => outcome.value == value).firstOrNull;
}

/// One entry of the answer log: a step answered, never changed once written.
final class const StepAnswer({
  /// A UUID v7, made on the device that wrote it.
  required final String id,

  /// The step answered.
  required final String stepId,

  /// When, in UTC.
  required final DateTime at,

  /// How it came out.
  required final AnswerOutcome outcome,

  /// What was answered; null for an info step and a fresh start.
  final ExerciseAnswer? answer,
}) with Equatable {
  @override
  List<Object?> get props => [id, stepId, at, outcome, answer];
}

/// Where a step stands for the person, worked out from its [StepAnswer]s.
final class const StepProgress({
  /// Whether it is done: answered right (an info step: passed) since its
  /// last fresh start.
  final bool done = false,

  /// The right answer that did it, to show again; null otherwise.
  final ExerciseAnswer? answer,

  /// When it was done; null while it isn't.
  final DateTime? doneAt,
}) with Equatable {
  @override
  List<Object?> get props => [done, answer, doneAt];
}

/// The progress of each step in [answers], by step id: only what came after
/// a step's last fresh start counts.
Map<String, StepProgress> progressOf(Iterable<StepAnswer> answers) {
  final byStep = <String, List<StepAnswer>>{};
  for (final answer in answers) {
    (byStep[answer.stepId] ??= []).add(answer);
  }
  return {
    for (final MapEntry(key: stepId, value: log) in byStep.entries)
      stepId: _progress(log..sort(_inTimeOrder)),
  };
}

StepProgress _progress(List<StepAnswer> log) {
  StepAnswer? done;
  for (final answer in log) {
    switch (answer.outcome) {
      case AnswerOutcome.reset:
        done = null;
      case AnswerOutcome.right || AnswerOutcome.continued:
        done ??= answer;
      case AnswerOutcome.wrong:
        break;
    }
  }
  return done == null
      ? const StepProgress()
      : StepProgress(done: true, answer: done.answer, doneAt: done.at);
}

/// Earlier first; ties by id, which sorts by creation.
int _inTimeOrder(StepAnswer a, StepAnswer b) => switch (a.at.compareTo(b.at)) {
  0 => a.id.compareTo(b.id),
  final order => order,
};
