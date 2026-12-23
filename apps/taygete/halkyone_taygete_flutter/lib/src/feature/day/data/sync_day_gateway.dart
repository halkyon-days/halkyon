import 'dart:typed_data';

import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_taygete_client/halkyone_taygete_client.dart'
    as protocol;
import 'package:halkyone_taygete_flutter/src/feature/day/data/day_row_gateway.dart';
import 'package:serverpod_offline_sync_client/offline_sync.dart';

/// [DayRowGateway] on the person's local database, which the sync engine keeps
/// in step with their other devices.
class SyncDayGateway(
  final OfflineSyncDatabaseSession _db,
  final SyncService _sync,
) implements DayRowGateway {
  @override
  Future<List<DayRow>> days() async => [
    for (final row in await protocol.Day.db.find(_db, orderBy: (t) => t.id))
      (
        id: row.id!.uuid,
        envelope: (keyId: row.keyId, nonce: row.nonce, payload: row.payload),
      ),
  ];

  @override
  Future<Envelope?> day(String id) async => switch (await protocol.Day.db
      .findById(_db, protocol.UuidValue.withValidation(id))) {
    final row? => (keyId: row.keyId, nonce: row.nonce, payload: row.payload),
    null => null,
  };

  @override
  Future<List<DaySeriesRow>> seriesOf(String dayId) async => [
    for (final row in await protocol.DaySeries.db.find(
      _db,
      where: (t) => t.dayId.equals(protocol.UuidValue.withValidation(dayId)),
      orderBy: (t) => t.id,
    ))
      (
        id: row.id!.uuid,
        dayId: dayId,
        envelope: (keyId: row.keyId, nonce: row.nonce, payload: row.payload),
      ),
  ];

  @override
  Future<List<DayRow>> nights() async => [
    for (final row in await protocol.Night.db.find(_db, orderBy: (t) => t.id))
      (
        id: row.id!.uuid,
        envelope: (keyId: row.keyId, nonce: row.nonce, payload: row.payload),
      ),
  ];

  @override
  Future<Envelope?> night(String id) async => switch (await protocol.Night.db
      .findById(_db, protocol.UuidValue.withValidation(id))) {
    final row? => (keyId: row.keyId, nonce: row.nonce, payload: row.payload),
    null => null,
  };

  @override
  Future<void> writeDay(DayRow day, List<DaySeriesRow>? series) async {
    final dayId = protocol.UuidValue.withValidation(day.id);
    await _db.db.transaction((transaction) async {
      final envelope = day.envelope;
      if (await protocol.Day.db.findById(_db, dayId, transaction: transaction)
          case final row?) {
        // Only the named columns change (ADR 0001, rule 1).
        await protocol.Day.db.updateRow(
          _db,
          row.copyWith(
            keyId: envelope.keyId,
            nonce: envelope.nonce,
            payload: envelope.payload,
          ),
          columns: (t) => [t.keyId, t.nonce, t.payload],
          transaction: transaction,
        );
      } else {
        await protocol.Day.db.insertRow(
          _db,
          protocol.Day(
            id: dayId,
            keyId: envelope.keyId,
            nonce: envelope.nonce,
            payload: envelope.payload,
          ),
          transaction: transaction,
        );
      }
      if (series == null) {
        return;
      }
      final kept = {
        for (final row in await protocol.DaySeries.db.find(
          _db,
          where: (t) => t.dayId.equals(dayId),
          transaction: transaction,
        ))
          row.id!.uuid: row,
      };
      for (final row in series) {
        final envelope = row.envelope;
        if (kept.remove(row.id) case final before?) {
          await protocol.DaySeries.db.updateRow(
            _db,
            before.copyWith(
              keyId: envelope.keyId,
              nonce: envelope.nonce,
              payload: envelope.payload,
            ),
            columns: (t) => [t.keyId, t.nonce, t.payload],
            transaction: transaction,
          );
        } else {
          await protocol.DaySeries.db.insertRow(
            _db,
            protocol.DaySeries(
              id: protocol.UuidValue.withValidation(row.id),
              dayId: dayId,
              keyId: envelope.keyId,
              nonce: envelope.nonce,
              payload: envelope.payload,
            ),
            transaction: transaction,
          );
        }
      }
      // What the day no longer has: blanked first (ADR 0002, rule 2), as the
      // instance keeps deleted rows as they last were.
      for (final stale in kept.values) {
        await protocol.DaySeries.db.updateRow(
          _db,
          protocol.DaySeries(
            id: stale.id,
            spaceId: stale.spaceId,
            dayId: stale.dayId,
            payload: ByteData(0),
          ),
          columns: (t) => [t.keyId, t.nonce, t.payload],
          transaction: transaction,
        );
        await protocol.DaySeries.db.deleteRow(
          _db,
          stale,
          transaction: transaction,
        );
      }
    });
    _sync.requestSync();
  }

  @override
  Future<void> writeNight(DayRow night) async {
    final uuid = protocol.UuidValue.withValidation(night.id);
    final envelope = night.envelope;
    if (await protocol.Night.db.findById(_db, uuid) case final row?) {
      await protocol.Night.db.updateRow(
        _db,
        row.copyWith(
          keyId: envelope.keyId,
          nonce: envelope.nonce,
          payload: envelope.payload,
        ),
        columns: (t) => [t.keyId, t.nonce, t.payload],
      );
    } else {
      await protocol.Night.db.insertRow(
        _db,
        protocol.Night(
          id: uuid,
          keyId: envelope.keyId,
          nonce: envelope.nonce,
          payload: envelope.payload,
        ),
      );
    }
    _sync.requestSync();
  }

  @override
  Stream<void> get remoteChanges => _sync.merges;
}
