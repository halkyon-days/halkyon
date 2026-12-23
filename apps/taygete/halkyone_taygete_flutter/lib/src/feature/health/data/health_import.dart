import 'package:halkyone_taygete_flutter/src/feature/health/data/health_platform.dart';
import 'package:halkyone_taygete_flutter/src/feature/recording/data/recorded_workout.dart';
import 'package:halkyone_taygete_flutter/src/feature/recording/model/recording.dart';
import 'package:halkyone_taygete_flutter/src/feature/workout/model/series_chunk.dart';
import 'package:halkyone_taygete_flutter/src/feature/workout/model/workout.dart';

/// Another app's [session] as a workout of Taygete's (ADR 0030, D31), with
/// [samples] as its series, saved as a recording is: its heart rate, its
/// pauses, a row's power; its distance as the app summed it, its moving
/// time without its pauses, and where it came from.
(WorkoutContent, List<SeriesChunk>) importedWorkout(
  OtherSession session,
  OtherSamples samples,
) {
  final activity = session.activity!;
  bool within(DateTime time) =>
      !time.isBefore(session.start) && !time.isAfter(session.end);
  final recording = Recording(
    activity: activity,
    startedAt: session.start,
    heartRates: [
      for (final rate in samples.heartRates)
        if (within(rate.time)) rate,
    ],
    pauses: [
      for (final (from, to) in session.pauses) ...[
        PauseMark(time: from),
        PauseMark(time: to, paused: false),
      ],
    ],
    // Power has a series of its own only on the rower (D28); a ride's
    // waits for one.
    rowing: activity == Activity.indoorRowing
        ? [
            for (final (time, watts) in samples.power)
              if (within(time)) RowingSample(time: time, watts: watts.round()),
          ]
        : const [],
    endedAt: session.end,
  );
  String? text(String? value) =>
      value == null || value.trim().isEmpty ? null : value.trim();
  return (
    WorkoutContent(
      activity: activity,
      startedAt: session.start,
      endedAt: session.end,
      name: text(session.title),
      notes: text(session.notes),
      distanceMetres: samples.metres?.round(),
      movingTime: movingTimeOf(recording, session.end),
      origin: WorkoutOrigin(
        app: session.app,
        appName: session.appName,
        sessionId: session.id,
      ),
    ),
    seriesOf(recording),
  );
}

/// [heartRates] as the heart-rate series of the workout [content], to add to
/// it.
List<SeriesChunk> heartRateSeries(
  WorkoutContent content,
  List<HeartRate> heartRates,
) => seriesOf(
  Recording(
    activity: content.activity,
    startedAt: content.startedAt,
    heartRates: heartRates,
  ),
);

/// [fixes] as the position series of the workout [content], to add to it.
List<SeriesChunk> trackSeries(WorkoutContent content, List<Fix> fixes) =>
    seriesOf(
      Recording(
        activity: content.activity,
        startedAt: content.startedAt,
        fixes: fixes,
      ),
    );

/// Whether [session] is a double of [workout]: the same kind, overlapping
/// for at least half the shorter of the two.
bool isDouble(OtherSession session, WorkoutContent workout) {
  if (session.activity != workout.activity) {
    return false;
  }
  final from = session.start.isAfter(workout.startedAt)
      ? session.start
      : workout.startedAt;
  final to = session.end.isBefore(workout.endedAt)
      ? session.end
      : workout.endedAt;
  final overlap = to.difference(from);
  final shorter = [
    session.end.difference(session.start),
    workout.endedAt.difference(workout.startedAt),
  ].reduce((a, b) => a < b ? a : b);
  return overlap > Duration.zero && overlap * 2 >= shorter;
}
