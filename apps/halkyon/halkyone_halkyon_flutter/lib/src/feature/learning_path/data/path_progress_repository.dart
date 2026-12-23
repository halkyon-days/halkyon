import 'dart:async';
import 'dart:developer';

import 'package:clock/clock.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/data/learning_path_step_payload.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/data/path_answer_gateway.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/model/answer.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/model/exercise.dart';
import 'package:halkyone_halkyon_flutter/src/feature/learning_path/model/progress.dart';

/// Where the person stands in their learning paths, worked out from an
/// append-only log of answers (decided 2026-10-02), as a card's schedule is
/// from its reviews: answers from different devices never conflict.
class PathProgressRepository(final PathAnswerGateway _gateway) {
  this {
    _remoteChanges = _gateway.remoteChanges.listen((_) => _changes.add(null));
  }

  final _changes = StreamController<void>.broadcast();
  late final StreamSubscription<void> _remoteChanges;

  /// Fires after every answer, written here or synced from elsewhere.
  Stream<void> get changes => _changes.stream;

  /// The progress of the steps in [kinds] (their kinds, by step id), by
  /// step id; a step without answers is left out. An answer this app can't
  /// read still counts, without being shown again.
  Future<Map<String, StepProgress>> of(Map<String, StepKind> kinds) async =>
      progressOf([
        for (final row in await _gateway.answers(stepIds: kinds.keys.toSet()))
          ?_decode(row, kinds[row.stepId]),
      ]);

  /// Records an answer to the step [stepId], made now.
  Future<void> record(
    String stepId,
    AnswerOutcome outcome, [
    ExerciseAnswer? answer,
  ]) async {
    await _gateway.insert([
      (
        stepId: stepId,
        answeredAt: clock.now().toUtc(),
        outcome: outcome.value,
        answer: answer == null ? null : encodeAnswer(answer),
      ),
    ]);
    _changes.add(null);
  }

  /// Starts the steps [stepIds] afresh, now; returns when, for
  /// [undoReset].
  Future<DateTime> reset(Set<String> stepIds) async {
    final at = clock.now().toUtc();
    await _gateway.insert([
      for (final stepId in stepIds)
        (
          stepId: stepId,
          answeredAt: at,
          outcome: AnswerOutcome.reset.value,
          answer: null,
        ),
    ]);
    _changes.add(null);
    return at;
  }

  /// Undoes [reset] of [stepIds] at [at].
  Future<void> undoReset(Set<String> stepIds, DateTime at) async {
    await _gateway.deleteResets(stepIds, at);
    _changes.add(null);
  }

  /// The answers to the steps [stepIds] as the log holds them, fresh
  /// starts included, unordered: for an archive.
  Future<List<LoggedAnswer>> answersOf(Set<String> stepIds) async => [
    for (final row in await _gateway.answers(stepIds: stepIds))
      (
        stepId: row.stepId,
        answeredAt: row.answeredAt,
        outcome: row.outcome,
        answer: row.answer,
      ),
  ];

  /// Appends [answers] as they were logged elsewhere (an archive's), each
  /// at its own time.
  Future<void> recordAll(List<LoggedAnswer> answers) async {
    if (answers.isEmpty) {
      return;
    }
    await _gateway.insert(answers);
    _changes.add(null);
  }

  /// When steps were done (answered right, or passed), in UTC and in time
  /// order, for the dashboard's activity.
  Future<List<DateTime>> doneTimes() async => [
    for (final row in await _gateway.answers())
      if (row.outcome == AnswerOutcome.right.value ||
          row.outcome == AnswerOutcome.continued.value)
        row.answeredAt,
  ]..sort();

  /// Stops following remote changes.
  Future<void> dispose() async {
    await _remoteChanges.cancel();
    await _changes.close();
  }

  StepAnswer? _decode(AnswerRow row, StepKind? kind) {
    final outcome = AnswerOutcome.of(row.outcome);
    if (outcome == null || kind == null) {
      return null;
    }
    ExerciseAnswer? answer;
    if (row.answer case final text?) {
      try {
        answer = decodeAnswer(kind, text);
      } on FormatException catch (error) {
        log('Unread answer ${row.id}: ${error.message}', name: 'Paths');
      }
    }
    return StepAnswer(
      id: row.id,
      stepId: row.stepId,
      at: row.answeredAt,
      outcome: outcome,
      answer: answer,
    );
  }
}
