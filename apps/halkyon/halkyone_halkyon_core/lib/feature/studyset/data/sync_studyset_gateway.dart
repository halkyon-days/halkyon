import 'dart:typed_data';

import 'package:halkyone_content/halkyone_content.dart';
import 'package:halkyone_core/halkyone_core.dart';
import 'package:halkyone_halkyon_client/halkyone_halkyon_client.dart'
    as protocol;
import 'package:halkyone_halkyon_core/core/privacy/data/privacy.dart';
import 'package:halkyone_halkyon_core/core/privacy/model/unsigned_edit.dart';
import 'package:halkyone_halkyon_core/feature/studyset/data/studyset_gateway.dart';
import 'package:serverpod_offline_sync_client/offline_sync.dart';

/// [StudysetGateway] on the person's local database, which the sync engine
/// keeps in step with their other devices. A private studyset's payload is
/// sealed with its tree's key ([Privacy], ADR 0019).
class SyncStudysetGateway(
  final OfflineSyncDatabaseSession _db,
  final SyncRequests _sync,
  final Privacy _privacy,
  final SpaceWrites _writes,
) implements StudysetGateway {
  @override
  Future<List<StudysetRow>> all() async {
    await _privacy.keys.refresh();
    final treeKey = await _privacy.treeKeys();
    return [
      // UUID v7 ids are time-ordered: this is the order of creation (ADR
      // 0001, rule 7).
      for (final studyset in await protocol.Studyset.db.find(
        _db,
        orderBy: (t) => t.id,
      ))
        _row(studyset, treeKey(studyset.id!.uuid)),
    ];
  }

  @override
  Future<Map<String, StudysetSharing>> sharing() async {
    final spaces = _privacy.spaces;
    if (spaces == null) {
      return const {};
    }
    final readOnly = await spaces.readOnlySpaces();
    return {
      for (final MapEntry(key: studyset, value: space)
          in (await spaces.studysetSpaces()).entries)
        studyset: (space: space, viewOnly: readOnly.contains(space)),
    };
  }

  StudysetRow _row(protocol.Studyset studyset, String? treeKey) {
    final id = studyset.id!.uuid;
    final opened = _privacy.openItem(
      (
        keyId: studyset.keyId,
        nonce: studyset.nonce,
        payload: studyset.payload,
      ),
      table: 'studyset',
      bound: '',
      id: id,
      item: 'studyset:$id',
      treeKey: treeKey,
    );
    return (
      id: studyset.id!.uuid,
      payload: switch (opened) {
        Readable(:final payload) => payload,
        Locked() => ByteData(0),
      },
      parentId: studyset.parentId?.uuid,
      position: studyset.position,
      archivedAt: studyset.archivedAt,
      deletedAt: studyset.deletedAt,
      starredAt: studyset.starredAt,
      updatedAt: studyset.updatedAt,
      // Private by the signed records this device saw, never by the row's
      // own key column (the reading of 22 Oct).
      isPrivate: treeKey != null,
      fullyPrivate: treeKey != null && !_privacy.partlyReadable(id),
      locked: opened is Locked,
      keysHere: _privacy.keys.canEncrypt,
    );
  }

  @override
  Future<String> insert(
    ByteData payload,
    DateTime updatedAt, {
    String? parentId,
    String position = 'a0',
    String? id,
  }) async {
    final uuid = id == null ? Privacy.newId() : _uuid(id)!;
    // Inside a tree, its key; at the top level, a key of its own where this
    // device can encrypt: new studysets are private (ADR 0017, D5). A
    // device without the keys of an account that has them makes none
    // (PrivacyRefused).
    final keyId = parentId != null
        ? await _privacy.keyToWriteIn(parentId)
        : await _privacy.keyOfNewTopLevel(uuid.uuid);
    final sealed = _privacy.seal(
      payload,
      keyId: keyId,
      table: 'studyset',
      bound: '',
      id: uuid.uuid,
      item: 'studyset:${uuid.uuid}',
    );
    final studysetRow = protocol.Studyset(
      id: uuid,
      keyId: sealed.keyId,
      nonce: sealed.nonce,
      payload: sealed.payload,
      updatedAt: updatedAt,
      parentId: _uuid(parentId),
      position: position,
    );
    await _writes.forNew(
      studysetRow,
      (transaction) => protocol.Studyset.db.insertRow(
        _db,
        studysetRow,
        transaction: transaction,
      ),
    );
    _privacy.forgetTrees();
    _sync.requestSync();
    return uuid.uuid;
  }

  @override
  Future<void> updatePayload(
    String id,
    ByteData payload,
    DateTime updatedAt,
  ) async {
    if (await _find(id) case final studyset?) {
      final sealed = _privacy.seal(
        payload,
        keyId: await _privacy.keyOfStudysetRow(id),
        table: 'studyset',
        bound: '',
        id: id,
        item: 'studyset:$id',
      );
      await _writes.forRows(
        protocol.Studyset.t,
        [studyset.id!],
        (transaction, _) => protocol.Studyset.db.updateRow(
          _db,
          studyset.copyWith(
            keyId: sealed.keyId,
            nonce: sealed.nonce,
            payload: sealed.payload,
            updatedAt: updatedAt,
          ),
          columns: (t) => [t.keyId, t.nonce, t.payload, t.updatedAt],
          transaction: transaction,
        ),
      );
      _sync.requestSync();
    }
  }

  @override
  Future<void> updateStarredAt(
    String id,
    DateTime? starredAt,
    DateTime updatedAt,
  ) async {
    if (await _find(id) case final studyset?) {
      await _writes.forRows(
        protocol.Studyset.t,
        [studyset.id!],
        (transaction, _) => protocol.Studyset.db.updateRow(
          _db,
          studyset.copyWith(starredAt: starredAt, updatedAt: updatedAt),
          columns: (t) => [t.starredAt, t.updatedAt],
          transaction: transaction,
        ),
      );
      _sync.requestSync();
    }
  }

  @override
  Future<void> updateParent(
    String id,
    String? parentId,
    String position,
    DateTime updatedAt,
  ) async {
    if (await _find(id) case final studyset?) {
      // Its rows take their new key before it moves, so a move cut short
      // leaves nothing readable (the reading of 22 Oct): into a private
      // tree, that tree's key; a private studyset moved out of its tree
      // keeps its privacy with a key of its own (into a readable tree, or
      // to the top level); one private by its own record keeps its key.
      final own = await _privacy.ownKeyOf(id);
      final from = await _privacy.keyOfStudyset(id);
      final into = parentId == null
          ? null
          : await _privacy.keyOfStudyset(parentId);
      if (own == null) {
        if (into != null) {
          if (into != from) {
            if (!_privacy.keys.canOpen(into)) {
              throw const PrivacyRefused(PrivacyRefusal.keysMissing);
            }
            // The person's own move: whatever key it had is theirs to change.
            await _privacy.rekeyTree(
              id,
              into,
              adopt: from == null,
              foreign: true,
            );
          }
        } else if (from != null) {
          if (!_privacy.keys.canEncrypt) {
            throw const PrivacyRefused(PrivacyRefusal.keysMissing);
          }
          await _privacy.setPrivate(id, private: true, foreign: true);
        }
      }
      await _writes.forRows(
        protocol.Studyset.t,
        [studyset.id!],
        (transaction, _) => protocol.Studyset.db.updateRow(
          _db,
          studyset.copyWith(
            parentId: _uuid(parentId),
            position: position,
            updatedAt: updatedAt,
          ),
          columns: (t) => [t.parentId, t.position, t.updatedAt],
          transaction: transaction,
        ),
      );
      _privacy.forgetTrees();
      _sync.requestSync();
    }
  }

  @override
  Future<int> setPrivate(String id, {required bool private}) async {
    if (await _find(id) == null) {
      return 0;
    }
    // Run again even where its own row already says so: that finishes what
    // an earlier run left (the reading of 22 Oct).
    final left = await _privacy.setPrivate(id, private: private);
    _sync.requestSync();
    return left;
  }

  @override
  bool get canMakePrivate => _privacy.keys.canEncrypt;

  @override
  Future<List<UnsignedEdit>> unsignedEditsOf(String id) =>
      _privacy.unsignedIn(id);

  @override
  Future<int> adoptUnsignedEdits(String id, List<UnsignedEdit> listed) async {
    final left = await _privacy.adoptUnsigned(id, listed);
    _sync.requestSync();
    return left;
  }

  @override
  bool get keysMissing =>
      !_privacy.keys.canEncrypt && _privacy.keys.accountHasKeys;

  @override
  Future<void> updatePosition(
    String id,
    String position,
    DateTime updatedAt,
  ) async {
    if (await _find(id) case final studyset?) {
      await _writes.forRows(
        protocol.Studyset.t,
        [studyset.id!],
        (transaction, _) => protocol.Studyset.db.updateRow(
          _db,
          studyset.copyWith(position: position, updatedAt: updatedAt),
          columns: (t) => [t.position, t.updatedAt],
          transaction: transaction,
        ),
      );
      _sync.requestSync();
    }
  }

  @override
  Future<void> updateArchivedAt(
    String id,
    DateTime? archivedAt,
    DateTime updatedAt,
  ) async {
    if (await _find(id) case final studyset?) {
      await _writes.forRows(
        protocol.Studyset.t,
        [studyset.id!],
        (transaction, _) => protocol.Studyset.db.updateRow(
          _db,
          studyset.copyWith(archivedAt: archivedAt, updatedAt: updatedAt),
          columns: (t) => [t.archivedAt, t.updatedAt],
          transaction: transaction,
        ),
      );
      _sync.requestSync();
    }
  }

  @override
  Future<void> updateDeletedAt(
    String id,
    DateTime? deletedAt,
    DateTime updatedAt,
  ) async {
    if (await _find(id) case final studyset?) {
      await _writes.forRows(
        protocol.Studyset.t,
        [studyset.id!],
        (transaction, _) => protocol.Studyset.db.updateRow(
          _db,
          studyset.copyWith(deletedAt: deletedAt, updatedAt: updatedAt),
          columns: (t) => [t.deletedAt, t.updatedAt],
          transaction: transaction,
        ),
      );
      _sync.requestSync();
    }
  }

  @override
  Future<void> delete(String id) async {
    await _writes.forRows(
      protocol.Studyset.t,
      [protocol.UuidValue.withValidation(id)],
      (transaction, _) => protocol.Studyset.db.deleteWhere(
        _db,
        where: (t) => t.id.equals(protocol.UuidValue.withValidation(id)),
        transaction: transaction,
      ),
    );
    _privacy.forgetTrees();
    _sync.requestSync();
  }

  @override
  Stream<void> get remoteChanges => _sync.merges.map((_) {
    // Studysets may have moved or changed their privacy elsewhere.
    _privacy.forgetTrees();
  });

  /// The id [id] as the database stores it; null stays null.
  protocol.UuidValue? _uuid(String? id) =>
      id == null ? null : protocol.UuidValue.withValidation(id);

  /// The studyset [id], or null once it is gone. Updates name the columns
  /// they write, so a concurrent change of another column on another device
  /// survives the merge (ADR 0001, rule 1).
  Future<protocol.Studyset?> _find(String id) => protocol.Studyset.db.findById(
    _db,
    protocol.UuidValue.withValidation(id),
  );
}
