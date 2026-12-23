import 'dart:async';
import 'dart:typed_data';

import 'package:clock/clock.dart';
import 'package:halkyone_halkyon_core/core/content/payload.dart';
import 'package:halkyone_halkyon_core/feature/practice/data/practice_gateway.dart';

/// A [PracticeGateway] in memory. Ids sort by creation, as UUID v7 ids do:
/// items are `env-0001`, `scn-0002`, …, revisions `prev-0003`, …, each
/// written at the clock's time; [receiveRemoteRevision] plays a sync that
/// brought another device's edit.
class FakePracticeGateway() implements PracticeGateway {
  final _items =
      <
        String,
        ({
          PracticeKind kind,
          String studysetId,
          String position,
          String? environmentId,
        })
      >{};
  final _revisions = <String, PracticeRevisionRow>{};
  final _remoteChanges = StreamController<void>.broadcast();
  var _nextId = 1;

  /// The deletion steps, in order: `blank <id>`, `delete <id>`.
  final deletions = <String>[];

  /// The scenarios whose reviews went with them, in order.
  final reviewsDeleted = <String>[];

  /// Stores a revision as if another device had written it and a sync had
  /// brought it here.
  void receiveRemoteRevision({
    required String id,
    required String itemId,
    required Set<String> parents,
    required ByteData payload,
  }) {
    _revisions[id] = (
      id: id,
      itemId: itemId,
      parents: parents,
      payload: payload,
      writtenAt: clock.now().toUtc(),
    );
    _remoteChanges.add(null);
  }

  PracticeRow _row(String id) {
    final item = _items[id]!;
    return (
      id: id,
      studysetId: item.studysetId,
      position: item.position,
      environmentId: item.environmentId,
    );
  }

  @override
  Future<List<PracticeRow>> itemsOf(
    PracticeKind kind,
    String studysetId,
  ) async => [
    for (final MapEntry(key: id, value: item) in _items.entries)
      if (item.kind == kind && item.studysetId == studysetId) _row(id),
  ];

  @override
  Future<List<PracticeRow>> allItems(PracticeKind kind) async => [
    for (final MapEntry(key: id, value: item) in _items.entries)
      if (item.kind == kind) _row(id),
  ];

  @override
  Future<List<PracticeRevisionRow>> revisionsOf(
    PracticeKind kind,
    Set<String> ids,
  ) async => [
    for (final revision in _revisions.values)
      if (ids.contains(revision.itemId) &&
          _items[revision.itemId]?.kind == kind)
        revision,
  ];

  @override
  Future<({String id, String revisionId})> insert(
    PracticeKind kind, {
    required String studysetId,
    required String position,
    String? environmentId,
    required ByteData payload,
  }) async {
    final id = _newId(switch (kind) {
      PracticeKind.environment => 'env',
      PracticeKind.scenario => 'scn',
    });
    _items[id] = (
      kind: kind,
      studysetId: studysetId,
      position: position,
      environmentId: environmentId,
    );
    final revisionId = await insertRevision(
      kind,
      id: id,
      parents: const {},
      payload: payload,
    );
    return (id: id, revisionId: revisionId);
  }

  @override
  Future<String> insertRevision(
    PracticeKind kind, {
    required String id,
    required Set<String> parents,
    required ByteData payload,
  }) async {
    final revision = (
      id: _newId('prev'),
      itemId: id,
      parents: parents,
      payload: payload,
      writtenAt: clock.now().toUtc(),
    );
    _revisions[revision.id] = revision;
    return revision.id;
  }

  @override
  Future<void> updatePosition(
    PracticeKind kind,
    String id,
    String position,
  ) async {
    if (_items[id] case final item?) {
      _items[id] = (
        kind: item.kind,
        studysetId: item.studysetId,
        position: position,
        environmentId: item.environmentId,
      );
    }
  }

  @override
  Future<void> moveTo(
    PracticeKind kind,
    String studysetId,
    Map<String, String> positions,
  ) async {
    for (final MapEntry(key: id, value: position) in positions.entries) {
      if (_items[id] case final item?) {
        _items[id] = (
          kind: item.kind,
          studysetId: studysetId,
          position: position,
          environmentId: item.environmentId,
        );
      }
    }
  }

  @override
  Future<void> blankRevisions(PracticeKind kind, String id) async {
    deletions.add('blank $id');
    for (final revision in [..._revisions.values]) {
      if (revision.itemId == id) {
        _revisions[revision.id] = (
          id: revision.id,
          itemId: id,
          parents: revision.parents,
          payload: redactedPayload,
          writtenAt: revision.writtenAt,
        );
      }
    }
  }

  @override
  Future<void> delete(PracticeKind kind, String id) async {
    deletions.add('delete $id');
    _items.remove(id);
    if (kind == PracticeKind.scenario) {
      reviewsDeleted.add(id);
    }
  }

  @override
  Stream<void> get remoteChanges => _remoteChanges.stream;

  String _newId(String kind) =>
      '$kind-${(_nextId++).toString().padLeft(4, '0')}';
}
