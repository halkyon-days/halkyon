import 'dart:typed_data';

import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_myrmex_client/halkyone_myrmex_client.dart' as protocol;
import 'package:halkyone_myrmex_flutter/src/core/sealed/sealed_row_gateway.dart';
import 'package:serverpod_offline_sync_client/offline_sync.dart';

/// What the person keeps of shared projects and tasks for themselves (ADR
/// 0052, D5) on their local database ([SealedRowGateway]), which the
/// sync engine keeps in step with their other devices.
class SyncOwnSettingGateway(
  final OfflineSyncDatabaseSession _db,
  final SyncService _sync,
) implements SealedRowGateway {
  @override
  Future<List<SealedRow>> rows() async => [
    for (final row in await protocol.OwnSetting.db.find(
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
    await protocol.OwnSetting.db.insertRow(
      _db,
      protocol.OwnSetting(
        id: protocol.UuidValue.withValidation(row.id),
        keyId: row.envelope.keyId,
        nonce: row.envelope.nonce,
        payload: row.envelope.payload,
      ),
    );
    _sync.requestSync();
  }

  @override
  Future<void> update(String id, Envelope envelope) async {
    if (await protocol.OwnSetting.db.findById(
          _db,
          protocol.UuidValue.withValidation(id),
        )
        case final row?) {
      // Only the named columns change (ADR 0001, rule 1).
      await protocol.OwnSetting.db.updateRow(
        _db,
        row.copyWith(
          keyId: envelope.keyId,
          nonce: envelope.nonce,
          payload: envelope.payload,
        ),
        columns: (t) => [t.keyId, t.nonce, t.payload],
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
    await _db.db.transaction((transaction) async {
      // Blanked first (ADR 0002, rule 2): the instance keeps deleted rows as
      // they last were, until the space goes.
      for (final row in await protocol.OwnSetting.db.find(
        _db,
        where: (t) => t.id.inSet(uuids),
        transaction: transaction,
      )) {
        await protocol.OwnSetting.db.updateRow(
          _db,
          protocol.OwnSetting(
            id: row.id,
            spaceId: row.spaceId,
            payload: ByteData(0),
          ),
          columns: (t) => [t.keyId, t.nonce, t.payload],
          transaction: transaction,
        );
      }
      await protocol.OwnSetting.db.deleteWhere(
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
