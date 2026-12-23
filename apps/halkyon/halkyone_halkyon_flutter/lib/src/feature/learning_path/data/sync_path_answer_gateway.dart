import 'dart:convert';
import 'dart:typed_data';

import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_halkyon_client/halkyone_halkyon_client.dart'
    as protocol;
import 'package:halkyone_halkyon_core/core/privacy/data/privacy.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/data/path_answer_gateway.dart';
import 'package:serverpod_offline_sync_client/offline_sync.dart';

/// [PathAnswerGateway] on the person's local database, which the sync
/// engine keeps in step with their other devices. In a private studyset the
/// answer itself is sealed with its tree's key ([Privacy], ADR 0019), its
/// outcome and time readable; one that doesn't open here has no answer.
class SyncPathAnswerGateway(
  final OfflineSyncDatabaseSession _db,
  final SyncService _sync,
  final Privacy _privacy,
) implements PathAnswerGateway {
  @override
  Future<List<AnswerRow>> answers({Set<String>? stepIds}) async {
    if (stepIds != null && stepIds.isEmpty) {
      return const [];
    }
    await _privacy.keys.refresh();
    final treeKey = await _privacy.stepTreeKeys(stepIds);
    return [
      for (final answer in await protocol.LearningPathAnswer.db.find(
        _db,
        where: stepIds == null
            ? null
            : (t) => t.stepId.inSet({
                for (final id in stepIds) protocol.UuidValue.withValidation(id),
              }),
      ))
        (
          id: answer.id!.uuid,
          stepId: answer.stepId.uuid,
          answeredAt: answer.answeredAt,
          outcome: answer.outcome,
          answer: _opened(answer, treeKey(answer.stepId.uuid)),
        ),
    ];
  }

  /// [row]'s answer as written, null where it has none, it doesn't open,
  /// or it isn't trusted in a tree with [treeKey].
  String? _opened(protocol.LearningPathAnswer row, String? treeKey) {
    final answer = row.answer;
    final envelope = answer == null
        ? null
        : Privacy.answerEnvelope(row.keyId, row.nonce, answer);
    if (envelope == null) {
      return null;
    }
    return switch (_privacy.openItem(
      envelope,
      table: 'learning_path_answer',
      id: row.id!.uuid,
      column: 'answer',
      bound: 'step:${row.stepId.uuid}',
      item: 'answers:${row.stepId.uuid}',
      treeKey: treeKey,
    )) {
      Readable(:final payload) => utf8.decode(
        Uint8List.sublistView(payload),
        allowMalformed: true,
      ),
      Locked() => null,
    };
  }

  @override
  Future<void> insert(List<LoggedAnswer> answers) async {
    if (answers.isEmpty) {
      return;
    }
    final keys = <String, String?>{
      for (final stepId in {for (final answer in answers) answer.stepId})
        stepId: await _privacy.keyOfAnswer(stepId),
    };
    await protocol.LearningPathAnswer.db.insert(_db, [
      for (final answer in answers) _newAnswer(answer, keys[answer.stepId]),
    ]);
    _sync.requestSync();
  }

  /// [answer]'s row, its answer sealed with [keyId].
  protocol.LearningPathAnswer _newAnswer(LoggedAnswer answer, String? keyId) {
    final id = Privacy.newId();
    final text = answer.answer;
    final sealed = text == null
        ? null
        : _privacy.seal(
            ByteData.sublistView(utf8.encode(text)),
            keyId: keyId,
            table: 'learning_path_answer',
            id: id.uuid,
            column: 'answer',
            bound: 'step:${answer.stepId}',
            item: 'answers:${answer.stepId}',
          );
    return protocol.LearningPathAnswer(
      id: id,
      stepId: protocol.UuidValue.withValidation(answer.stepId),
      answeredAt: answer.answeredAt,
      outcome: answer.outcome,
      answer: sealed == null ? null : Privacy.answerText(sealed),
      keyId: sealed?.keyId,
      nonce: sealed?.nonce,
    );
  }

  @override
  Future<void> deleteResets(Set<String> stepIds, DateTime at) async {
    if (stepIds.isEmpty) {
      return;
    }
    await protocol.LearningPathAnswer.db.deleteWhere(
      _db,
      where: (t) =>
          t.stepId.inSet({
            for (final id in stepIds) protocol.UuidValue.withValidation(id),
          }) &
          t.outcome.equals('reset') &
          t.answeredAt.equals(at),
    );
    _sync.requestSync();
  }

  @override
  Stream<void> get remoteChanges => _sync.merges;
}
