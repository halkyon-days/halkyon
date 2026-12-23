import 'dart:typed_data';

import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_taygete_client/halkyone_taygete_client.dart'
    as protocol;
import 'package:halkyone_taygete_flutter/src/core/sealed/sealed_row_gateway.dart';
import 'package:serverpod_offline_sync_client/offline_sync.dart';

/// The person's training places on their local database ([SealedRowGateway]), which the sync engine
/// keeps in step with their other devices.
class SyncPlaceGateway(
  final OfflineSyncDatabaseSession _db,
  final SyncService _sync,
) implements SealedRowGateway {
  @override
  Future<List<SealedRow>> rows() async => [
    for (final place in await protocol.TrainingPlace.db.find(
      _db,
      orderBy: (t) => t.id,
    ))
      (
        id: place.id!.uuid,
        envelope: (
          keyId: place.keyId,
          nonce: place.nonce,
          payload: place.payload,
        ),
      ),
  ];

  @override
  Future<void> insert(SealedRow place) async {
    await protocol.TrainingPlace.db.insertRow(
      _db,
      protocol.TrainingPlace(
        id: protocol.UuidValue.withValidation(place.id),
        keyId: place.envelope.keyId,
        nonce: place.envelope.nonce,
        payload: place.envelope.payload,
      ),
    );
    _sync.requestSync();
  }

  @override
  Future<void> update(String id, Envelope envelope) async {
    if (await protocol.TrainingPlace.db.findById(
          _db,
          protocol.UuidValue.withValidation(id),
        )
        case final place?) {
      // Only the named columns change (ADR 0001, rule 1).
      await protocol.TrainingPlace.db.updateRow(
        _db,
        place.copyWith(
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
      if (await protocol.TrainingPlace.db.findById(
            _db,
            uuid,
            transaction: transaction,
          )
          case final place?) {
        await protocol.TrainingPlace.db.updateRow(
          _db,
          protocol.TrainingPlace(
            id: place.id,
            spaceId: place.spaceId,
            payload: ByteData(0),
          ),
          columns: (t) => [t.keyId, t.nonce, t.payload],
          transaction: transaction,
        );
      }
      await protocol.TrainingPlace.db.deleteWhere(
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
