import 'dart:async';
import 'dart:typed_data';

import 'package:halkyone_halkyon_core/core/content/payload.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/data/learning_path_gateway.dart';

/// A [LearningPathGateway] in memory. Ids sort by creation, as UUID v7 ids
/// do: paths are `path-0001`, …, steps `step-0002`, …, revisions
/// `srev-0003`, …; [receiveRemoteRevision] plays a sync that brought another
/// device's edit.
class FakeLearningPathGateway() implements LearningPathGateway {
  final _paths = <String, PathRow>{};
  final _steps = <String, StepRow>{};
  final _revisions = <String, StepRevisionRow>{};
  final _remoteChanges = StreamController<void>.broadcast();
  var _nextId = 1;

  /// Every step revision written on this device, in order.
  final written = <StepRevisionRow>[];

  /// While set, a new step waits for it to complete before it is stored, as
  /// on a slow device: what shows while steps come in can be seen.
  Completer<void>? holdSteps;

  /// The deletion steps, in order: `blank step <id>`, `blank path <id>`,
  /// `delete step <id>`, `delete path <id>`.
  final deletions = <String>[];

  /// The payload each step revision holds now, by revision id.
  Map<String, ByteData> get revisionPayloads => {
    for (final revision in _revisions.values) revision.id: revision.payload,
  };

  /// The payload the path [id] holds now; null once deleted.
  ByteData? pathPayload(String id) => _paths[id]?.payload;

  /// Stores a step revision as if another device had written it and a sync
  /// had brought it here.
  void receiveRemoteRevision({
    required String id,
    required String stepId,
    required Set<String> parents,
    required ByteData payload,
  }) {
    _revisions[id] = (
      id: id,
      stepId: stepId,
      parents: parents,
      payload: payload,
    );
    _remoteChanges.add(null);
  }

  @override
  Future<List<PathRow>> paths({String? studysetId}) async => [
    for (final path in _paths.values)
      if (studysetId == null || path.studysetId == studysetId) path,
  ];

  @override
  Future<String> insertPath({
    String? id,
    required String studysetId,
    required String position,
    required ByteData payload,
  }) async {
    final made = id ?? _newId('path');
    _paths[made] = (
      id: made,
      studysetId: studysetId,
      position: position,
      payload: payload,
    );
    return made;
  }

  @override
  Future<void> updatePathPayload(String id, ByteData payload) async {
    if (_paths[id] case final path?) {
      _paths[id] = (
        id: id,
        studysetId: path.studysetId,
        position: path.position,
        payload: payload,
      );
    }
  }

  @override
  Future<void> updatePathPosition(String id, String position) async {
    if (_paths[id] case final path?) {
      _paths[id] = (
        id: id,
        studysetId: path.studysetId,
        position: position,
        payload: path.payload,
      );
    }
  }

  @override
  Future<void> deletePath(String id) async {
    deletions.add('delete path $id');
    _paths.remove(id);
  }

  @override
  Future<List<StepRow>> steps(Set<String> pathIds) async => [
    for (final step in _steps.values)
      if (pathIds.contains(step.pathId)) step,
  ];

  @override
  Future<List<StepRevisionRow>> revisions(Set<String> stepIds) async => [
    for (final revision in _revisions.values)
      if (stepIds.contains(revision.stepId)) revision,
  ];

  @override
  Future<({String stepId, String revisionId})> insertStep({
    String? id,
    required String pathId,
    required String position,
    required String kind,
    required ByteData payload,
  }) async {
    await holdSteps?.future;
    final made = id ?? _newId('step');
    _steps[made] = (id: made, pathId: pathId, position: position, kind: kind);
    final revisionId = await insertRevision(
      stepId: made,
      parents: const {},
      payload: payload,
    );
    return (stepId: made, revisionId: revisionId);
  }

  @override
  Future<List<String>> insertSteps(
    String pathId,
    List<NewStepRow> steps, {
    List<String>? ids,
  }) async => [
    for (final (i, step) in steps.indexed)
      (await insertStep(
        id: ids?[i],
        pathId: pathId,
        position: step.position,
        kind: step.kind,
        payload: step.payload,
      )).stepId,
  ];

  @override
  Future<String> insertRevision({
    required String stepId,
    required Set<String> parents,
    required ByteData payload,
  }) async {
    final revision = (
      id: _newId('srev'),
      stepId: stepId,
      parents: parents,
      payload: payload,
    );
    _revisions[revision.id] = revision;
    written.add(revision);
    return revision.id;
  }

  @override
  Future<void> updateStepPosition(String id, String position) async {
    if (_steps[id] case final step?) {
      _steps[id] = (
        id: id,
        pathId: step.pathId,
        position: position,
        kind: step.kind,
      );
    }
  }

  @override
  Future<void> blank({String? stepId, String? pathId}) async {
    if (stepId != null) {
      deletions.add('blank step $stepId');
      for (final revision in [..._revisions.values]) {
        if (revision.stepId == stepId) {
          _revisions[revision.id] = (
            id: revision.id,
            stepId: stepId,
            parents: revision.parents,
            payload: redactedPayload,
          );
        }
      }
    }
    if (pathId != null) {
      deletions.add('blank path $pathId');
      await updatePathPayload(pathId, redactedPayload);
    }
  }

  @override
  Future<void> deleteStep(String id) async {
    deletions.add('delete step $id');
    _steps.remove(id);
  }

  @override
  Stream<void> get remoteChanges => _remoteChanges.stream;

  String _newId(String kind) =>
      '$kind-${(_nextId++).toString().padLeft(4, '0')}';
}
