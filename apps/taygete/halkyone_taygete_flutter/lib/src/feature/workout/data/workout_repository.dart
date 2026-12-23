import 'package:halkyone_taygete_flutter/src/core/privacy/taygete_keys.dart';
import 'package:halkyone_taygete_flutter/src/feature/workout/data/sealed_workout_gateway.dart';
import 'package:halkyone_taygete_flutter/src/feature/workout/data/workout_gateway.dart';
import 'package:halkyone_taygete_flutter/src/feature/workout/data/workout_row_gateway.dart';
import 'package:halkyone_taygete_flutter/src/feature/workout/model/series_chunk.dart';
import 'package:halkyone_taygete_flutter/src/feature/workout/model/stored_workout.dart';
import 'package:halkyone_taygete_flutter/src/feature/workout/model/workout.dart';

/// The person's workouts (ADR 0030, D14) and their series, wherever they are
/// kept ([WorkoutGateway]: sealed on Serverpod's engine).
class WorkoutRepository(final WorkoutGateway _gateway) {
  /// The workouts in [rows] on Serverpod's engine, sealed with the person's
  /// key ([keys]).
  factory sealed(WorkoutRowGateway rows, TaygeteKeys keys) =>
      WorkoutRepository(SealedWorkoutGateway(rows, keys));

  /// Fires when the workouts changed, here or on the person's other devices.
  Stream<void> get changes => _gateway.changes;

  /// Every workout, in the order they were made; one that can't be read here
  /// with its content null.
  Future<List<StoredWorkout>> all() async =>
      (await _gateway.all())..sort((a, b) => a.id.compareTo(b.id));

  /// The series of the workout [workoutId] that can be read here, in time
  /// order.
  Future<List<SeriesChunk>> series(String workoutId) async =>
      (await _gateway.series(workoutId))
        ..sort((a, b) => a.start.compareTo(b.start));

  /// Keeps a new workout with its [series] and returns its id; throws
  /// `KeysMissing` where it is sealed and this device can't seal.
  Future<String> save(WorkoutContent content, List<SeriesChunk> series) =>
      _gateway.add(content, series);

  /// Keeps [content] with its [series] under [id], the one it had where it
  /// was exported (ADR 0075, D4): for an ID nothing is kept under.
  Future<void> restore(
    String id,
    WorkoutContent content,
    List<SeriesChunk> series,
  ) => _gateway.add(content, series, id: id);

  /// Adds [series] to the workout [id] (a heart rate or a track brought in
  /// from Health Connect later, D31).
  Future<void> addSeries(String id, List<SeriesChunk> series) =>
      _gateway.addSeries(id, series);

  /// Replaces what the workout [id] is (its name, notes, totals); its series
  /// stay as they are.
  Future<void> update(String id, WorkoutContent content) =>
      _gateway.update(id, content);

  /// Deletes the workout [id] with its series.
  Future<void> delete(String id) => _gateway.delete(id);

  /// Closes what it holds open.
  Future<void> dispose() => _gateway.dispose();
}
