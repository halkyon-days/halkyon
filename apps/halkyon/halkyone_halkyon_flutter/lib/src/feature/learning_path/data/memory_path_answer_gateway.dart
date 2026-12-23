import 'package:halkyone_halkyon_core/feature/learning_path/data/path_answer_gateway.dart';

/// Answers kept in memory alone, gone with it: a learning path tried in a
/// suggestion, as a learner would work through it, records nothing of the
/// person's (Halkyon's ADR 0065, D17).
class MemoryPathAnswerGateway() implements PathAnswerGateway {
  final _answers = <AnswerRow>[];
  var _next = 0;

  @override
  Future<List<AnswerRow>> answers({Set<String>? stepIds}) async => [
    for (final answer in _answers)
      if (stepIds == null || stepIds.contains(answer.stepId)) answer,
  ];

  @override
  Future<void> insert(List<LoggedAnswer> answers) async {
    for (final answer in answers) {
      _answers.add((
        id: 'memory-${_next++}',
        stepId: answer.stepId,
        answeredAt: answer.answeredAt,
        outcome: answer.outcome,
        answer: answer.answer,
      ));
    }
  }

  @override
  Future<void> deleteResets(Set<String> stepIds, DateTime at) async =>
      _answers.removeWhere(
        (answer) =>
            answer.outcome == 'reset' &&
            stepIds.contains(answer.stepId) &&
            answer.answeredAt == at,
      );

  @override
  Stream<void> get remoteChanges => const Stream.empty();
}
