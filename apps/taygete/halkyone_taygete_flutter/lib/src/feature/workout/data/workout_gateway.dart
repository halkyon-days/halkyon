import 'package:halkyone_taygete_flutter/src/feature/workout/model/series_chunk.dart';
import 'package:halkyone_taygete_flutter/src/feature/workout/model/stored_workout.dart';
import 'package:halkyone_taygete_flutter/src/feature/workout/model/workout.dart';

/// Where the person's workouts and their series are kept, in the model's
/// terms: on Serverpod's engine sealed with the person's key
/// (`SealedWorkoutGateway`).
abstract interface class WorkoutGateway() {
  /// Fires when the workouts changed, here or on the person's other devices.
  Stream<void> get changes;

  /// Every workout; one that can't be read here with its content null.
  Future<List<StoredWorkout>> all();

  /// The series of the workout [workoutId] that can be read here now.
  Future<List<SeriesChunk>> series(String workoutId);

  /// Keeps a new workout with its [series] and returns its id: [id] where
  /// given, the one it had where it was exported (ADR 0075, D4), which
  /// nothing is kept under yet.
  Future<String> add(
    WorkoutContent content,
    List<SeriesChunk> series, {
    String? id,
  });

  /// Adds [series] to the workout [id].
  Future<void> addSeries(String id, List<SeriesChunk> series);

  /// Replaces what the workout [id] is; its series stay as they are.
  Future<void> update(String id, WorkoutContent content);

  /// Deletes the workout [id] with its series.
  Future<void> delete(String id);

  /// Closes what it holds open.
  Future<void> dispose();
}
