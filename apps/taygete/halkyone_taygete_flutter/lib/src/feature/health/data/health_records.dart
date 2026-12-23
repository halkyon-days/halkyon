import 'package:halkyone_taygete_flutter/src/feature/health/data/health_platform.dart';
import 'package:halkyone_taygete_flutter/src/feature/recording/data/recorded_workout.dart';
import 'package:halkyone_taygete_flutter/src/feature/recording/model/recording.dart';
import 'package:halkyone_taygete_flutter/src/feature/workout/data/workout_analysis.dart';
import 'package:halkyone_taygete_flutter/src/feature/workout/model/series_chunk.dart';
import 'package:halkyone_taygete_flutter/src/feature/workout/model/workout.dart';

/// The workout [id] as Health Connect's records (ADR 0030, D31), each at
/// [version]: its session (activity, name, notes, its pauses, its route as
/// its page draws it), its heart rate, speed (the wheel's where the
/// distance is, D51), the rower's or the power meter's watts, the crank's
/// cadence and the steps' as samples in records of [maxChunkLength] at
/// most, its distance and elevation gained as totals. Each record's client ID is the workout's,
/// with its kind and its stretch's number after it.
List<HealthRecord> healthRecordsOf(
  String id,
  WorkoutContent content,
  List<SeriesChunk> series, {
  required int version,
}) {
  final recording = recordingOf(content, series);
  final analysis = analyse(content, series);
  final (start, end) = (content.startedAt, content.endedAt);

  final pauses = <(DateTime, DateTime)>[];
  DateTime? pausedAt;
  for (final mark in recording.pauses) {
    if (mark.paused) {
      pausedAt ??= mark.time;
    } else if (pausedAt != null) {
      pauses.add((pausedAt, mark.time));
      pausedAt = null;
    }
  }
  if (pausedAt != null) {
    pauses.add((pausedAt, end));
  }

  final speeds = rodeByWheel(recording)
      ? _wheelSpeeds(recording)
      : [
          for (final piece in analysis.track)
            for (var i = 1; i < piece.length; i++)
              if (piece[i].time.difference(piece[i - 1].time) case final gap
                  when gap > Duration.zero)
                (
                  piece[i].time,
                  metresBetween(piece[i - 1], piece[i]) /
                      (gap.inMilliseconds / 1000),
                ),
        ];
  final steps = [
    for (final chunk in series)
      if (chunk.kind == SeriesKind.cadence)
        for (final (i, time) in chunk.absoluteTimes.indexed)
          if (chunk.columns['spm']?[i] case final spm?) (time, spm),
  ]..sort((a, b) => a.$1.compareTo(b.$1));

  /// [samples] of [kind] in records of [maxChunkLength] at most, numbered
  /// by their stretch from the start.
  List<HealthSamples> stretched(
    HealthRecordKind kind,
    List<(DateTime, num)> samples,
  ) {
    final byStretch = <int, List<(DateTime, num)>>{};
    for (final sample in samples) {
      final stretch =
          sample.$1.difference(start).inMilliseconds ~/
          maxChunkLength.inMilliseconds;
      (byStretch[stretch] ??= []).add(sample);
    }
    return [
      for (final MapEntry(key: stretch, value: samples) in byStretch.entries)
        HealthSamples(
          kind: kind,
          clientId: '$id/${kind.name}/$stretch',
          version: version,
          start: samples.first.$1,
          end: samples.last.$1,
          samples: samples,
        ),
    ];
  }

  HealthTotal total(HealthRecordKind kind, num metres) => HealthTotal(
    kind: kind,
    clientId: '$id/${kind.name}',
    version: version,
    start: start,
    end: end,
    metres: metres,
  );

  return [
    HealthSession(
      clientId: id,
      version: version,
      start: start,
      end: end,
      activity: content.activity,
      title: content.name,
      notes: content.notes,
      pauses: pauses,
      route: [for (final piece in analysis.track) ...piece],
    ),
    ...stretched(HealthRecordKind.heartRate, [
      for (final rate in recording.heartRates) (rate.time, rate.bpm),
    ]),
    ...stretched(HealthRecordKind.speed, speeds),
    ...stretched(HealthRecordKind.power, [
      for (final sample in recording.rowing)
        if (sample.watts case final watts?) (sample.time, watts),
      for (final reading in recording.power) (reading.time, reading.value),
    ]),
    ...stretched(HealthRecordKind.pedalling, [
      for (final reading in recording.pedalling) (reading.time, reading.value),
    ]),
    ...stretched(HealthRecordKind.stepsCadence, steps),
    if (content.distanceMetres case final metres? when metres > 0)
      total(HealthRecordKind.distance, metres),
    if (analysis.elevationGainMetres case final metres? when metres > 0)
      total(HealthRecordKind.elevation, metres),
  ];
}

/// The wheel's speed (D51), in metres a second, over each stretch of 5 s
/// at least between its readings, those while paused left out.
List<(DateTime, double)> _wheelSpeeds(Recording recording) {
  final mm = recording.wheelMm;
  if (mm == null) {
    return const [];
  }
  final pauses = recording.pauses;
  var next = 0;
  var paused = false;
  Reading? from;
  final speeds = <(DateTime, double)>[];
  for (final reading in recording.wheel) {
    while (next < pauses.length && !pauses[next].time.isAfter(reading.time)) {
      paused = pauses[next++].paused;
      from = null;
    }
    if (paused) {
      continue;
    }
    final start = from ??= reading;
    final gap = reading.time.difference(start.time);
    if (gap >= const Duration(seconds: 5)) {
      final metres = (reading.value - start.value) * mm / 1000;
      speeds.add((reading.time, metres / (gap.inMilliseconds / 1000)));
      from = reading;
    }
  }
  return speeds;
}

/// [records]' client IDs by their kind, as a deletion names them.
Map<HealthRecordKind, List<String>> clientIdsOf(List<HealthRecord> records) {
  final ids = <HealthRecordKind, List<String>>{};
  for (final record in records) {
    (ids[record.kind] ??= []).add(record.clientId);
  }
  return ids;
}
