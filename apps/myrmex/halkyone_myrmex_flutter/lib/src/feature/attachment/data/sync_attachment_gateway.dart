import 'dart:typed_data';

import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_myrmex_client/halkyone_myrmex_client.dart' as protocol;
import 'package:halkyone_myrmex_flutter/src/feature/attachment/data/attachment_gateway.dart';
import 'package:serverpod_offline_sync_client/offline_sync.dart';

/// The person's attachments on their local database ([AttachmentGateway]),
/// which the sync engine keeps in step with their other devices.
class SyncAttachmentGateway(
  final OfflineSyncDatabaseSession _db,
  final SyncService _sync,
  final SpaceWrites _writes,
) implements AttachmentGateway {
  @override
  Future<List<AttachmentRow>> rows() async => [
    for (final row in await protocol.Attachment.db.find(
      _db,
      orderBy: (t) => t.id,
    ))
      (
        id: row.id!.uuid,
        sha256: row.sha256,
        envelope: (keyId: row.keyId, nonce: row.nonce, payload: row.payload),
      ),
  ];

  @override
  Future<void> insert(AttachmentRow row) async {
    final attachmentRow = protocol.Attachment(
      id: protocol.UuidValue.withValidation(row.id),
      sha256: row.sha256,
      keyId: row.envelope.keyId,
      nonce: row.envelope.nonce,
      payload: row.envelope.payload,
    );
    await _writes.forNew(
      attachmentRow,
      (transaction) => protocol.Attachment.db.insertRow(
        _db,
        attachmentRow,
        transaction: transaction,
      ),
    );
    _sync.requestSync();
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
    await _writes.forRows(protocol.Attachment.t, uuids, (
      transaction,
      uuids,
    ) async {
      // Blanked first (ADR 0002, rule 2): the instance keeps deleted rows as
      // they last were, until the space goes. The hash stays: it says
      // nothing of the file, and the server needs no file for a deleted row.
      for (final row in await protocol.Attachment.db.find(
        _db,
        where: (t) => t.id.inSet(uuids),
        transaction: transaction,
      )) {
        await protocol.Attachment.db.updateRow(
          _db,
          protocol.Attachment(
            id: row.id,
            spaceId: row.spaceId,
            sha256: row.sha256,
            payload: ByteData(0),
          ),
          columns: (t) => [t.keyId, t.nonce, t.payload],
          transaction: transaction,
        );
      }
      await protocol.Attachment.db.deleteWhere(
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
