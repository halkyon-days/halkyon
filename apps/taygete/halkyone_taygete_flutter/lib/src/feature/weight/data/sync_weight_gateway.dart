import 'dart:typed_data';

import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_taygete_client/halkyone_taygete_client.dart'
    as protocol;
import 'package:halkyone_taygete_flutter/src/core/sealed/sealed_row_gateway.dart';
import 'package:serverpod_offline_sync_client/offline_sync.dart';

/// The person's weights on their local database ([SealedRowGateway]), which the sync engine
/// keeps in step with their other devices.
class SyncWeightGateway(
  final OfflineSyncDatabaseSession _db,
  final SyncService _sync,
) implements SealedRowGateway {
  @override
  Future<List<SealedRow>> rows() async => [
    for (final weight in await protocol.BodyWeight.db.find(
      _db,
      orderBy: (t) => t.id,
    ))
      (
        id: weight.id!.uuid,
        envelope: (
          keyId: weight.keyId,
          nonce: weight.nonce,
          payload: weight.payload,
        ),
      ),
  ];

  @override
  Future<void> insert(SealedRow weight) async {
    await protocol.BodyWeight.db.insertRow(
      _db,
      protocol.BodyWeight(
        id: protocol.UuidValue.withValidation(weight.id),
        keyId: weight.envelope.keyId,
        nonce: weight.envelope.nonce,
        payload: weight.envelope.payload,
      ),
    );
    _sync.requestSync();
  }

  @override
  Future<void> update(String id, Envelope envelope) async {
    if (await protocol.BodyWeight.db.findById(
          _db,
          protocol.UuidValue.withValidation(id),
        )
        case final weight?) {
      // Only the named columns change (ADR 0001, rule 1).
      await protocol.BodyWeight.db.updateRow(
        _db,
        weight.copyWith(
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
  Future<void> delete(String id) async {
    final uuid = protocol.UuidValue.withValidation(id);
    await _db.db.transaction((transaction) async {
      // Blanked first (ADR 0002, rule 2): the instance keeps deleted rows as
      // they last were, until the space goes.
      if (await protocol.BodyWeight.db.findById(
            _db,
            uuid,
            transaction: transaction,
          )
          case final weight?) {
        await protocol.BodyWeight.db.updateRow(
          _db,
          protocol.BodyWeight(
            id: weight.id,
            spaceId: weight.spaceId,
            payload: ByteData(0),
          ),
          columns: (t) => [t.keyId, t.nonce, t.payload],
          transaction: transaction,
        );
      }
      await protocol.BodyWeight.db.deleteWhere(
        _db,
        where: (t) => t.id.equals(uuid),
        transaction: transaction,
      );
    });
    _sync.requestSync();
  }

  @override
  Stream<void> get remoteChanges => _sync.merges;
}
