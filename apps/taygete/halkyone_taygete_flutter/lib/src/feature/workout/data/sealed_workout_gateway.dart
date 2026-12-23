import 'dart:async';
import 'dart:typed_data';

import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_taygete_client/halkyone_taygete_client.dart' show Uuid;
import 'package:halkyone_taygete_flutter/src/core/privacy/keys_missing.dart';
import 'package:halkyone_taygete_flutter/src/core/privacy/taygete_keys.dart';
import 'package:halkyone_taygete_flutter/src/feature/workout/data/series_payload.dart';
import 'package:halkyone_taygete_flutter/src/feature/workout/data/workout_gateway.dart';
import 'package:halkyone_taygete_flutter/src/feature/workout/data/workout_payload.dart';
import 'package:halkyone_taygete_flutter/src/feature/workout/data/workout_row_gateway.dart';
import 'package:halkyone_taygete_flutter/src/feature/workout/model/series_chunk.dart';
import 'package:halkyone_taygete_flutter/src/feature/workout/model/stored_workout.dart';
import 'package:halkyone_taygete_flutter/src/feature/workout/model/workout.dart';

/// The person's workouts on Serverpod's engine (ADR 0030, D14), sealed with
/// their key on the way to the instance and opened on the way back (D7): a
/// workout for its row, a series chunk for its row and its workout, so the
/// instance can neither read them nor move a chunk to another workout.
/// Nothing readable is ever taken as the person's: Taygete writes nothing
/// unsealed, so a readable row is one the instance made up, and shows locked.
class SealedWorkoutGateway(
  final WorkoutRowGateway _gateway,
  final TaygeteKeys _keys,
) implements WorkoutGateway {
  StreamSubscription<void>? _remote;

  /// This device's changes, and those a sync brings while anyone listens.
  late final StreamController<void> _changes = StreamController.broadcast(
    onListen: () => _remote = _gateway.remoteChanges.listen(_changes.add),
    onCancel: () => _remote?.cancel(),
  );

  late final _envelope = PayloadEnvelope(_keys.cipher);

  @override
  Stream<void> get changes => _changes.stream;

  @override
  Future<List<StoredWorkout>> all() async {
    // Keys may have come with a sync.
    await _keys.refresh();
    return [
      for (final row in await _gateway.workouts())
        StoredWorkout(
          row.id,
          switch (_open(row.envelope, table: 'workout', id: row.id)) {
            final payload? => decodeWorkout(payload),
            null => null,
          },
        ),
    ];
  }

  @override
  Future<List<SeriesChunk>> series(String workoutId) async {
    await _keys.refresh();
    return [
      for (final row in await _gateway.seriesOf(workoutId))
        if (_open(
              row.envelope,
              table: 'workout_series',
              id: row.id,
              bound: 'workout:$workoutId',
            )
            case final payload?)
          ?decodeSeries(payload),
    ];
  }

  /// Throws [KeysMissing] where this device can't seal.
  @override
  Future<String> add(
    WorkoutContent content,
    List<SeriesChunk> series, {
    String? id,
  }) async {
    final keyId = await _keys.keyToWrite();
    final kept = id ?? const Uuid().v7();
    await _gateway.insert(
      (
        id: kept,
        envelope: _envelope.seal(
          encodeWorkout(content),
          keyId: keyId,
          table: 'workout',
          id: kept,
        ),
      ),
      [
        for (final chunk in series)
          _sealedSeries(const Uuid().v7(), kept, chunk, keyId),
      ],
    );
    _changes.add(null);
    return kept;
  }

  @override
  Future<void> addSeries(String id, List<SeriesChunk> series) async {
    final keyId = await _keys.keyToWrite();
    await _gateway.insertSeries([
      for (final chunk in series)
        _sealedSeries(const Uuid().v7(), id, chunk, keyId),
    ]);
    _changes.add(null);
  }

  @override
  Future<void> update(String id, WorkoutContent content) async {
    final keyId = await _keys.keyToWrite();
    await _gateway.update(
      id,
      _envelope.seal(
        encodeWorkout(content),
        keyId: keyId,
        table: 'workout',
        id: id,
      ),
    );
    _changes.add(null);
  }

  @override
  Future<void> delete(String id) async {
    await _gateway.delete(id);
    _changes.add(null);
  }

  @override
  Future<void> dispose() => _changes.close();

  SeriesRow _sealedSeries(
    String id,
    String workoutId,
    SeriesChunk chunk,
    String keyId,
  ) => (
    id: id,
    workoutId: workoutId,
    envelope: _envelope.seal(
      encodeSeries(chunk),
      keyId: keyId,
      table: 'workout_series',
      id: id,
      bound: 'workout:$workoutId',
    ),
  );

  /// The payload of [envelope], opened where it is sealed and opens for
  /// where it is kept; null otherwise, a readable one included.
  ByteData? _open(
    Envelope envelope, {
    required String table,
    required String id,
    String bound = '',
  }) {
    if (envelope.keyId == null) {
      return null;
    }
    return switch (_envelope.open(
      envelope,
      table: table,
      id: id,
      bound: bound,
    )) {
      Readable(:final payload) => payload,
      Locked() => null,
    };
  }
}
