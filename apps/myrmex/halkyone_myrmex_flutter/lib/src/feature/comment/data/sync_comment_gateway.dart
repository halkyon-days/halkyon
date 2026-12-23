import 'dart:typed_data';

import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_myrmex_client/halkyone_myrmex_client.dart' as protocol;
import 'package:halkyone_myrmex_flutter/src/core/sealed/sealed_row_gateway.dart';
import 'package:serverpod_offline_sync_client/offline_sync.dart';

/// The person's comments on their local database ([SealedRowGateway]), which the
/// sync engine keeps in step with their other devices.
class SyncCommentGateway(
  final OfflineSyncDatabaseSession _db,
  final SyncService _sync,
  final SpaceWrites _writes,
) implements SealedRowGateway {
  @override
  Future<List<SealedRow>> rows() async => [
    for (final row in await protocol.TaskComment.db.find(
      _db,
      orderBy: (t) => t.id,
    ))
      (
        id: row.id!.uuid,
        envelope: (keyId: row.keyId, nonce: row.nonce, payload: row.payload),
      ),
  ];

  @override
  Future<void> insert(SealedRow row) async {
    final taskCommentRow = protocol.TaskComment(
      id: protocol.UuidValue.withValidation(row.id),
      keyId: row.envelope.keyId,
      nonce: row.envelope.nonce,
      payload: row.envelope.payload,
    );
    await _writes.forNew(
      taskCommentRow,
      (transaction) => protocol.TaskComment.db.insertRow(
        _db,
        taskCommentRow,
        transaction: transaction,
      ),
    );
    _sync.requestSync();
  }

  @override
  Future<void> update(String id, Envelope envelope) async {
    if (await protocol.TaskComment.db.findById(
          _db,
          protocol.UuidValue.withValidation(id),
        )
        case final row?) {
      // Only the named columns change (ADR 0001, rule 1).
      await _writes.forRows(
        protocol.TaskComment.t,
        [row.id!],
        (transaction, _) => protocol.TaskComment.db.updateRow(
          _db,
          row.copyWith(
            keyId: envelope.keyId,
            nonce: envelope.nonce,
            payload: envelope.payload,
          ),
          columns: (t) => [t.keyId, t.nonce, t.payload],
          transaction: transaction,
        ),
      );
      _sync.requestSync();
    }
  }

  @override
  Future<void> delete(Iterable<String> ids) async {
    final uuids = <protocol.UuidValue>{
      for (final id in ids) protocol.UuidValue.withValidation(id),
    };
    if (uuids.isEmpty) {
      return;
    }
    // Each in its space, the spaces in one commit (ADR 0084, Q6).
    await _writes.forRows(protocol.TaskComment.t, uuids, (
      transaction,
      uuids,
    ) async {
      // Blanked first (ADR 0002, rule 2): the instance keeps deleted rows as
      // they last were, until the space goes.
      for (final row in await protocol.TaskComment.db.find(
        _db,
        where: (t) => t.id.inSet(uuids),
        transaction: transaction,
      )) {
        await protocol.TaskComment.db.updateRow(
          _db,
          protocol.TaskComment(
            id: row.id,
            spaceId: row.spaceId,
            payload: ByteData(0),
          ),
          columns: (t) => [t.keyId, t.nonce, t.payload],
          transaction: transaction,
        );
      }
      await protocol.TaskComment.db.deleteWhere(
        _db,
        where: (t) => t.id.inSet(uuids),
        transaction: transaction,
      );
    });
    _sync.requestSync();
  }

  @override
  Stream<void> get remoteChanges => _sync.merges;
}
