import 'package:halkyone_app/halkyone_app.dart';

/// A `workout` row as kept: its id and its envelope, sealed (ADR 0030, D7).
typedef WorkoutRow = ({String id, Envelope envelope});

/// A `workout_series` row as kept: its id, its workout's and its envelope.
typedef SeriesRow = ({String id, String workoutId, Envelope envelope});

/// Where the person's workouts are kept: their synced `workout` and
/// `workout_series` rows. The repository seals and opens; this only keeps.
abstract interface class WorkoutRowGateway() {
  /// Every workout row.
  Future<List<WorkoutRow>> workouts();

  /// The series rows of the workout [workoutId].
  Future<List<SeriesRow>> seriesOf(String workoutId);

  /// Keeps a new workout with its series, together or not at all.
  Future<void> insert(WorkoutRow workout, List<SeriesRow> series);

  /// Keeps more series of a workout kept already (one brought in later,
  /// D31).
  Future<void> insertSeries(List<SeriesRow> series);

  /// Replaces the workout [id]'s envelope (an edit); nothing for one gone.
  Future<void> update(String id, Envelope envelope);

  /// Deletes the workout [id] with its series, every payload blanked first
  /// (ADR 0002, rule 2): the sync engine keeps deleted rows as they last
  /// were.
  Future<void> delete(String id);

  /// Fires when a sync brought changes from the person's other devices.
  Stream<void> get remoteChanges;
}
