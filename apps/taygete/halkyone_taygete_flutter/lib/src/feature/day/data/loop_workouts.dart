import 'package:halkyone_taygete_flutter/src/feature/day/model/loop_session.dart';
import 'package:halkyone_taygete_flutter/src/feature/health/data/health_import.dart';
import 'package:halkyone_taygete_flutter/src/feature/recording/model/recording.dart';
import 'package:halkyone_taygete_flutter/src/feature/workout/data/workout_repository.dart';
import 'package:halkyone_taygete_flutter/src/feature/workout/model/series_chunk.dart';
import 'package:halkyone_taygete_flutter/src/feature/workout/model/workout.dart';

/// Taygete's activity for Polar's sport [id]: only those the SDK itself names
/// (running 1, cycling 2); every other, its default *Other outdoor* (16)
/// among them, is [Activity.other] until a band shows its IDs.
Activity activityOfSport(int? id) => switch (id) {
  1 => Activity.running,
  2 => Activity.cycling,
  _ => Activity.other,
};

/// [session] as a workout of Taygete's (ADR 0030, D39): its sport, its time,
/// its distance as the band summed it, and its heart rate as its series.
(WorkoutContent, List<SeriesChunk>) loopWorkout(LoopSession session) {
  final content = WorkoutContent(
    activity: activityOfSport(session.sport),
    startedAt: session.start,
    endedAt: session.end,
    distanceMetres: switch (session.metres) {
      final metres? when metres > 0 => metres.round(),
      _ => null,
    },
    movingTime: session.duration,
    origin: WorkoutOrigin(
      app: loopApp,
      appName: 'Polar Loop',
      sessionId: session.id,
    ),
  );
  return (content, heartRateSeries(content, loopHeartRates(session)));
}

/// [session]'s heart rate, each sample at its time.
List<HeartRate> loopHeartRates(LoopSession session) {
  final interval = session.interval;
  if (interval == null) {
    return const [];
  }
  return [
    for (final (i, bpm) in session.heart.indexed)
      if (bpm != null)
        HeartRate(time: session.start.add(interval * i), bpm: bpm),
  ];
}

/// Whether [session] is a double of [workout], whatever the sports (D39):
/// overlapping for at least half the shorter of the two.
bool isLoopDouble(LoopSession session, WorkoutContent workout) {
  final from = session.start.isAfter(workout.startedAt)
      ? session.start
      : workout.startedAt;
  final to = session.end.isBefore(workout.endedAt)
      ? session.end
      : workout.endedAt;
  final overlap = to.difference(from);
  final shorter = [
    session.duration,
    workout.endedAt.difference(workout.startedAt),
  ].reduce((a, b) => a < b ? a : b);
  return overlap > Duration.zero && overlap * 2 >= shorter;
}

/// Keeps [sessions] as workouts (D39), but those [taken] before or kept as
/// a workout already: a double of a workout Taygete recorded gives it its
/// heart rate where it has none, and is no workout of its own. Returns the
/// IDs to remember as taken from now on, those found kept already among
/// them; throws `KeysMissing` where this device can't seal.
Future<Set<String>> takeLoopSessions(
  WorkoutRepository workouts,
  Iterable<LoopSession> sessions, {
  required Set<String> taken,
}) async {
  final now = <String>{};
  final fresh = [
    for (final session in sessions)
      if (!taken.contains(session.id)) session,
  ];
  if (fresh.isEmpty) {
    return now;
  }
  final all = await workouts.all();
  final kept = {
    for (final workout in all)
      if (workout.content?.origin case WorkoutOrigin(
        app: loopApp,
        :final sessionId,
      ))
        sessionId,
  };
  for (final session in fresh) {
    now.add(session.id);
    if (kept.contains(session.id)) {
      continue;
    }
    final double = all
        .where(
          (workout) => switch (workout.content) {
            final content? =>
              content.origin == null && isLoopDouble(session, content),
            null => false,
          },
        )
        .firstOrNull;
    if (double != null) {
      final series = await workouts.series(double.id);
      if (!series.any((chunk) => chunk.kind == SeriesKind.heartRate)) {
        await workouts.addSeries(
          double.id,
          heartRateSeries(double.content!, loopHeartRates(session)),
        );
      }
      continue;
    }
    final (content, series) = loopWorkout(session);
    await workouts.save(content, series);
  }
  return now;
}
