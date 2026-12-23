import 'dart:typed_data';

import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_taygete_client/halkyone_taygete_client.dart'
    as protocol;
import 'package:halkyone_taygete_flutter/src/feature/workout/data/workout_row_gateway.dart';
import 'package:serverpod_offline_sync_client/offline_sync.dart';

/// [WorkoutRowGateway] on the person's local database, which the sync engine
/// keeps in step with their other devices.
class SyncWorkoutGateway(
  final OfflineSyncDatabaseSession _db,
  final SyncService _sync,
) implements WorkoutRowGateway {
  @override
  Future<List<WorkoutRow>> workouts() async => [
    for (final workout in await protocol.Workout.db.find(
      _db,
      orderBy: (t) => t.id,
    ))
      (
        id: workout.id!.uuid,
        envelope: (
          keyId: workout.keyId,
          nonce: workout.nonce,
          payload: workout.payload,
        ),
      ),
  ];

  @override
  Future<List<SeriesRow>> seriesOf(String workoutId) async {
    final protocol.UuidValue uuid;
    try {
      uuid = protocol.UuidValue.withValidation(workoutId);
    } on FormatException {
      // A route can name anything; what is no id names no workout.
      return const [];
    }
    return [
      for (final series in await protocol.WorkoutSeries.db.find(
        _db,
        where: (t) => t.workoutId.equals(uuid),
        orderBy: (t) => t.id,
      ))
        (
          id: series.id!.uuid,
          workoutId: workoutId,
          envelope: (
            keyId: series.keyId,
            nonce: series.nonce,
            payload: series.payload,
          ),
        ),
    ];
  }

  @override
  Future<void> insert(WorkoutRow workout, List<SeriesRow> series) async {
    await _db.db.transaction((transaction) async {
      await protocol.Workout.db.insertRow(
        _db,
        protocol.Workout(
          id: protocol.UuidValue.withValidation(workout.id),
          keyId: workout.envelope.keyId,
          nonce: workout.envelope.nonce,
          payload: workout.envelope.payload,
        ),
        transaction: transaction,
      );
      if (series.isNotEmpty) {
        await protocol.WorkoutSeries.db.insert(
          _db,
          _rowsOf(series),
          transaction: transaction,
        );
      }
    });
    _sync.requestSync();
  }

  @override
  Future<void> insertSeries(List<SeriesRow> series) async {
    if (series.isNotEmpty) {
      await protocol.WorkoutSeries.db.insert(_db, _rowsOf(series));
      _sync.requestSync();
    }
  }

  List<protocol.WorkoutSeries> _rowsOf(List<SeriesRow> series) => [
    for (final row in series)
      protocol.WorkoutSeries(
        id: protocol.UuidValue.withValidation(row.id),
        workoutId: protocol.UuidValue.withValidation(row.workoutId),
        keyId: row.envelope.keyId,
        nonce: row.envelope.nonce,
        payload: row.envelope.payload,
      ),
  ];

  @override
  Future<void> update(String id, Envelope envelope) async {
    if (await protocol.Workout.db.findById(
          _db,
          protocol.UuidValue.withValidation(id),
        )
        case final workout?) {
      // Only the named columns change (ADR 0001, rule 1).
      await protocol.Workout.db.updateRow(
        _db,
        workout.copyWith(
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
      final series = await protocol.WorkoutSeries.db.find(
        _db,
        where: (t) => t.workoutId.equals(uuid),
        transaction: transaction,
      );
      for (final row in series) {
        await protocol.WorkoutSeries.db.updateRow(
          _db,
          protocol.WorkoutSeries(
            id: row.id,
            spaceId: row.spaceId,
            workoutId: row.workoutId,
            payload: ByteData(0),
          ),
          columns: (t) => [t.keyId, t.nonce, t.payload],
          transaction: transaction,
        );
      }
      if (await protocol.Workout.db.findById(
            _db,
            uuid,
            transaction: transaction,
          )
          case final workout?) {
        await protocol.Workout.db.updateRow(
          _db,
          protocol.Workout(
            id: workout.id,
            spaceId: workout.spaceId,
            payload: ByteData(0),
          ),
          columns: (t) => [t.keyId, t.nonce, t.payload],
          transaction: transaction,
        );
      }
      await protocol.WorkoutSeries.db.deleteWhere(
        _db,
        where: (t) => t.workoutId.equals(uuid),
        transaction: transaction,
      );
      await protocol.Workout.db.deleteWhere(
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
