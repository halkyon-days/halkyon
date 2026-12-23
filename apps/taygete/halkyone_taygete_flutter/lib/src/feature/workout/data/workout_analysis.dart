import 'dart:math';

import 'package:equatable/equatable.dart';
import 'package:halkyone_taygete_flutter/src/feature/plan/model/plan.dart';
import 'package:halkyone_taygete_flutter/src/feature/recording/data/recorded_workout.dart';
import 'package:halkyone_taygete_flutter/src/feature/recording/model/recording.dart';
import 'package:halkyone_taygete_flutter/src/feature/workout/model/series_chunk.dart';
import 'package:halkyone_taygete_flutter/src/feature/workout/model/workout.dart';

/// The climb, in metres, GPS's altitude must make before it counts (ADR 0030,
/// D24): its noise is a few metres.
const climbThresholdMetres = 3;

/// A stretch of a workout's distance and the time it moved over it.
final class const Split({
  /// How long it is: the split's length, the last one as long as it went.
  required final int metres,
  required final Duration movingTime,

  /// The heart's average rate over it, where a strap recorded it (D27).
  final int? averageBpm,

  /// On the rower, its average stroke rate and watts (D28).
  final double? strokeRate,
  final int? watts,
}) with Equatable {
  @override
  List<Object?> get props => [
    metres,
    movingTime,
    averageBpm,
    strokeRate,
    watts,
  ];
}

/// A plan's step as a workout ran it, with its figures (D43): the heart's
/// average rate, on the rower the average stroke rate and watts, and
/// whether it held its target (null without one, or without the figure).
final class const LapFigures({
  required final WorkoutLap lap,
  final int? averageBpm,
  final double? strokeRate,
  final int? watts,
  final bool? held,
}) with Equatable {
  @override
  List<Object?> get props => [lap, averageBpm, strokeRate, watts, held];
}

/// Where on a chart's x a stretch runs, from `from` to `to`.
typedef ChartBand = ({double from, double to});

/// A point of a chart: `x` metres in (or seconds of moving time, where a
/// chart runs over the time), and its `value`.
typedef ChartPoint = ({double x, double value});

/// What a workout's page shows of its series (D24).
final class const WorkoutAnalysis({
  /// The track in pieces, one between each pause and the next, of the
  /// fixes precise enough (D20): a pause is a gap, not a straight jump.
  required final List<List<Fix>> track,

  /// Per kilometre on foot, per 5 km cycling, per 500 m on the rower.
  required final List<Split> splits,

  /// The climbs above [climbThresholdMetres] (above [barometerClimbMetres]
  /// by the barometer, D49), added up; null without altitudes.
  required final int? elevationGainMetres,

  /// The pace (seconds a kilometre takes) on foot, the speed (km/h)
  /// cycling, the split (seconds 500 m take) on the rower, over the
  /// distance.
  required final List<ChartPoint> chart,

  /// The altitude in metres over the distance; empty without altitudes.
  required final List<ChartPoint> elevation,

  /// The heart's average and highest rate while moving, where a strap
  /// recorded it (D27).
  final int? averageBpm,
  final int? maxBpm,

  /// The heart's rate over the distance where it has a track
  /// ([heartRateByDistance]), else over the moving time.
  final List<ChartPoint> heartRate = const [],
  final bool heartRateByDistance = false,

  /// On the rower (D28): the stroke rate and watts over the distance, their
  /// averages while moving, the highest watts, and the strokes.
  final List<ChartPoint> strokeRate = const [],
  final List<ChartPoint> watts = const [],
  final double? averageStrokeRate,
  final int? averageWatts,
  final int? maxWatts,
  final int? strokes,

  /// On a bike with its sensors (D49): the crank's cadence over the
  /// distance and its average while pedalling, and the normalised power
  /// (its watts are [watts]).
  final List<ChartPoint> pedalling = const [],
  final int? averageCadence,
  final int? normalisedPower,

  /// The plan's steps as run (D43), and where its work steps ran on the
  /// charts, to shade.
  final List<LapFigures> laps = const [],
  final List<ChartBand> workBands = const [],
});

/// How long a split is for [activity].
int splitMetresOf(Activity activity) => switch (activity) {
  Activity.cycling || Activity.indoorCycling => 5000,
  Activity.indoorRowing => 500,
  _ => 1000,
};

/// [content] and its [series] read for its page.
WorkoutAnalysis analyse(WorkoutContent content, List<SeriesChunk> series) {
  final recording = withBarometer(recordingOf(content, series));
  final points = _moving(recording);
  final rowed = recording.rowing.isNotEmpty;
  // How far it had gone over its moving time: by the track, or the rower.
  final progress = rowed
      ? _rowedProgress(recording)
      : rodeByWheel(recording)
      ? _wheelProgress(recording)
      : [for (final p in points) (metres: p.metres, moving: p.moving)];
  final byDistance = progress.length > 1 && progress.last.metres > 0;
  double xAt(Duration moving) =>
      byDistance ? _metresAt(progress, moving) : moving.inMilliseconds / 1000;
  final rates = [
    for (final (rate, moving) in _whileMoving(
      recording,
      recording.heartRates,
      (rate) => rate.time,
    ))
      (value: rate.bpm, x: xAt(moving)),
  ];
  final frames = _whileMoving(
    recording,
    recording.rowing,
    (sample) => sample.time,
  );
  final strokeRates = [
    for (final (sample, moving) in frames)
      if (sample.strokeRate case final rate?) (value: rate, x: xAt(moving)),
  ];
  final powered = _whileMoving(
    recording,
    recording.power,
    (reading) => reading.time,
  );
  final watts = [
    for (final (sample, moving) in frames)
      if (sample.watts case final watts?) (value: watts, x: xAt(moving)),
    // A bike's power meter (D49).
    for (final (reading, moving) in powered)
      (value: reading.value, x: xAt(moving)),
  ];
  final pedalling = [
    for (final (reading, moving) in _whileMoving(
      recording,
      recording.pedalling,
      (reading) => reading.time,
    ))
      (value: reading.value, x: xAt(moving)),
  ];
  // Coasting counts in the chart, not in the cadence pedalled.
  final pedalled = [
    for (final p in pedalling)
      if (p.value > 0) p.value,
  ];
  final bpms = [for (final rate in rates) rate.value];
  final wattsAlone = [for (final w in watts) w.value];
  final bin = byDistance
      ? _binMetres(progress)
      : max<double>(10, (rates.lastOrNull?.x ?? 0) / 100);
  return WorkoutAnalysis(
    track: [
      for (final piece in _pieces(points)) [for (final p in piece) p.fix],
    ],
    splits: _splits(
      progress,
      splitMetresOf(content.activity),
      rates: byDistance ? rates : const [],
      strokeRates: strokeRates,
      watts: watts,
    ),
    elevationGainMetres: _gain(
      points,
      recording.pressures.isEmpty ? climbThresholdMetres : barometerClimbMetres,
    ),
    chart: _chart(
      progress,
      per: switch (content.activity) {
        Activity.cycling || Activity.indoorCycling => null,
        Activity.indoorRowing => 500,
        _ => 1000,
      },
    ),
    elevation: _elevation(points),
    averageBpm: bpms.isEmpty ? null : _mean(bpms).round(),
    maxBpm: bpms.isEmpty ? null : bpms.reduce(max),
    heartRate: _binned(rates, bin),
    heartRateByDistance: byDistance,
    strokeRate: byDistance ? _binned(strokeRates, bin) : const [],
    watts: byDistance ? _binned(watts, bin) : const [],
    averageStrokeRate: strokeRates.isEmpty
        ? null
        : _mean([for (final r in strokeRates) r.value]),
    averageWatts: wattsAlone.isEmpty ? null : _mean(wattsAlone).round(),
    maxWatts: wattsAlone.isEmpty ? null : wattsAlone.reduce(max),
    strokes: rowed ? _rowedStrokes(recording) : null,
    pedalling: byDistance ? _binned(pedalling, bin) : const [],
    averageCadence: pedalled.isEmpty ? null : _mean(pedalled).round(),
    normalisedPower: normalisedPowerOf([
      for (final (reading, moving) in powered) (reading.value, moving),
    ]),
    laps: [
      for (final lap in content.plan?.laps ?? const <WorkoutLap>[])
        _lapFigures(
          lap,
          recording,
          frames,
          maxHeartRate: content.plan?.maxHeartRate,
        ),
    ],
    workBands: [
      for (final lap in content.plan?.laps ?? const <WorkoutLap>[])
        if (lap.step.kind == StepKind.work)
          (
            from: xAt(_movingAtTime(recording, lap.startedAt)),
            to: xAt(_movingAtTime(recording, lap.endedAt)),
          ),
    ],
  );
}

/// How long [recording] had moved at [time].
Duration _movingAtTime(Recording recording, DateTime time) =>
    movingTimeOf(recordingUntil(recording, time), time);

/// [lap]'s figures from the samples taken while it ran and moved.
LapFigures _lapFigures(
  WorkoutLap lap,
  Recording recording,
  List<(RowingSample, Duration)> frames, {
  required int? maxHeartRate,
}) {
  bool within(DateTime time) =>
      !time.isBefore(lap.startedAt) && time.isBefore(lap.endedAt);
  final bpms = [
    for (final (rate, _) in _whileMoving(
      recording,
      recording.heartRates,
      (rate) => rate.time,
    ))
      if (within(rate.time)) rate.bpm,
  ];
  final rowed = [
    for (final (sample, _) in frames)
      if (within(sample.time)) sample,
  ];
  final rates = [for (final s in rowed) ?s.strokeRate];
  final watts = [for (final s in rowed) ?s.watts];
  final averageBpm = bpms.isEmpty ? null : _mean(bpms).round();
  final strokeRate = rates.isEmpty ? null : _mean(rates);
  final averageWatts = watts.isEmpty ? null : _mean(watts).round();
  return LapFigures(
    lap: lap,
    averageBpm: averageBpm,
    strokeRate: strokeRate,
    watts: averageWatts,
    held: switch (lap.step.target) {
      final target? => _held(
        target,
        lap,
        bpm: averageBpm,
        strokeRate: strokeRate,
        watts: averageWatts,
        maxHeartRate: maxHeartRate,
      ),
      null => null,
    },
  );
}

/// Whether [lap] held [target] on its averages: its pace, speed or split
/// over its moving time and distance, its heart rate (a zone's for
/// [maxHeartRate]), its stroke rate or watts; null without the figure.
bool? _held(
  Target target,
  WorkoutLap lap, {
  required int? bpm,
  required double? strokeRate,
  required int? watts,
  required int? maxHeartRate,
}) {
  final seconds = lap.movingTime.inMilliseconds / 1000;
  final metres = lap.metres ?? 0;
  final moved = seconds > 0 && metres > 0;
  final value = switch (target.kind) {
    TargetKind.pace => moved ? seconds / metres * 1000 : null,
    TargetKind.speed => moved ? metres / seconds * 3.6 : null,
    TargetKind.split => moved ? seconds / metres * 500 : null,
    TargetKind.heartRate || TargetKind.heartZone => bpm?.toDouble(),
    TargetKind.strokeRate => strokeRate,
    TargetKind.watts => watts?.toDouble(),
  };
  final range = switch (target.kind) {
    TargetKind.heartZone => switch (maxHeartRate) {
      final max? => () {
        final zone = heartZone(target.low.round(), max);
        return (zone.low.toDouble(), zone.high.toDouble());
      }(),
      null => null,
    },
    _ => (target.low, target.high),
  };
  if (value == null || range == null) {
    return null;
  }
  return value >= range.$1 && value <= range.$2;
}

/// How far it had gone at a moving time: `metres` at `moving`.
typedef _Progress = ({double metres, Duration moving});

/// A value at `x` metres in, or seconds of moving time.
typedef _Value = ({num value, double x});

double _mean(List<num> values) {
  var sum = 0.0;
  for (final value in values) {
    sum += value;
  }
  return sum / values.length;
}

/// The [items] of [recording] taken while moving, each with the moving time
/// it was taken at.
List<(T, Duration)> _whileMoving<T>(
  Recording recording,
  List<T> items,
  DateTime Function(T item) timeOf,
) {
  final pauses = recording.pauses;
  final moving = <(T, Duration)>[];
  var next = 0;
  var paused = false;
  var pausedFor = Duration.zero;
  DateTime? pausedAt;
  for (final item in items) {
    final time = timeOf(item);
    while (next < pauses.length && !pauses[next].time.isAfter(time)) {
      final mark = pauses[next++];
      if (mark.paused && !paused) {
        pausedAt = mark.time;
      } else if (!mark.paused && paused && pausedAt != null) {
        pausedFor += mark.time.difference(pausedAt);
      }
      paused = mark.paused;
    }
    if (!paused) {
      moving.add((item, time.difference(recording.startedAt) - pausedFor));
    }
  }
  return moving;
}

/// The rower's metres over its moving time (D28), counted as the saved
/// distance is: each frame's growth while moving.
List<_Progress> _rowedProgress(Recording recording) {
  final progress = <_Progress>[];
  int? before;
  var metres = 0;
  for (final (sample, moving) in _whileMoving(
    recording,
    recording.rowing,
    (sample) => sample.time,
  )) {
    final now = sample.metres;
    if (now == null) {
      continue;
    }
    if (before != null && now > before) {
      metres += now - before;
    }
    before = now;
    progress.add((metres: metres.toDouble(), moving: moving));
  }
  return progress;
}

/// The wheel's metres over its moving time (D49), by its circumference.
List<_Progress> _wheelProgress(Recording recording) {
  final mm = recording.wheelMm ?? 0;
  final progress = <_Progress>[];
  int? before;
  var turns = 0;
  for (final (reading, moving) in _whileMoving(
    recording,
    recording.wheel,
    (reading) => reading.time,
  )) {
    if (before != null && reading.value > before) {
      turns += reading.value - before;
    }
    before = reading.value;
    progress.add((metres: turns * mm / 1000, moving: moving));
  }
  return progress;
}

/// The strokes rowed while moving.
int _rowedStrokes(Recording recording) {
  int? before;
  var strokes = 0;
  for (final (sample, _) in _whileMoving(
    recording,
    recording.rowing,
    (sample) => sample.time,
  )) {
    final now = sample.strokes;
    if (now == null) {
      continue;
    }
    if (before != null && now > before) {
      strokes += now - before;
    }
    before = now;
  }
  return strokes;
}

/// How far it had gone at [moving], between the points around it.
double _metresAt(List<_Progress> points, Duration moving) {
  if (moving <= points.first.moving) {
    return points.first.metres;
  }
  for (var i = 1; i < points.length; i++) {
    final (a, b) = (points[i - 1], points[i]);
    if (b.moving >= moving) {
      final span = (b.moving - a.moving).inMilliseconds;
      final share = span == 0 ? 1.0 : (moving - a.moving).inMilliseconds / span;
      return a.metres + share * (b.metres - a.metres);
    }
  }
  return points.last.metres;
}

/// [values] averaged over stretches of [bin], each at its stretch's end.
List<ChartPoint> _binned(List<_Value> values, double bin) {
  final chart = <ChartPoint>[];
  final inBin = <num>[];
  var end = bin;
  for (final value in values) {
    while (value.x > end) {
      if (inBin.isNotEmpty) {
        chart.add((x: end, value: _mean(inBin)));
        inBin.clear();
      }
      end += bin;
    }
    inBin.add(value.value);
  }
  if (inBin.isNotEmpty) {
    chart.add((x: values.last.x, value: _mean(inBin)));
  }
  return chart;
}

/// The recording [series] hold again, as it was saved; Health Connect's
/// records are made from it too (D31).
Recording recordingOf(WorkoutContent content, List<SeriesChunk> series) {
  final fixes = <Fix>[];
  final pauses = <PauseMark>[];
  final heartRates = <HeartRate>[];
  final rowing = <RowingSample>[];
  final pressures = <Pressure>[];
  int? wheelMm;
  final readings = {
    SeriesKind.wheel: <Reading>[],
    SeriesKind.pedalling: <Reading>[],
    SeriesKind.power: <Reading>[],
  };
  for (final chunk in series) {
    final times = chunk.absoluteTimes;
    final columns = chunk.columns;
    switch (chunk.kind) {
      case SeriesKind.position:
        for (var i = 0; i < times.length; i++) {
          final (lat, lon, acc) = (
            columns['lat']?[i],
            columns['lon']?[i],
            columns['acc']?[i],
          );
          if (lat != null && lon != null && acc != null) {
            fixes.add(
              Fix(
                time: times[i],
                latE7: lat,
                lonE7: lon,
                accuracyCm: acc,
                altitudeCm: columns['alt']?[i],
              ),
            );
          }
        }
      case SeriesKind.pauses:
        for (var i = 0; i < times.length; i++) {
          pauses.add(
            PauseMark(
              time: times[i],
              paused: columns['paused']?[i] == 1,
              auto: columns['auto']?[i] == 1,
            ),
          );
        }
      case SeriesKind.heartRate:
        for (var i = 0; i < times.length; i++) {
          if (columns['bpm']?[i] case final bpm?) {
            heartRates.add(HeartRate(time: times[i], bpm: bpm));
          }
        }
      case SeriesKind.rowing:
        for (var i = 0; i < times.length; i++) {
          rowing.add(
            RowingSample(
              time: times[i],
              strokeRate: switch (columns['rate2']?[i]) {
                final half? => half / 2,
                null => null,
              },
              strokes: columns['strokes']?[i],
              metres: columns['metres']?[i],
              watts: columns['watts']?[i],
            ),
          );
        }
      case SeriesKind.pressure:
        for (var i = 0; i < times.length; i++) {
          if (columns['dpa']?[i] case final decipascals?) {
            pressures.add(Pressure(time: times[i], decipascals: decipascals));
          }
        }
      case SeriesKind.wheel || SeriesKind.pedalling || SeriesKind.power:
        if (chunk.kind == SeriesKind.wheel) {
          wheelMm ??= columns['mm']?.nonNulls.firstOrNull;
        }
        final column = switch (chunk.kind) {
          SeriesKind.wheel => 'revs',
          SeriesKind.pedalling => 'rpm',
          _ => 'watts',
        };
        for (var i = 0; i < times.length; i++) {
          if (columns[column]?[i] case final value?) {
            readings[chunk.kind]!.add(Reading(time: times[i], value: value));
          }
        }
      case SeriesKind.cadence:
      // A recording holds its steps, which a cadence can't give back; the
      // music reads it from the series (`cadenceModelOf`).
    }
  }
  rowing.sort((a, b) => a.time.compareTo(b.time));
  fixes.sort((a, b) => a.time.compareTo(b.time));
  pauses.sort((a, b) => a.time.compareTo(b.time));
  heartRates.sort((a, b) => a.time.compareTo(b.time));
  pressures.sort((a, b) => a.time.compareTo(b.time));
  for (final list in readings.values) {
    list.sort((a, b) => a.time.compareTo(b.time));
  }
  return Recording(
    activity: content.activity,
    startedAt: content.startedAt,
    fixes: fixes,
    pauses: pauses,
    heartRates: heartRates,
    rowing: rowing,
    pressures: pressures,
    wheel: readings[SeriesKind.wheel]!,
    pedalling: readings[SeriesKind.pedalling]!,
    power: readings[SeriesKind.power]!,
    wheelMm: wheelMm,
    endedAt: content.endedAt,
  );
}

/// The normalised power of [watts] read at their moving times (D49), as
/// Coggan defines it: the watts a second (the last reading held 5 s, none
/// after), their 30 s rolling average, its fourth powers' mean, and that's
/// fourth root; null under a minute of readings.
int? normalisedPowerOf(List<(int, Duration)> watts) {
  if (watts.isEmpty) {
    return null;
  }
  final first = watts.first.$2.inSeconds;
  final seconds = watts.last.$2.inSeconds - first + 1;
  if (seconds < 60) {
    return null;
  }
  final each = List<double>.filled(seconds, 0);
  var next = 0;
  int? held;
  var heldAt = 0;
  for (var s = 0; s < seconds; s++) {
    while (next < watts.length && watts[next].$2.inSeconds - first <= s) {
      held = watts[next].$1;
      heldAt = watts[next].$2.inSeconds - first;
      next++;
    }
    each[s] = held != null && s - heldAt <= 5 ? held.toDouble() : 0;
  }
  var window = 0.0;
  var sum = 0.0;
  var count = 0;
  for (var s = 0; s < seconds; s++) {
    window += each[s];
    if (s >= 30) {
      window -= each[s - 30];
    }
    if (s >= 29) {
      sum += pow(window / 30, 4);
      count++;
    }
  }
  return pow(sum / count, 0.25).round();
}

/// The climb, in metres, the barometer's elevation must make before it
/// counts (D49): its noise is a fraction of a metre.
const barometerClimbMetres = 1;

/// [recording] with its fixes' altitudes from the barometer (D49), where it
/// kept the air's pressure: each fix's height by the standard atmosphere at
/// the pressure then (between two readings, as it went; a minute from the
/// nearest at most), moved by the median of the GPS altitudes less those,
/// so that its changes are the barometer's and its level GPS's on the
/// whole; as it is without readings.
Recording withBarometer(Recording recording) {
  final pressures = recording.pressures;
  if (pressures.isEmpty || recording.fixes.isEmpty) {
    return recording;
  }
  double height(double decipascals) =>
      44330 * (1 - pow(decipascals / 1013250, 1 / 5.255).toDouble());
  var next = 0;
  double? pressureAt(DateTime time) {
    while (next < pressures.length && pressures[next].time.isBefore(time)) {
      next++;
    }
    final after = next < pressures.length ? pressures[next] : null;
    final before = next > 0 ? pressures[next - 1] : null;
    if (before != null && after != null) {
      final span = after.time.difference(before.time).inMilliseconds;
      final share = span == 0
          ? 0
          : time.difference(before.time).inMilliseconds / span;
      return before.decipascals +
          (after.decipascals - before.decipascals) * share.toDouble();
    }
    final nearest = before ?? after!;
    return time.difference(nearest.time).abs() <= const Duration(minutes: 1)
        ? nearest.decipascals.toDouble()
        : null;
  }

  final heights = [
    for (final fix in recording.fixes)
      switch (pressureAt(fix.time)) {
        final decipascals? => height(decipascals),
        null => null,
      },
  ];
  final offsets = [
    for (final (i, fix) in recording.fixes.indexed)
      if ((fix.altitudeCm, heights[i]) case (final cm?, final height?)
          when fix.accuracyCm <= maxAccuracyCm)
        cm / 100 - height,
  ]..sort();
  final offset = offsets.isEmpty ? 0.0 : offsets[offsets.length ~/ 2];
  return Recording(
    activity: recording.activity,
    startedAt: recording.startedAt,
    fixes: [
      for (final (i, fix) in recording.fixes.indexed)
        Fix(
          time: fix.time,
          latE7: fix.latE7,
          lonE7: fix.lonE7,
          accuracyCm: fix.accuracyCm,
          altitudeCm: switch (heights[i]) {
            final height? => ((height + offset) * 100).round(),
            null => fix.altitudeCm,
          },
        ),
    ],
    heartRates: recording.heartRates,
    steps: recording.steps,
    pauses: recording.pauses,
    pressures: pressures,
    straps: recording.straps,
    loops: recording.loops,
    rowing: recording.rowing,
    rowers: recording.rowers,
    wheel: recording.wheel,
    pedalling: recording.pedalling,
    power: recording.power,
    speedSensors: recording.speedSensors,
    powerMeters: recording.powerMeters,
    wheelMm: recording.wheelMm,
    plan: recording.plan,
    planSteps: recording.planSteps,
    planMaxHeartRate: recording.planMaxHeartRate,
    route: recording.route,
    guidance: recording.guidance,
    endedAt: recording.endedAt,
  );
}

/// A fix that counts, with how far and how long it had moved by then, and
/// whether a pause came before it since the fix before.
typedef _Point = ({Fix fix, double metres, Duration moving, bool afterPause});

/// The fixes precise enough taken while moving, in order, with the distance
/// and moving time up to each, as the saved totals count them.
List<_Point> _moving(Recording recording) {
  final pauses = recording.pauses;
  final points = <_Point>[];
  var next = 0;
  var paused = false;
  var pausedFor = Duration.zero;
  DateTime? pausedAt;
  var broken = false;
  var metres = 0.0;
  for (final fix in recording.fixes) {
    while (next < pauses.length && !pauses[next].time.isAfter(fix.time)) {
      final mark = pauses[next++];
      if (mark.paused && !paused) {
        pausedAt = mark.time;
      } else if (!mark.paused && paused && pausedAt != null) {
        pausedFor += mark.time.difference(pausedAt);
      }
      paused = mark.paused;
      broken = true;
    }
    if (paused || fix.accuracyCm > maxAccuracyCm) {
      continue;
    }
    final last = points.lastOrNull;
    if (last != null && !broken) {
      metres += metresBetween(last.fix, fix);
    }
    points.add((
      fix: fix,
      metres: metres,
      moving: fix.time.difference(recording.startedAt) - pausedFor,
      afterPause: broken && last != null,
    ));
    broken = false;
  }
  return points;
}

/// [points] cut where a pause came between two.
List<List<_Point>> _pieces(List<_Point> points) {
  final pieces = <List<_Point>>[];
  for (final point in points) {
    if (pieces.isEmpty || point.afterPause) {
      pieces.add([]);
    }
    pieces.last.add(point);
  }
  return pieces;
}

/// The moving time at [metres] in, between the points around it.
Duration _movingAt(List<_Progress> points, double metres) {
  for (var i = 1; i < points.length; i++) {
    final (a, b) = (points[i - 1], points[i]);
    if (b.metres >= metres) {
      final span = b.metres - a.metres;
      final share = span == 0 ? 1.0 : (metres - a.metres) / span;
      final ms =
          a.moving.inMilliseconds +
          share * (b.moving - a.moving).inMilliseconds;
      return Duration(milliseconds: ms.round());
    }
  }
  return points.last.moving;
}

List<Split> _splits(
  List<_Progress> points,
  int length, {
  required List<_Value> rates,
  required List<_Value> strokeRates,
  required List<_Value> watts,
}) {
  if (points.length < 2) {
    return const [];
  }
  final total = points.last.metres;
  final splits = <Split>[];
  var before = points.first.moving;
  for (var end = length.toDouble(); ; end += length) {
    final last = end >= total;
    final at = last ? total : end;
    final moving = last ? points.last.moving : _movingAt(points, at);
    final metres = (at - (end - length)).round();
    if (metres > 0) {
      final from = end - length;
      double? mean(List<_Value> values) {
        final within = [
          for (final value in values)
            if (value.x >= from && (value.x < at || last)) value.value,
        ];
        return within.isEmpty ? null : _mean(within);
      }

      splits.add(
        Split(
          metres: metres,
          movingTime: moving - before,
          averageBpm: mean(rates)?.round(),
          strokeRate: mean(strokeRates),
          watts: mean(watts)?.round(),
        ),
      );
    }
    before = moving;
    if (last) {
      return splits;
    }
  }
}

int? _gain(List<_Point> points, num threshold) {
  final altitudes = [
    for (final p in points)
      if (p.fix.altitudeCm case final cm?) cm / 100,
  ];
  if (altitudes.isEmpty) {
    return null;
  }
  var reference = altitudes.first;
  var gain = 0.0;
  for (final altitude in altitudes.skip(1)) {
    if (altitude > reference + threshold) {
      gain += altitude - reference;
      reference = altitude;
    } else if (altitude < reference - threshold) {
      reference = altitude;
    }
  }
  return gain.round();
}

/// How long a stretch of the chart is: about a hundred over the distance,
/// none shorter than 50 m.
double _binMetres(List<_Progress> points) => max(50, points.last.metres / 100);

/// The pace over the distance: seconds [per] metres, or km/h where [per] is
/// null.
List<ChartPoint> _chart(List<_Progress> points, {required int? per}) {
  if (points.length < 2 || points.last.metres == 0) {
    return const [];
  }
  final bin = _binMetres(points);
  final chart = <ChartPoint>[];
  var from = 0.0;
  var before = points.first.moving;
  while (from < points.last.metres) {
    final to = min(from + bin, points.last.metres);
    final moving = _movingAt(points, to);
    final seconds = (moving - before).inMilliseconds / 1000;
    final metres = to - from;
    if (seconds > 0 && metres > 0) {
      chart.add((
        x: to,
        value: per != null ? seconds / metres * per : metres / seconds * 3.6,
      ));
    }
    from = to;
    before = moving;
  }
  return chart;
}

List<ChartPoint> _elevation(List<_Point> points) => [
  for (final p in points)
    if (p.fix.altitudeCm case final cm?) (x: p.metres, value: cm / 100),
];
