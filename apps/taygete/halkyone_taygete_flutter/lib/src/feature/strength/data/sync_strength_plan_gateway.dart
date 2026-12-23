import 'dart:typed_data';

import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_taygete_client/halkyone_taygete_client.dart'
    as protocol;
import 'package:halkyone_taygete_flutter/src/core/sealed/sealed_row_gateway.dart';
import 'package:serverpod_offline_sync_client/offline_sync.dart';

/// The person's strength plans on their local database ([SealedRowGateway]), which the sync engine
/// keeps in step with their other devices.
class SyncStrengthPlanGateway(
  final OfflineSyncDatabaseSession _db,
  final SyncService _sync,
) implements SealedRowGateway {
  @override
  Future<List<SealedRow>> rows() async => [
    for (final plan in await protocol.StrengthPlan.db.find(
      _db,
      orderBy: (t) => t.id,
    ))
      (
        id: plan.id!.uuid,
        envelope: (
          keyId: plan.keyId,
          nonce: plan.nonce,
          payload: plan.payload,
        ),
      ),
  ];

  @override
  Future<void> insert(SealedRow plan) async {
    await protocol.StrengthPlan.db.insertRow(
      _db,
      protocol.StrengthPlan(
        id: protocol.UuidValue.withValidation(plan.id),
        keyId: plan.envelope.keyId,
        nonce: plan.envelope.nonce,
        payload: plan.envelope.payload,
      ),
    );
    _sync.requestSync();
  }

  @override
  Future<void> update(String id, Envelope envelope) async {
    if (await protocol.StrengthPlan.db.findById(
          _db,
          protocol.UuidValue.withValidation(id),
        )
        case final plan?) {
      // Only the named columns change (ADR 0001, rule 1).
      await protocol.StrengthPlan.db.updateRow(
        _db,
        plan.copyWith(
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
      if (await protocol.StrengthPlan.db.findById(
            _db,
            uuid,
            transaction: transaction,
          )
          case final plan?) {
        await protocol.StrengthPlan.db.updateRow(
          _db,
          protocol.StrengthPlan(
            id: plan.id,
            spaceId: plan.spaceId,
            payload: ByteData(0),
          ),
          columns: (t) => [t.keyId, t.nonce, t.payload],
          transaction: transaction,
        );
      }
      await protocol.StrengthPlan.db.deleteWhere(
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
