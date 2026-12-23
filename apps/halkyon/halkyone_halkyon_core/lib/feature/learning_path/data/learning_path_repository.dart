import 'dart:async';
import 'dart:developer';

import 'package:fractional_indexing_dart/fractional_indexing_dart.dart';
import 'package:halkyone_halkyon_core/core/async/watch_reads.dart';
import 'package:halkyone_halkyon_core/core/content/revision_merge.dart';
import 'package:halkyone_halkyon_core/core/sync/fractional_position.dart';
import 'package:halkyone_halkyon_core/feature/draft/data/suggested_gateways.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/data/learning_path_gateway.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/data/learning_path_payload.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/data/learning_path_step_payload.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/model/exercise.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/model/learning_path.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/model/learning_path_step.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/model/step_content.dart';

/// The person's learning paths and their steps (decided 2026-10-02): a
/// path's own content in its row, the last writer winning, as a studyset's;
/// a step's content as append-only revisions merged per field (ADR 0003), as
/// a card's; both ordered by a fractional index.
class LearningPathRepository(final LearningPathGateway _gateway) {
  this {
    _remoteChanges = _gateway.remoteChanges.listen((_) => _changes.add(null));
  }

  final _changes = StreamController<void>.broadcast();
  late final StreamSubscription<void> _remoteChanges;

  /// Fires after every change of any path or step, made on this device or
  /// synced from another.
  Stream<void> get changes => _changes.stream;

  /// The paths of [studysetId] in order, now and after every change.
  Stream<List<LearningPath>> watchPaths(String studysetId) =>
      _watch(() => pathsOf(studysetId), 'paths');

  /// The paths of [studysetId] on this device right now, in order.
  Future<List<LearningPath>> pathsOf(String studysetId) async => [
    for (final row in await _gateway.paths(studysetId: studysetId))
      ?_decodePath(row),
  ]..sort((a, b) => _byPosition(a.position, a.id, b.position, b.id));

  /// How many paths each studyset holds, by the studyset's id; studysets
  /// without paths are left out.
  Future<Map<String, int>> countsByStudyset() async {
    final counts = <String, int>{};
    for (final path in await _gateway.paths()) {
      counts.update(path.studysetId, (count) => count + 1, ifAbsent: () => 1);
    }
    return counts;
  }

  /// Creates a path with [content] at the end of [studysetId], as [id] where
  /// given (an archive's, decided 5 Dec 2026); returns its id.
  Future<String> createPath(
    String studysetId,
    LearningPathContent content, {
    String? id,
  }) async {
    final stored = await _gateway.insertPath(
      id: id,
      studysetId: studysetId,
      position: FractionalIndexing.generateKeyBetween(
        lastPosition([
          for (final row in await _gateway.paths(studysetId: studysetId))
            row.position,
        ]),
        null,
      ),
      payload: encodeLearningPathPayload(content.normalized),
    );
    _changes.add(null);
    return stored;
  }

  /// The ids of the paths of [studysetId] on this device.
  Future<Set<String>> pathIdsIn(String studysetId) async => {
    for (final row in await _gateway.paths(studysetId: studysetId)) row.id,
  };

  /// The ids of the steps of [pathId] on this device.
  Future<Set<String>> stepIdsOf(String pathId) async => {
    for (final row in await _gateway.steps({pathId})) row.id,
  };

  /// Replaces the path [id]'s content; the last writer wins.
  Future<void> updatePath(String id, LearningPathContent content) async {
    await _gateway.updatePathPayload(
      id,
      encodeLearningPathPayload(content.normalized),
    );
    _changes.add(null);
  }

  /// Moves the path [id] to [toIndex] among the paths of [studysetId] the
  /// list shows: those [hidden] (their deletion can still be undone) left
  /// out, as the list leaves them out.
  Future<void> movePath(
    String studysetId,
    String id, {
    required int toIndex,
    Set<String> hidden = const {},
  }) async {
    final others = [
      for (final path in await pathsOf(studysetId))
        if (path.id != id && !hidden.contains(path.id))
          (id: path.id, position: path.position),
    ];
    for (final MapEntry(key: moved, value: position) in placeAmong(
      others,
      toIndex,
      id,
    ).entries) {
      await _gateway.updatePathPosition(moved, position);
    }
    _changes.add(null);
  }

  /// Deletes the path [id] with its steps, each blanked first (ADR 0002,
  /// rule 2), then the path's own content.
  Future<void> deletePath(String id) async {
    await _deletePathNow(id);
    _changes.add(null);
  }

  /// Deletes every path of [studysetId] as [deletePath] does, before the
  /// studyset itself goes.
  Future<void> deleteAllOf(String studysetId) async {
    for (final path in await _gateway.paths(studysetId: studysetId)) {
      await _deletePathNow(path.id);
    }
    _changes.add(null);
  }

  /// The steps of [pathId] in order, now and after every change.
  Stream<List<LearningPathStep>> watchSteps(String pathId) =>
      _watch(() => stepsOf(pathId), 'steps');

  /// The steps of [pathId] on this device right now, in order; steps of a
  /// kind this app doesn't know, or that it can't read, are left out.
  Future<List<LearningPathStep>> stepsOf(String pathId) async {
    final rows = await _gateway.steps({pathId});
    final kinds = {for (final row in rows) row.id: ?StepKind.of(row.kind)};
    final revisionsByStep = <String, List<StepRevision>>{};
    for (final row in await _gateway.revisions(kinds.keys.toSet())) {
      if (_decodeRevision(row, kinds[row.stepId]!) case final revision?) {
        (revisionsByStep[row.stepId] ??= []).add(revision);
      }
    }
    return [
      for (final row in rows)
        if (kinds[row.id] case final kind?)
          if (mergeStepRevisions(revisionsByStep[row.id] ?? const [])
              case final merged?)
            LearningPathStep(
              id: row.id,
              position: row.position,
              kind: kind,
              content: merged.content,
              heads: merged.heads,
              conflicts: merged.conflicts,
            ),
    ]..sort((a, b) => _byPosition(a.position, a.id, b.position, b.id));
  }

  /// The step [id] on this device now, with the path it is in; null when
  /// there is none.
  Future<({LearningPathStep step, String pathId})?> stepById(String id) async {
    final paths = {for (final path in await _gateway.paths()) path.id};
    final row = (await _gateway.steps(
      paths,
    )).where((step) => step.id == id).firstOrNull;
    if (row == null) {
      return null;
    }
    final step = (await stepsOf(
      row.pathId,
    )).where((step) => step.id == id).firstOrNull;
    return step == null ? null : (step: step, pathId: row.pathId);
  }

  /// Creates a step of [kind] with [content] at the end of [pathId]; returns
  /// its id and its first revision's, for the next edit to build on.
  Future<({String stepId, String revisionId})> createStep(
    String pathId,
    StepKind kind,
    StepContent content,
  ) async {
    final ids = await _gateway.insertStep(
      pathId: pathId,
      position: FractionalIndexing.generateKeyBetween(
        lastPosition([
          for (final row in await _gateway.steps({pathId})) row.position,
        ]),
        null,
      ),
      kind: kind.value,
      payload: encodeStepPayload(content.normalized),
    );
    _changes.add(null);
    return ids;
  }

  /// Creates steps of the kinds and with the contents [steps] at the end of
  /// [pathId], in order, at once, as one change (an import's or a copy's,
  /// often dozens; one change each had everything following the paths read
  /// again after every step); returns their ids in the same order. [ids],
  /// where given, each step's id, as `CardRepository.createAll` takes them.
  Future<List<String>> createSteps(
    String pathId,
    List<({StepKind kind, StepContent content})> steps, {
    List<String>? ids,
  }) async {
    if (steps.isEmpty) {
      return const [];
    }
    final positions = FractionalIndexing.generateNKeysBetween(
      lastPosition([
        for (final row in await _gateway.steps({pathId})) row.position,
      ]),
      null,
      steps.length,
    );
    final written = await _gateway.insertSteps(pathId, [
      for (final (i, (:kind, :content)) in steps.indexed)
        (
          position: positions[i],
          kind: kind.value,
          payload: encodeStepPayload(content.normalized),
        ),
    ], ids: ids);
    _changes.add(null);
    return written;
  }

  /// Stores [content] as the next revision of the step [stepId], replacing
  /// [basedOn]: the revisions the edit started from (all current heads to
  /// settle a conflict), so another device's edit merges with it (ADR 0003).
  /// Returns the new revision's id.
  Future<String> saveStep(
    String stepId,
    StepContent content, {
    required Set<String> basedOn,
  }) async {
    final id = await _gateway.insertRevision(
      stepId: stepId,
      parents: basedOn,
      payload: encodeStepPayload(content.normalized),
    );
    _changes.add(null);
    return id;
  }

  /// Writes what [update] makes of the step [stepId], of [kind], as it was
  /// when it last took a release of the published studyset it was copied
  /// from (ADR 0005, rule 4): the first of its revisions with the origin it
  /// has now, as a revision beside whatever came after, so what the person
  /// changed since stays and a side both changed is a conflict to settle.
  /// [UpdateTaken.none], writing nothing, for a step of the person's own.
  Future<UpdateTaken> takeStepRelease(
    String stepId,
    StepKind kind,
    StepContent Function(StepContent base) update,
  ) async {
    // Revision ids sort by when they were written.
    final revisions = [
      for (final row in await _gateway.revisions({stepId}))
        ?_decodeRevision(row, kind),
    ]..sort((a, b) => a.id.compareTo(b.id));
    final origin = mergeStepRevisions(revisions)?.content.published;
    final base = revisions
        .where((revision) => revision.content.published == origin)
        .firstOrNull;
    if (origin == null || base == null) {
      return UpdateTaken.none;
    }
    final content = update(base.content).normalized;
    final id = await saveStep(stepId, content, basedOn: {base.id});
    final merged = mergeStepRevisions([
      ...revisions,
      StepRevision(id: id, parents: {base.id}, content: content),
    ]);
    return (merged?.conflicts.isEmpty ?? true)
        ? UpdateTaken.taken
        : UpdateTaken.toSettle;
  }

  /// Moves the step [id] to [toIndex] among the steps of [pathId] the
  /// editor shows: those [hidden] (their deletion can still be undone) left
  /// out, as it leaves them out.
  Future<void> moveStep(
    String pathId,
    String id, {
    required int toIndex,
    Set<String> hidden = const {},
  }) async {
    final others = [
      for (final row in await _gateway.steps({pathId}))
        if (row.id != id && !hidden.contains(row.id))
          (id: row.id, position: row.position),
    ]..sort((a, b) => _byPosition(a.position, a.id, b.position, b.id));
    for (final MapEntry(key: moved, value: position) in placeAmong(
      others,
      toIndex,
      id,
    ).entries) {
      await _gateway.updateStepPosition(moved, position);
    }
    _changes.add(null);
  }

  /// Deletes the step [id], its revisions blanked first (ADR 0002, rule 2).
  Future<void> deleteStep(String id) async {
    await _gateway.blank(stepId: id);
    await _gateway.deleteStep(id);
    _changes.add(null);
  }

  /// Stops following remote changes.
  /// A repository of its own reading what accepting the draft [layer] is
  /// made of would leave, and writing nothing (Halkyon's ADR 0065, D17).
  /// Its own to dispose.
  LearningPathRepository suggesting(SuggestedLayer layer) =>
      LearningPathRepository(
        SuggestedLearningPathGateway(_gateway, layer),
      );

  Future<void> dispose() async {
    await _remoteChanges.cancel();
    await _changes.close();
  }

  Future<void> _deletePathNow(String id) async {
    for (final step in await _gateway.steps({id})) {
      await _gateway.blank(stepId: step.id);
      await _gateway.deleteStep(step.id);
    }
    await _gateway.blank(pathId: id);
    await _gateway.deletePath(id);
  }

  /// [read] now and after every change, one read after another, so an older
  /// list never overtakes a newer one. A failed read arrives as an error;
  /// the next change reads again.
  Stream<T> _watch<T>(Future<T> Function() read, String what) =>
      watchReads(_changes.stream, read, what: what, logName: 'Paths');

  LearningPath? _decodePath(PathRow row) {
    try {
      return LearningPath(
        id: row.id,
        studysetId: row.studysetId,
        position: row.position,
        content: decodeLearningPathPayload(row.payload),
      );
    } on FormatException catch (error) {
      log('Skipped path ${row.id}: ${error.message}', name: 'Paths');
      return null;
    }
  }

  StepRevision? _decodeRevision(StepRevisionRow row, StepKind kind) {
    try {
      return StepRevision(
        id: row.id,
        parents: row.parents,
        content: decodeStepPayload(row.payload, kind),
      );
    } on FormatException catch (error) {
      log('Skipped step revision ${row.id}: ${error.message}', name: 'Paths');
      return null;
    }
  }
}

/// By position; ties by id, which sorts by creation.
int _byPosition(String a, String aId, String b, String bId) =>
    switch (a.compareTo(b)) {
      0 => aId.compareTo(bId),
      final order => order,
    };
