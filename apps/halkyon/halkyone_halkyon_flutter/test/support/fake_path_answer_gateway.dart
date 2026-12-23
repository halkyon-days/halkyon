import 'dart:async';

import 'package:halkyone_halkyon_core/feature/learning_path/data/path_answer_gateway.dart';

/// A [PathAnswerGateway] in memory; answers are `answer-0001`, … in the
/// order of writing, as UUID v7s are, and [receiveRemote] plays a sync that
/// brought another device's answer.
class FakePathAnswerGateway() implements PathAnswerGateway {
  final _answers = <AnswerRow>[];
  final _remoteChanges = StreamController<void>.broadcast();
  var _nextId = 1;

  /// Stores [answer] as if another device had written it and a sync had
  /// brought it here.
  void receiveRemote(AnswerRow answer) {
    _answers.add(answer);
    _remoteChanges.add(null);
  }

  @override
  Future<List<AnswerRow>> answers({Set<String>? stepIds}) async => [
    for (final answer in _answers)
      if (stepIds == null || stepIds.contains(answer.stepId)) answer,
  ];

  @override
  Future<void> insert(List<LoggedAnswer> answers) async {
    for (final answer in answers) {
      _answers.add((
        id: 'answer-${(_nextId++).toString().padLeft(4, '0')}',
        stepId: answer.stepId,
        answeredAt: answer.answeredAt,
        outcome: answer.outcome,
        answer: answer.answer,
      ));
    }
  }

  @override
  Future<void> deleteResets(Set<String> stepIds, DateTime at) async {
    _answers.removeWhere(
      (answer) =>
          answer.outcome == 'reset' &&
          stepIds.contains(answer.stepId) &&
          answer.answeredAt == at,
    );
  }

  @override
  Stream<void> get remoteChanges => _remoteChanges.stream;
}
