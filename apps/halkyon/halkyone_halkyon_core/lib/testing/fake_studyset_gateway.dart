import 'dart:async';
import 'dart:typed_data';

import 'package:halkyone_halkyon_core/core/privacy/model/unsigned_edit.dart';
import 'package:halkyone_halkyon_core/feature/studyset/data/studyset_gateway.dart';

/// A [StudysetGateway] in memory: ids are `studyset-1`, `studyset-2`, …, and
/// [receiveRemoteChange] and [receiveRemoteDeletion] play a sync that brought
/// changes.
class FakeStudysetGateway() implements StudysetGateway {
  final _rows = <String, StudysetRow>{};
  final _remoteChanges = StreamController<void>.broadcast();
  var _nextId = 1;

  /// Every payload written, in order, as (id, payload).
  final writes = <(String, ByteData)>[];

  /// The ids of the deleted rows, in order.
  final deleted = <String>[];

  /// Every move, in order, as (id, parent, position).
  final moves = <(String, String?, String)>[];

  /// When set, reading the studysets fails with it.
  Exception? failReads;

  /// When set, reading the studysets waits until it completes.
  Completer<void>? holdReads;

  /// How often the studysets were read.
  int reads = 0;

  /// Whether a new top-level studyset is private, as on a device holding
  /// the account's keys (ADR 0019).
  bool privateByDefault = false;

  /// Stores [payload] as if another device had written it and a sync had
  /// brought it here, with the other columns given.
  void receiveRemoteChange(
    String id,
    ByteData payload, {
    String? parentId,
    String position = 'a0',
    DateTime? archivedAt,
    DateTime? deletedAt,
    DateTime? starredAt,
    DateTime? updatedAt,
    bool isPrivate = false,
    bool locked = false,
  }) {
    _rows[id] = (
      id: id,
      payload: payload,
      parentId: parentId,
      position: position,
      archivedAt: archivedAt,
      deletedAt: deletedAt,
      starredAt: starredAt,
      updatedAt: updatedAt,
      isPrivate: isPrivate,
      locked: locked,
      fullyPrivate: true,
      keysHere: true,
    );
    _remoteChanges.add(null);
  }

  /// Removes the studyset [id] as if another device had deleted it and a
  /// sync had brought that here.
  void receiveRemoteDeletion(String id) {
    _rows.remove(id);
    _remoteChanges.add(null);
  }

  /// Every change of privacy, in order, as (id, private).
  final privacyChanges = <(String, bool)>[];

  /// While set, making a tree private or readable waits for it, as a
  /// rewrite of thousands of rows does.
  Completer<void>? holdPrivacy;

  @override
  bool canMakePrivate = false;

  @override
  bool keysMissing = false;

  /// The unsigned edits each studyset holds.
  final unsigned = <String, List<UnsignedEdit>>{};

  /// The studysets whose unsigned edits were taken in.
  final adopted = <String>[];

  @override
  Future<List<UnsignedEdit>> unsignedEditsOf(String id) async =>
      unsigned[id] ?? const [];

  @override
  Future<int> adoptUnsignedEdits(String id, List<UnsignedEdit> listed) async {
    adopted.add(id);
    unsigned.remove(id);
    return 0;
  }

  @override
  Future<int> setPrivate(String id, {required bool private}) async {
    if (holdPrivacy case final hold?) {
      await hold.future;
    }
    final tree = {id};
    var grew = true;
    while (grew) {
      grew = false;
      for (final row in _rows.values) {
        if (tree.contains(row.parentId) && tree.add(row.id)) {
          grew = true;
        }
      }
    }
    for (final member in tree) {
      final row = _rows[member]!;
      _rows[member] = (
        id: row.id,
        payload: row.payload,
        parentId: row.parentId,
        position: row.position,
        archivedAt: row.archivedAt,
        deletedAt: row.deletedAt,
        starredAt: row.starredAt,
        updatedAt: row.updatedAt,
        isPrivate: private,
        locked: row.locked,
        fullyPrivate: true,
        keysHere: true,
      );
    }
    privacyChanges.add((id, private));
    return 0;
  }

  /// The studysets in shared spaces, as [sharing] gives them.
  final shared = <String, StudysetSharing>{};

  @override
  Future<Map<String, StudysetSharing>> sharing() async => {...shared};

  @override
  Future<List<StudysetRow>> all() async {
    reads++;
    if (holdReads case final hold?) {
      await hold.future;
    }
    if (failReads case final error?) {
      throw error;
    }
    return [..._rows.values];
  }

  @override
  Future<String> insert(
    ByteData payload,
    DateTime updatedAt, {
    String? parentId,
    String position = 'a0',
    String? id,
  }) async {
    id ??= 'studyset-${_nextId++}';
    _rows[id] = (
      id: id,
      payload: payload,
      parentId: parentId,
      position: position,
      archivedAt: null,
      deletedAt: null,
      starredAt: null,
      updatedAt: updatedAt,
      // New studysets are private where the device can encrypt (ADR 0019):
      // the parent's tree's privacy, or [privateByDefault] at the top.
      isPrivate: switch (parentId) {
        final parent? => _rows[parent]?.isPrivate ?? false,
        null => privateByDefault,
      },
      locked: false,
      fullyPrivate: true,
      keysHere: true,
    );
    writes.add((id, payload));
    return id;
  }

  @override
  Future<void> updatePayload(
    String id,
    ByteData payload,
    DateTime updatedAt,
  ) async {
    if (_rows[id] case final row?) {
      _rows[id] = (
        id: id,
        payload: payload,
        parentId: row.parentId,
        position: row.position,
        archivedAt: row.archivedAt,
        deletedAt: row.deletedAt,
        starredAt: row.starredAt,
        updatedAt: updatedAt,
        isPrivate: row.isPrivate,
        locked: row.locked,
        fullyPrivate: true,
        keysHere: true,
      );
      writes.add((id, payload));
    }
  }

  @override
  Future<void> updateStarredAt(
    String id,
    DateTime? starredAt,
    DateTime updatedAt,
  ) async {
    if (_rows[id] case final row?) {
      _rows[id] = (
        id: id,
        payload: row.payload,
        parentId: row.parentId,
        position: row.position,
        archivedAt: row.archivedAt,
        deletedAt: row.deletedAt,
        starredAt: starredAt,
        updatedAt: updatedAt,
        isPrivate: row.isPrivate,
        locked: row.locked,
        fullyPrivate: true,
        keysHere: true,
      );
    }
  }

  @override
  Future<void> updateParent(
    String id,
    String? parentId,
    String position,
    DateTime updatedAt,
  ) async {
    if (_rows[id] case final row?) {
      _rows[id] = (
        id: id,
        payload: row.payload,
        parentId: parentId,
        position: position,
        archivedAt: row.archivedAt,
        deletedAt: row.deletedAt,
        starredAt: row.starredAt,
        updatedAt: updatedAt,
        isPrivate: row.isPrivate,
        locked: row.locked,
        fullyPrivate: true,
        keysHere: true,
      );
      moves.add((id, parentId, position));
    }
  }

  @override
  Future<void> updatePosition(
    String id,
    String position,
    DateTime updatedAt,
  ) async {
    if (_rows[id] case final row?) {
      _rows[id] = (
        id: id,
        payload: row.payload,
        parentId: row.parentId,
        position: position,
        archivedAt: row.archivedAt,
        deletedAt: row.deletedAt,
        starredAt: row.starredAt,
        updatedAt: updatedAt,
        isPrivate: row.isPrivate,
        locked: row.locked,
        fullyPrivate: true,
        keysHere: true,
      );
      moves.add((id, row.parentId, position));
    }
  }

  @override
  Future<void> updateArchivedAt(
    String id,
    DateTime? archivedAt,
    DateTime updatedAt,
  ) async {
    if (_rows[id] case final row?) {
      _rows[id] = (
        id: id,
        payload: row.payload,
        parentId: row.parentId,
        position: row.position,
        archivedAt: archivedAt,
        deletedAt: row.deletedAt,
        starredAt: row.starredAt,
        updatedAt: updatedAt,
        isPrivate: row.isPrivate,
        locked: row.locked,
        fullyPrivate: true,
        keysHere: true,
      );
    }
  }

  @override
  Future<void> updateDeletedAt(
    String id,
    DateTime? deletedAt,
    DateTime updatedAt,
  ) async {
    if (_rows[id] case final row?) {
      _rows[id] = (
        id: id,
        payload: row.payload,
        parentId: row.parentId,
        position: row.position,
        archivedAt: row.archivedAt,
        deletedAt: deletedAt,
        starredAt: row.starredAt,
        updatedAt: updatedAt,
        isPrivate: row.isPrivate,
        locked: row.locked,
        fullyPrivate: true,
        keysHere: true,
      );
    }
  }

  @override
  Future<void> delete(String id) async {
    _rows.remove(id);
    deleted.add(id);
  }

  @override
  Stream<void> get remoteChanges => _remoteChanges.stream;
}
