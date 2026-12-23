import 'dart:typed_data';

import 'package:halkyone_content/halkyone_content.dart';
import 'package:halkyone_core/halkyone_core.dart';
import 'package:halkyone_halkyon_client/halkyone_halkyon_client.dart'
    as protocol;
import 'package:halkyone_halkyon_core/core/content/payload.dart';
import 'package:halkyone_halkyon_core/core/privacy/data/privacy.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/data/learning_path_gateway.dart';
import 'package:serverpod_offline_sync_client/offline_sync.dart';

/// [LearningPathGateway] on the person's local database, which the sync
/// engine keeps in step with their other devices. Step revisions record
/// [_authorId] as their author. In a private studyset, paths and step
/// revisions are sealed with their tree's key ([Privacy], ADR 0019); one
/// that doesn't open here reads as blank.
class SyncLearningPathGateway(
  final OfflineSyncDatabaseSession _db,
  final SyncRequests _sync,
  final String _authorId,
  final Privacy _privacy,
  final SpaceWrites _writes,
) implements LearningPathGateway {
  @override
  Future<List<PathRow>> paths({String? studysetId}) async {
    await _privacy.keys.refresh();
    final treeKey = await _privacy.treeKeys();
    return [
      for (final path in await protocol.LearningPath.db.find(
        _db,
        where: studysetId == null
            ? null
            : (t) => t.studysetId.equals(_uuid(studysetId)),
      ))
        (
          id: path.id!.uuid,
          studysetId: path.studysetId.uuid,
          position: path.position,
          payload: _opened(
            'learning_path',
            path.id!.uuid,
            (keyId: path.keyId, nonce: path.nonce, payload: path.payload),
            bound: 'studyset:${path.studysetId.uuid}',
            item: 'path:${path.id!.uuid}',
            treeKey: treeKey(path.studysetId.uuid),
          ),
        ),
    ];
  }

  /// [envelope]'s payload opened as [item]'s, [bound] to the row it
  /// belongs to, in a tree with [treeKey]; blank where it doesn't open here,
  /// or isn't trusted there.
  ByteData _opened(
    String table,
    String id,
    Envelope envelope, {
    required String bound,
    required String item,
    required String? treeKey,
  }) => switch (_privacy.openItem(
    envelope,
    table: table,
    id: id,
    bound: bound,
    item: item,
    treeKey: treeKey,
  )) {
    Readable(:final payload) => payload,
    Locked() => redactedPayload,
  };

  @override
  Future<String> insertPath({
    String? id,
    required String studysetId,
    required String position,
    required ByteData payload,
  }) async {
    final uuid = id == null ? Privacy.newId() : _uuid(id);
    final sealed = _privacy.seal(
      payload,
      keyId: await _privacy.keyToWriteIn(studysetId),
      table: 'learning_path',
      id: uuid.uuid,
      bound: 'studyset:$studysetId',
      item: 'path:${uuid.uuid}',
    );
    final pathRow = protocol.LearningPath(
      id: uuid,
      studysetId: _uuid(studysetId),
      position: position,
      keyId: sealed.keyId,
      nonce: sealed.nonce,
      payload: sealed.payload,
    );
    final path = await _writes.forNew(
      pathRow,
      (transaction) => protocol.LearningPath.db.insertRow(
        _db,
        pathRow,
        transaction: transaction,
      ),
    );
    _sync.requestSync();
    return path.id!.uuid;
  }

  @override
  Future<void> updatePathPayload(String id, ByteData payload) async {
    if (await protocol.LearningPath.db.findById(_db, _uuid(id))
        case final path?) {
      final sealed = _privacy.seal(
        payload,
        keyId: await _privacy.keyOfPath(id),
        table: 'learning_path',
        id: id,
        bound: 'studyset:${path.studysetId.uuid}',
        item: 'path:$id',
      );
      // Only the named columns change (ADR 0001, rule 1).
      await _writes.forRows(
        protocol.LearningPath.t,
        [path.id!],
        (transaction, _) => protocol.LearningPath.db.updateRow(
          _db,
          path.copyWith(
            keyId: sealed.keyId,
            nonce: sealed.nonce,
            payload: sealed.payload,
          ),
          columns: (t) => [t.keyId, t.nonce, t.payload],
          transaction: transaction,
        ),
      );
      _sync.requestSync();
    }
  }

  @override
  Future<void> updatePathPosition(String id, String position) async {
    if (await protocol.LearningPath.db.findById(_db, _uuid(id))
        case final path?) {
      await _writes.forRows(
        protocol.LearningPath.t,
        [path.id!],
        (transaction, _) => protocol.LearningPath.db.updateRow(
          _db,
          path.copyWith(position: position),
          columns: (t) => [t.position],
          transaction: transaction,
        ),
      );
      _sync.requestSync();
    }
  }

  @override
  Future<void> deletePath(String id) async {
    await protocol.LearningPathTag.db.deleteWhere(
      _db,
      where: (t) => t.pathId.equals(_uuid(id)),
    );
    await _writes.forRows(
      protocol.LearningPath.t,
      [_uuid(id)],
      (transaction, _) => protocol.LearningPath.db.deleteWhere(
        _db,
        where: (t) => t.id.equals(_uuid(id)),
        transaction: transaction,
      ),
    );
    _sync.requestSync();
  }

  @override
  Future<List<StepRow>> steps(Set<String> pathIds) async {
    if (pathIds.isEmpty) {
      return const [];
    }
    return [
      for (final step in await protocol.LearningPathStep.db.find(
        _db,
        where: (t) => t.pathId.inSet({for (final id in pathIds) _uuid(id)}),
      ))
        (
          id: step.id!.uuid,
          pathId: step.pathId.uuid,
          position: step.position,
          kind: step.kind,
        ),
    ];
  }

  @override
  Future<List<StepRevisionRow>> revisions(Set<String> stepIds) async {
    if (stepIds.isEmpty) {
      return const [];
    }
    await _privacy.keys.refresh();
    final ids = {for (final id in stepIds) _uuid(id)};
    final treeKey = await _privacy.treeKeys();
    final pathOf = {
      for (final step in await protocol.LearningPathStep.db.find(
        _db,
        where: (t) => t.id.inSet(ids),
      ))
        step.id!.uuid: step.pathId,
    };
    final studysetOf = pathOf.isEmpty
        ? const <String, String>{}
        : {
            for (final path in await protocol.LearningPath.db.find(
              _db,
              where: (t) => t.id.inSet(<protocol.UuidValue>{...pathOf.values}),
            ))
              path.id!.uuid: path.studysetId.uuid,
          };
    String? treeKeyOf(String stepId) =>
        switch (studysetOf[pathOf[stepId]?.uuid]) {
          final studyset? => treeKey(studyset),
          null => null,
        };
    return [
      for (final revision in await protocol.LearningPathStepRevision.db.find(
        _db,
        where: (t) => t.stepId.inSet(ids),
      ))
        (
          id: revision.id!.uuid,
          stepId: revision.stepId.uuid,
          parents: {for (final parent in revision.parents) parent.uuid},
          payload: _opened(
            'learning_path_step_revision',
            revision.id!.uuid,
            (
              keyId: revision.keyId,
              nonce: revision.nonce,
              payload: revision.payload,
            ),
            bound: 'step:${revision.stepId.uuid}',
            item: 'step:${revision.stepId.uuid}',
            treeKey: treeKeyOf(revision.stepId.uuid),
          ),
        ),
    ];
  }

  @override
  Future<({String stepId, String revisionId})> insertStep({
    required String pathId,
    required String position,
    required String kind,
    required ByteData payload,
  }) async {
    // Refused before anything is written where this device may write
    // nothing (the final reading of 22 Oct).
    await _privacy.keyOfPath(pathId);
    final stepRow = protocol.LearningPathStep(
      pathId: _uuid(pathId),
      position: position,
      kind: kind,
    );
    final step = await _writes.forNew(
      stepRow,
      (transaction) => protocol.LearningPathStep.db.insertRow(
        _db,
        stepRow,
        transaction: transaction,
      ),
    );
    final revisionId = await insertRevision(
      stepId: step.id!.uuid,
      parents: const {},
      payload: payload,
    );
    return (stepId: step.id!.uuid, revisionId: revisionId);
  }

  @override
  Future<List<String>> insertSteps(
    String pathId,
    List<NewStepRow> steps, {
    List<String>? ids,
  }) async {
    if (steps.isEmpty) {
      return const [];
    }
    final keyId = await _privacy.keyOfPath(pathId);
    // Made here, so the router places the steps by their path.
    final made = [
      for (final (i, _) in steps.indexed)
        if (ids?[i] case final id?) _uuid(id) else Privacy.newId(),
    ];
    // All in their path's space, with their first revisions.
    await _writes.forNewRows(
      [
        for (final (i, step) in steps.indexed)
          protocol.LearningPathStep(
            id: made[i],
            pathId: _uuid(pathId),
            position: step.position,
            kind: step.kind,
          ),
      ],
      (transaction, rows) async {
        await protocol.LearningPathStep.db.insert(
          _db,
          rows,
          transaction: transaction,
        );
        await protocol.LearningPathStepRevision.db.insert(_db, [
          for (final (i, step) in steps.indexed)
            _newRevision(made[i], const [], step.payload, keyId),
        ], transaction: transaction);
      },
    );
    _sync.requestSync();
    return [for (final id in made) id.uuid];
  }

  @override
  Future<String> insertRevision({
    required String stepId,
    required Set<String> parents,
    required ByteData payload,
  }) async {
    final revisionRow = _newRevision(
      _uuid(stepId),
      parents,
      payload,
      await _privacy.keyOfStep(stepId),
    );
    final revision = await _writes.forNew(
      revisionRow,
      (transaction) => protocol.LearningPathStepRevision.db.insertRow(
        _db,
        revisionRow,
        transaction: transaction,
      ),
    );
    _sync.requestSync();
    return revision.id!.uuid;
  }

  /// A new revision of [stepId] with [payload], sealed with [keyId].
  protocol.LearningPathStepRevision _newRevision(
    protocol.UuidValue stepId,
    Iterable<String> parents,
    ByteData payload,
    String? keyId,
  ) {
    final id = Privacy.newId();
    final sealed = _privacy.seal(
      payload,
      keyId: keyId,
      table: 'learning_path_step_revision',
      id: id.uuid,
      bound: 'step:${stepId.uuid}',
      item: 'step:${stepId.uuid}',
    );
    return protocol.LearningPathStepRevision(
      id: id,
      stepId: stepId,
      parents: [for (final parent in parents) _uuid(parent)],
      authorId: _uuid(_authorId),
      keyId: sealed.keyId,
      nonce: sealed.nonce,
      payload: sealed.payload,
    );
  }

  @override
  Future<void> updateStepPosition(String id, String position) async {
    if (await protocol.LearningPathStep.db.findById(_db, _uuid(id))
        case final step?) {
      await _writes.forRows(
        protocol.LearningPathStep.t,
        [step.id!],
        (transaction, _) => protocol.LearningPathStep.db.updateRow(
          _db,
          step.copyWith(position: position),
          columns: (t) => [t.position],
          transaction: transaction,
        ),
      );
      _sync.requestSync();
    }
  }

  @override
  Future<void> blank({String? stepId, String? pathId}) async {
    if (stepId != null) {
      final revisions = await protocol.LearningPathStepRevision.db.find(
        _db,
        where: (t) => t.stepId.equals(_uuid(stepId)),
      );
      // Column-scoped updates, which sync like any other edit (ADR 0002,
      // rule 2), in the step's space.
      await _writes.forRows(
        protocol.LearningPathStep.t,
        [_uuid(stepId)],
        (transaction, _) => protocol.LearningPathStepRevision.db.update(
          _db,
          [
            for (final revision in revisions)
              revision.copyWith(payload: redactedPayload),
          ],
          columns: (t) => [t.payload],
          transaction: transaction,
        ),
      );
    }
    if (pathId != null) {
      await updatePathPayload(pathId, redactedPayload);
    }
    _sync.requestSync();
  }

  @override
  Future<void> deleteStep(String id) async {
    final step = _uuid(id);
    // Its answers go too: no content, but personal study data that would
    // otherwise stay on the server as hidden rows.
    await protocol.LearningPathAnswer.db.deleteWhere(
      _db,
      where: (t) => t.stepId.equals(step),
    );
    // The step with its revisions, in its space.
    await _writes.forRows(protocol.LearningPathStep.t, [step], (
      transaction,
      _,
    ) async {
      await protocol.LearningPathStepRevision.db.deleteWhere(
        _db,
        where: (t) => t.stepId.equals(step),
        transaction: transaction,
      );
      await protocol.LearningPathStep.db.deleteWhere(
        _db,
        where: (t) => t.id.equals(step),
        transaction: transaction,
      );
    });
    _sync.requestSync();
  }

  @override
  Stream<void> get remoteChanges => _sync.merges;

  protocol.UuidValue _uuid(String id) => protocol.UuidValue.withValidation(id);
}
