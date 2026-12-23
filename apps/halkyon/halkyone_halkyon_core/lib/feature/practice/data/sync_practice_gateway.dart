import 'dart:typed_data';

import 'package:halkyone_content/halkyone_content.dart';
import 'package:halkyone_core/halkyone_core.dart';
import 'package:halkyone_halkyon_client/halkyone_halkyon_client.dart'
    as protocol;
import 'package:halkyone_halkyon_core/core/content/payload.dart';
import 'package:halkyone_halkyon_core/core/privacy/data/privacy.dart';
import 'package:halkyone_halkyon_core/core/sync/uuid_time.dart';
import 'package:halkyone_halkyon_core/feature/practice/data/practice_gateway.dart';
import 'package:serverpod_offline_sync_client/offline_sync.dart';

/// [PracticeGateway] on the person's local database, which the sync engine
/// keeps in step with their other devices (ADR 0082; ADR 0084, D15): one
/// table of items, environments and scenarios told apart by their kind, and
/// one of their revisions, kept as a card's are (ADR 0001, rule 2; ADR
/// 0003). An item is written in its studyset's space and a revision in its
/// item's, so a shared studyset's members see its practice as its cards;
/// revisions record [_authorId] as their author and are sealed with their
/// tree's key in a private studyset ([Privacy], ADR 0019), one that doesn't
/// open here reading as blank. A scenario's reviews are the person's own
/// rows, deleted with it.
class SyncPracticeGateway(
  final OfflineSyncDatabaseSession _db,
  final SyncRequests _sync,
  final String _authorId,
  final Privacy _privacy,
  final SpaceWrites _writes,
) implements PracticeGateway {
  @override
  Future<List<PracticeRow>> itemsOf(
    PracticeKind kind,
    String studysetId,
  ) async => [
    for (final item in await protocol.PracticeItem.db.find(
      _db,
      where: (t) =>
          t.studysetId.equals(protocol.UuidValue.withValidation(studysetId)) &
          t.kind.equals(kind.name),
    ))
      _row(item),
  ];

  @override
  Future<List<PracticeRow>> allItems(PracticeKind kind) async => [
    for (final item in await protocol.PracticeItem.db.find(
      _db,
      where: (t) => t.kind.equals(kind.name),
    ))
      _row(item),
  ];

  PracticeRow _row(protocol.PracticeItem item) => (
    id: item.id!.uuid,
    studysetId: item.studysetId.uuid,
    position: item.position,
    environmentId: item.environmentId?.uuid,
  );

  @override
  Future<List<PracticeRevisionRow>> revisionsOf(
    PracticeKind kind,
    Set<String> ids,
  ) async {
    if (ids.isEmpty) {
      return const [];
    }
    await _privacy.keys.refresh();
    final items = {for (final id in ids) protocol.UuidValue.withValidation(id)};
    final treeKey = await _privacy.treeKeys();
    final studysetOf = {
      for (final item in await protocol.PracticeItem.db.find(
        _db,
        where: (t) => t.id.inSet(items) & t.kind.equals(kind.name),
      ))
        item.id!.uuid: item.studysetId.uuid,
    };
    final revisions = await protocol.PracticeItemRevision.db.find(
      _db,
      where: (t) => t.itemId.inSet({
        for (final id in studysetOf.keys) protocol.UuidValue.withValidation(id),
      }),
    );
    final opened = await _privacy.openItems([
      for (final revision in revisions)
        (
          envelope: (
            keyId: revision.keyId,
            nonce: revision.nonce,
            payload: revision.payload,
          ),
          table: 'practice_item_revision',
          id: revision.id!.uuid,
          bound: 'practice:${revision.itemId.uuid}',
          item: 'practice:${revision.itemId.uuid}',
          treeKey: switch (studysetOf[revision.itemId.uuid]) {
            final studyset? => treeKey(studyset),
            null => null,
          },
          protected: false,
          column: 'payload',
        ),
    ]);
    return [
      for (final (index, revision) in revisions.indexed)
        (
          id: revision.id!.uuid,
          itemId: revision.itemId.uuid,
          parents: {for (final parent in revision.parents) parent.uuid},
          payload: switch (opened[index]) {
            Readable(:final payload) => payload,
            Locked() => redactedPayload,
          },
          writtenAt: uuidV7Time(revision.id!.uuid),
        ),
    ];
  }

  @override
  Future<({String id, String revisionId})> insert(
    PracticeKind kind, {
    required String studysetId,
    required String position,
    String? environmentId,
    required ByteData payload,
  }) async {
    // Refused before anything is written where this device may write
    // nothing (the final reading of 22 Oct).
    final key = await _privacy.keyToWriteIn(studysetId);
    final studyset = protocol.UuidValue.withValidation(studysetId);
    final row = protocol.PracticeItem(
      id: Privacy.newId(),
      studysetId: studyset,
      kind: kind.name,
      position: position,
      environmentId: environmentId == null
          ? null
          : protocol.UuidValue.withValidation(environmentId),
    );
    // In its studyset's space, the item and its first revision at once, so
    // that no item stands there without content.
    final id = row.id!.uuid;
    final revision = _newRevision(
      row.id!,
      const {},
      payload,
      key,
    );
    await _writes.inSpaceOf(protocol.Studyset.t, studyset, (transaction) async {
      await protocol.PracticeItem.db.insertRow(
        _db,
        row,
        transaction: transaction,
      );
      await protocol.PracticeItemRevision.db.insertRow(
        _db,
        revision,
        transaction: transaction,
      );
    });
    _sync.requestSync();
    return (id: id, revisionId: revision.id!.uuid);
  }

  @override
  Future<String> insertRevision(
    PracticeKind kind, {
    required String id,
    required Set<String> parents,
    required ByteData payload,
  }) async {
    final item = protocol.UuidValue.withValidation(id);
    final revision = _newRevision(
      item,
      parents,
      payload,
      await _privacy.keyOfPractice(id),
    );
    await _writes.inSpaceOf(
      protocol.PracticeItem.t,
      item,
      (transaction) => protocol.PracticeItemRevision.db.insertRow(
        _db,
        revision,
        transaction: transaction,
      ),
    );
    _sync.requestSync();
    return revision.id!.uuid;
  }

  /// A new revision of [itemId] with [payload], sealed with [keyId].
  protocol.PracticeItemRevision _newRevision(
    protocol.UuidValue itemId,
    Set<String> parents,
    ByteData payload,
    String? keyId,
  ) {
    final id = Privacy.newId();
    final sealed = _privacy.seal(
      payload,
      keyId: keyId,
      table: 'practice_item_revision',
      id: id.uuid,
      bound: 'practice:${itemId.uuid}',
      item: 'practice:${itemId.uuid}',
    );
    return protocol.PracticeItemRevision(
      id: id,
      itemId: itemId,
      parents: [
        for (final parent in parents) protocol.UuidValue.withValidation(parent),
      ],
      authorId: protocol.UuidValue.withValidation(_authorId),
      keyId: sealed.keyId,
      nonce: sealed.nonce,
      payload: sealed.payload,
    );
  }

  @override
  Future<void> updatePosition(
    PracticeKind kind,
    String id,
    String position,
  ) async {
    final item = await protocol.PracticeItem.db.findById(
      _db,
      protocol.UuidValue.withValidation(id),
    );
    if (item == null) {
      return;
    }
    // Only the named column changes (ADR 0001, rule 1).
    await _writes.forRows(
      protocol.PracticeItem.t,
      [item.id!],
      (transaction, _) => protocol.PracticeItem.db.updateRow(
        _db,
        item.copyWith(position: position),
        columns: (t) => [t.position],
        transaction: transaction,
      ),
    );
    _sync.requestSync();
  }

  /// Moves within the items' own tree alone, as nothing moves practice by
  /// itself: a studyset moved to another tree takes its practice along,
  /// re-keyed with the tree ([Privacy.rekeyTree]). A move needing another
  /// key is refused, nothing written ([PrivacyRefused]).
  @override
  Future<void> moveTo(
    PracticeKind kind,
    String studysetId,
    Map<String, String> positions,
  ) async {
    final items = await protocol.PracticeItem.db.find(
      _db,
      where: (t) => t.id.inSet({
        for (final id in positions.keys) protocol.UuidValue.withValidation(id),
      }),
    );
    if (items.isEmpty) {
      return;
    }
    final into = await _privacy.keyToWriteIn(studysetId);
    for (final item in items) {
      if (await _privacy.keyOfPractice(item.id!.uuid) != into) {
        throw const PrivacyRefused(PrivacyRefusal.movedIntoReadable);
      }
    }
    await _writes.forRows(
      protocol.PracticeItem.t,
      {for (final item in items) item.id!},
      (transaction, ids) => protocol.PracticeItem.db.update(
        _db,
        [
          for (final item in items)
            if (ids.contains(item.id))
              item.copyWith(
                studysetId: protocol.UuidValue.withValidation(studysetId),
                position: positions[item.id!.uuid],
              ),
        ],
        columns: (t) => [t.studysetId, t.position],
        transaction: transaction,
      ),
    );
    _sync.requestSync();
  }

  @override
  Future<void> blankRevisions(PracticeKind kind, String id) async {
    final item = protocol.UuidValue.withValidation(id);
    final revisions = await protocol.PracticeItemRevision.db.find(
      _db,
      where: (t) => t.itemId.equals(item),
    );
    // A column-scoped update, which syncs like any other edit (ADR 0002,
    // rule 2), in the item's space.
    await _writes.forRows(
      protocol.PracticeItem.t,
      [item],
      (transaction, _) => protocol.PracticeItemRevision.db.update(
        _db,
        [
          for (final revision in revisions)
            revision.copyWith(payload: redactedPayload),
        ],
        columns: (t) => [t.payload],
        transaction: transaction,
      ),
    );
    _sync.requestSync();
  }

  @override
  Future<void> delete(PracticeKind kind, String id) async {
    final item = protocol.UuidValue.withValidation(id);
    // The item and its revisions in its space; a scenario's reviews, the
    // person's own (Halkyon's ADR 0044, D26), in theirs.
    await _writes.forRows(
      protocol.PracticeItem.t,
      [
        item,
      ],
      (transaction, _) async {
        await protocol.PracticeItemRevision.db.deleteWhere(
          _db,
          where: (t) => t.itemId.equals(item),
          transaction: transaction,
        );
        await protocol.PracticeItem.db.deleteWhere(
          _db,
          where: (t) => t.id.equals(item),
          transaction: transaction,
        );
      },
    );
    if (kind == PracticeKind.scenario) {
      await _writes.inSpace(
        null,
        (transaction) => protocol.ReviewLog.db.deleteWhere(
          _db,
          where: (t) => t.cardId.equals(item),
          transaction: transaction,
        ),
      );
    }
    _sync.requestSync();
  }

  @override
  Stream<void> get remoteChanges => _sync.merges;
}
