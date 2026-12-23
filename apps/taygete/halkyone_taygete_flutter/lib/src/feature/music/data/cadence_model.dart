import 'package:equatable/equatable.dart';
import 'package:halkyone_taygete_flutter/src/feature/plan/model/plan.dart';
import 'package:halkyone_taygete_flutter/src/feature/recording/data/recorded_workout.dart';
import 'package:halkyone_taygete_flutter/src/feature/recording/model/recording.dart';
import 'package:halkyone_taygete_flutter/src/feature/workout/data/workout_analysis.dart';
import 'package:halkyone_taygete_flutter/src/feature/workout/data/workout_repository.dart';
import 'package:halkyone_taygete_flutter/src/feature/workout/model/series_chunk.dart';
import 'package:halkyone_taygete_flutter/src/feature/workout/model/workout.dart';

/// How many runs with a cadence it takes before Taygete trusts what they
/// show (ADR 0030, D47).
const minCadenceRuns = 3;

/// How many cadence samples a run needs to count among them: a few
/// minutes' worth.
const minCadenceSamples = 12;

/// How a person's cadence follows their speed on foot (D47, D48): steps a
/// minute = [intercept] + [slope] × metres a second, a line fitted over
/// their past runs; the music follows it for a step that aims at a pace or
/// a speed.
final class const CadenceModel({
  required final double intercept,
  required final double slope,

  /// The cadence the runs had on average: the music's start, before a
  /// step or the steps say another.
  required final int usual,
}) with Equatable {
  /// The cadence at [metresPerSecond], within what running has.
  int at(double metresPerSecond) =>
      (intercept + slope * metresPerSecond).round().clamp(120, 220);

  /// The cadence a step aiming at [target] asks for, at the middle of its
  /// range: a pace (seconds a km) or a speed (km/h); null for any other.
  int? forTarget(Target target) {
    final middle = (target.low + target.high) / 2;
    return switch (target.kind) {
      TargetKind.pace when middle > 0 => at(1000 / middle),
      TargetKind.speed when middle > 0 => at(middle / 3.6),
      _ => null,
    };
  }

  @override
  List<Object?> get props => [intercept, slope, usual];
}

/// The cadence [runs] show against their speed: each cadence sample with
/// the speed over its 10 s through the fixes precise enough; null until
/// [minCadenceRuns] runs have [minCadenceSamples] such samples each.
/// Speeds that hardly vary give the person's usual cadence at any speed.
CadenceModel? cadenceModelOf(
  Iterable<(WorkoutContent, List<SeriesChunk>)> runs,
) {
  final speeds = <double>[];
  final cadences = <double>[];
  var counted = 0;
  for (final (content, series) in runs) {
    final pairs = _pairsOf(recordingOf(content, series), series);
    if (pairs.length < minCadenceSamples) {
      continue;
    }
    counted++;
    for (final (speed, cadence) in pairs) {
      speeds.add(speed);
      cadences.add(cadence);
    }
  }
  if (counted < minCadenceRuns) {
    return null;
  }
  final n = speeds.length;
  final meanSpeed = speeds.reduce((a, b) => a + b) / n;
  final meanCadence = cadences.reduce((a, b) => a + b) / n;
  var spread = 0.0;
  var together = 0.0;
  for (var i = 0; i < n; i++) {
    spread += (speeds[i] - meanSpeed) * (speeds[i] - meanSpeed);
    together += (speeds[i] - meanSpeed) * (cadences[i] - meanCadence);
  }
  // Under 0.3 m/s between its runs' speeds, a slope is noise; and none is
  // steeper than what runners show (some 8 to 15 steps a minute per m/s).
  final slope = spread / n < 0.09 ? 0.0 : (together / spread).clamp(0.0, 25.0);
  return CadenceModel(
    intercept: meanCadence - slope * meanSpeed,
    slope: slope,
    usual: meanCadence.round(),
  );
}

/// How many of the latest runs [cadenceModelFrom] reads.
const cadenceRunsRead = 10;

/// The cadence model of the person's latest [cadenceRunsRead] runs Taygete
/// recorded (D47).
Future<CadenceModel?> cadenceModelFrom(WorkoutRepository workouts) async {
  final runs = [
    for (final workout in await workouts.all())
      if (workout.content case final content?
          when content.activity == Activity.running && content.origin == null)
        (workout.id, content),
  ]..sort((a, b) => b.$2.startedAt.compareTo(a.$2.startedAt));
  return cadenceModelOf([
    for (final (id, content) in runs.take(cadenceRunsRead))
      (content, await workouts.series(id)),
  ]);
}

/// [recording]'s speed in metres a second beside each cadence sample of
/// [series], where its fixes say one: running cadences and speeds only.
List<(double, double)> _pairsOf(
  Recording recording,
  List<SeriesChunk> series,
) {
  final fixes = [
    for (final fix in recording.fixes)
      if (fix.accuracyCm <= maxAccuracyCm) fix,
  ];
  final samples = [
    for (final chunk in series)
      if (chunk.kind == SeriesKind.cadence)
        for (final (i, time) in chunk.absoluteTimes.indexed)
          if (chunk.columns['spm']?[i] case final spm?
              when spm >= 120 && spm <= 230)
            (time: time, spm: spm),
  ]..sort((a, b) => a.time.compareTo(b.time));
  final pairs = <(double, double)>[];
  var first = 0;
  for (final (:time, :spm) in samples) {
    final from = time.subtract(cadenceWindow);
    while (first < fixes.length && fixes[first].time.isBefore(from)) {
      first++;
    }
    var metres = 0.0;
    Fix? start;
    Fix? last;
    for (var j = first; j < fixes.length && !fixes[j].time.isAfter(time); j++) {
      if (last != null) {
        metres += metresBetween(last, fixes[j]);
      }
      start ??= fixes[j];
      last = fixes[j];
    }
    if (start == null || last == null) {
      continue;
    }
    final seconds = last.time.difference(start.time).inMilliseconds / 1000;
    if (seconds < cadenceWindow.inSeconds / 2) {
      continue;
    }
    final speed = metres / seconds;
    if (speed >= 1.5 && speed <= 7) {
      pairs.add((speed, spm.toDouble()));
    }
  }
  return pairs;
}
