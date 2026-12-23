import 'dart:async';

import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_taygete_flutter/src/feature/workout/data/workout_row_gateway.dart';

/// [WorkoutRowGateway] in memory, whose rows a test changes as an instance
/// could; it records the envelopes written, so a test sees what reached it.
/// Blanking before a delete is the sync gateway's.
class MemoryWorkoutGateway() implements WorkoutRowGateway {
  final workoutRows = <String, Envelope>{};
  final seriesRows = <SeriesRow>[];

  /// Every envelope ever written, in order.
  final written = <Envelope>[];

  final _remote = StreamController<void>.broadcast();

  /// As a sync bringing others' changes.
  void bringRemoteChanges() => _remote.add(null);

  @override
  Future<List<WorkoutRow>> workouts() async => [
    for (final MapEntry(:key, :value) in workoutRows.entries)
      (id: key, envelope: value),
  ];

  @override
  Future<List<SeriesRow>> seriesOf(String workoutId) async => [
    for (final row in seriesRows)
      if (row.workoutId == workoutId) row,
  ];

  @override
  Future<void> insert(WorkoutRow workout, List<SeriesRow> series) async {
    workoutRows[workout.id] = workout.envelope;
    seriesRows.addAll(series);
    written
      ..add(workout.envelope)
      ..addAll(series.map((row) => row.envelope));
  }

  @override
  Future<void> insertSeries(List<SeriesRow> series) async {
    seriesRows.addAll(series);
    written.addAll(series.map((row) => row.envelope));
  }

  @override
  Future<void> update(String id, Envelope envelope) async {
    if (workoutRows.containsKey(id)) {
      workoutRows[id] = envelope;
      written.add(envelope);
    }
  }

  @override
  Future<void> delete(String id) async {
    seriesRows.removeWhere((row) => row.workoutId == id);
    workoutRows.remove(id);
  }

  @override
  Stream<void> get remoteChanges => _remote.stream;
}
