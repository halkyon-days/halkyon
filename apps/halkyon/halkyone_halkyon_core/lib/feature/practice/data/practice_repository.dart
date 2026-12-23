import 'dart:async';
import 'dart:developer';
import 'dart:typed_data';

import 'package:fractional_indexing_dart/fractional_indexing_dart.dart';
import 'package:halkyone_halkyon_core/core/async/watch_reads.dart';
import 'package:halkyone_halkyon_core/core/content/revision_merge.dart';
import 'package:halkyone_halkyon_core/core/sync/fractional_position.dart';
import 'package:halkyone_halkyon_core/feature/practice/data/practice_gateway.dart';
import 'package:halkyone_halkyon_core/feature/practice/data/practice_payload.dart';
import 'package:halkyone_halkyon_core/feature/practice/model/environment_content.dart';
import 'package:halkyone_halkyon_core/feature/practice/model/practice_item.dart';
import 'package:halkyone_halkyon_core/feature/practice/model/scenario_content.dart';

/// The person's practice (ADR 0082): the environments and scenarios of their
/// studysets, content kept as append-only revisions (ADR 0001, rule 2),
/// merged field by field when devices edited offline (ADR 0003), ordered by
/// a fractional index.
class PracticeRepository(final PracticeGateway _gateway) {
  this {
    _remoteChanges = _gateway.remoteChanges.listen((_) => _changes.add(null));
  }

  final _changes = StreamController<void>.broadcast();
  late final StreamSubscription<void> _remoteChanges;

  /// Fires after every change of practice, made on this device or synced
  /// from another.
  Stream<void> get changes => _changes.stream;

  /// The environments of [studysetId] in order, now and after every change.
  Stream<List<PracticeEnvironment>> watchEnvironments(String studysetId) =>
      watchReads(
        _changes.stream,
        () => environmentsOf(studysetId),
        what: 'environments',
        logName: 'Practice',
      );

  /// The scenarios of [studysetId] in order, now and after every change.
  Stream<List<PracticeScenario>> watchScenarios(String studysetId) =>
      watchReads(
        _changes.stream,
        () => scenariosOf(studysetId),
        what: 'scenarios',
        logName: 'Practice',
      );

  /// The environments of [studysetId] on this device now, in order.
  Future<List<PracticeEnvironment>> environmentsOf(String studysetId) async =>
      await _merged(
        await _gateway.itemsOf(PracticeKind.environment, studysetId),
        PracticeKind.environment,
        decodeEnvironmentPayload,
        EnvironmentField.values,
      );

  /// The scenarios of [studysetId] on this device now, in order.
  Future<List<PracticeScenario>> scenariosOf(String studysetId) async =>
      await _merged(
        await _gateway.itemsOf(PracticeKind.scenario, studysetId),
        PracticeKind.scenario,
        decodeScenarioPayload,
        ScenarioField.values,
      );

  /// How many scenarios each studyset holds, by its id; those without left
  /// out.
  Future<Map<String, int>> scenarioCountsByStudyset() async {
    final counts = <String, int>{};
    for (final row in await _gateway.allItems(PracticeKind.scenario)) {
      counts.update(row.studysetId, (count) => count + 1, ifAbsent: () => 1);
    }
    return counts;
  }

  /// Creates an environment with [content] at the end of [studysetId]'s;
  /// returns its id and its first revision's.
  Future<({String id, String revisionId})> createEnvironment(
    String studysetId,
    EnvironmentContent content,
  ) => _create(
    PracticeKind.environment,
    studysetId,
    encodeEnvironmentPayload(content.normalized),
  );

  /// Creates a scenario with [content] in the environment [environmentId],
  /// at the end of [studysetId]'s; returns its id and its first revision's.
  Future<({String id, String revisionId})> createScenario(
    String studysetId,
    String environmentId,
    ScenarioContent content,
  ) => _create(
    PracticeKind.scenario,
    studysetId,
    encodeScenarioPayload(content.normalized),
    environmentId: environmentId,
  );

  /// Stores [content] as the next revision of the environment [id],
  /// replacing [basedOn] (every head to settle a conflict); returns its id.
  Future<String> saveEnvironment(
    String id,
    EnvironmentContent content, {
    required Set<String> basedOn,
  }) => _save(
    PracticeKind.environment,
    id,
    encodeEnvironmentPayload(content.normalized),
    basedOn,
  );

  /// Stores [content] as the next revision of the scenario [id], replacing
  /// [basedOn] (every head to settle a conflict); returns its id.
  Future<String> saveScenario(
    String id,
    ScenarioContent content, {
    required Set<String> basedOn,
  }) => _save(
    PracticeKind.scenario,
    id,
    encodeScenarioPayload(content.normalized),
    basedOn,
  );

  /// Deletes the scenario [id] and its reviews, its revisions blanked first
  /// (ADR 0002, rule 2).
  Future<void> deleteScenario(String id) async {
    await _delete(PracticeKind.scenario, id);
    _changes.add(null);
  }

  /// Deletes the environment [id] and every scenario in it, wherever they
  /// are, those first.
  Future<void> deleteEnvironment(String id) async {
    await _deleteEnvironments({id});
    _changes.add(null);
  }

  /// Deletes every environment and scenario of [studysetId], before the
  /// studyset itself goes: its environments' scenarios elsewhere too.
  Future<void> deleteAllOf(String studysetId) async {
    for (final row in await _gateway.itemsOf(
      PracticeKind.scenario,
      studysetId,
    )) {
      await _delete(PracticeKind.scenario, row.id);
    }
    await _deleteEnvironments({
      for (final row in await _gateway.itemsOf(
        PracticeKind.environment,
        studysetId,
      ))
        row.id,
    });
    _changes.add(null);
  }

  /// Deletes the environments [ids], each scenario in them first.
  Future<void> _deleteEnvironments(Set<String> ids) async {
    if (ids.isEmpty) {
      return;
    }
    for (final row in await _gateway.allItems(PracticeKind.scenario)) {
      if (ids.contains(row.environmentId)) {
        await _delete(PracticeKind.scenario, row.id);
      }
    }
    for (final id in ids) {
      await _delete(PracticeKind.environment, id);
    }
  }

  /// Stops following remote changes.
  Future<void> dispose() async {
    await _remoteChanges.cancel();
    await _changes.close();
  }

  Future<({String id, String revisionId})> _create(
    PracticeKind kind,
    String studysetId,
    ByteData payload, {
    String? environmentId,
  }) async {
    final made = await _gateway.insert(
      kind,
      studysetId: studysetId,
      position: FractionalIndexing.generateKeyBetween(
        lastPosition([
          for (final row in await _gateway.itemsOf(kind, studysetId))
            row.position,
        ]),
        null,
      ),
      environmentId: environmentId,
      payload: payload,
    );
    _changes.add(null);
    return made;
  }

  Future<String> _save(
    PracticeKind kind,
    String id,
    ByteData payload,
    Set<String> basedOn,
  ) async {
    final revision = await _gateway.insertRevision(
      kind,
      id: id,
      parents: basedOn,
      payload: payload,
    );
    _changes.add(null);
    return revision;
  }

  Future<void> _delete(PracticeKind kind, String id) async {
    await _gateway.blankRevisions(kind, id);
    await _gateway.delete(kind, id);
  }

  /// [rows] with their revisions merged, in order; those none of whose
  /// revisions this app can read (a newer app's, blanked) left out.
  Future<List<PracticeItem<F, C>>> _merged<F, C extends MergeableContent<F, C>>(
    List<PracticeRow> rows,
    PracticeKind kind,
    C Function(ByteData payload) decode,
    List<F> fields,
  ) async {
    final revisionsOf = <String, List<PracticeRevision<C>>>{};
    for (final row in await _gateway.revisionsOf(kind, {
      for (final r in rows) r.id,
    })) {
      try {
        (revisionsOf[row.itemId] ??= []).add(
          PracticeRevision(
            id: row.id,
            parents: row.parents,
            content: decode(row.payload),
            writtenAt: row.writtenAt,
          ),
        );
      } on FormatException catch (error) {
        log(
          'Skipped practice revision ${row.id}: ${error.message}',
          name: 'Practice',
        );
      }
    }
    return [
      for (final row in rows)
        if (revisionsOf[row.id] case final revisions?)
          if (mergeRevisionsOf(revisions, fields: fields) case final merged?)
            PracticeItem<F, C>(
              id: row.id,
              studysetId: row.studysetId,
              position: row.position,
              environmentId: row.environmentId,
              content: merged.content,
              heads: merged.heads,
              conflicts: merged.conflicts,
              editedAt: _newestOf(revisions, merged.heads)?.writtenAt,
            ),
    ]..sort(
      (a, b) => switch (a.position.compareTo(b.position)) {
        0 => a.id.compareTo(b.id),
        final order => order,
      },
    );
  }

  /// The newest of [revisions] among [heads] (UUID v7 ids sort by creation),
  /// or null.
  static PracticeRevision<C>? _newestOf<C>(
    List<PracticeRevision<C>> revisions,
    Set<String> heads,
  ) {
    PracticeRevision<C>? newest;
    for (final revision in revisions) {
      if (heads.contains(revision.id) &&
          (newest == null || revision.id.compareTo(newest.id) > 0)) {
        newest = revision;
      }
    }
    return newest;
  }
}
