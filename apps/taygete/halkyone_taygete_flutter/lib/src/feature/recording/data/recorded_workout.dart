import 'dart:math';

import 'package:halkyone_taygete_flutter/src/feature/recording/model/recording.dart';
import 'package:halkyone_taygete_flutter/src/feature/workout/model/series_chunk.dart';
import 'package:halkyone_taygete_flutter/src/feature/workout/model/workout.dart';

/// The least accurate fix that counts for distance (ADR 0030, D20), as
/// OpenTracks' default; adjustable once Taygete has settings.
const maxAccuracyCm = 2000;

/// [recording] as the workout it saves (D14) and its series: every sample
/// kept (D16, D20), the distance through the fixes precise enough and never
/// across a pause, the moving time without the pauses. One cut off ends at
/// its last sample (D18). A plan's steps are its laps (D43).
(WorkoutContent, List<SeriesChunk>) recordedWorkout(Recording recording) {
  final endedAt = recording.endedAt ?? recording.lastSampleAt;
  return (
    WorkoutContent(
      activity: recording.activity,
      startedAt: recording.startedAt,
      endedAt: endedAt,
      distanceMetres: distanceOf(recording),
      movingTime: movingTimeOf(recording, endedAt),
      plan: _planOf(recording, endedAt),
    ),
    seriesOf(recording),
  );
}

/// [recording]'s plan as it ran until [endedAt]: a lap from each step's
/// start to the next's, the plan's end or the recording's, its moving time
/// and distance counted as the workout's are.
WorkoutPlan? _planOf(Recording recording, DateTime endedAt) {
  final plan = recording.plan;
  if (plan == null) {
    return null;
  }
  final run = plan.run;
  final marks = recording.planSteps;
  final measured = distanceOf(recording) != null;
  final laps = <WorkoutLap>[];
  for (final (i, mark) in marks.indexed) {
    final index = mark.index;
    if (index == null || index >= run.length) {
      continue;
    }
    final next = i + 1 < marks.length ? marks[i + 1].time : endedAt;
    final end = next.isAfter(endedAt) ? endedAt : next;
    if (!end.isAfter(mark.time)) {
      continue;
    }
    final (before, after) = (
      recordingUntil(recording, mark.time),
      recordingUntil(recording, end),
    );
    laps.add(
      WorkoutLap(
        step: run[index].step,
        round: run[index].round,
        rounds: run[index].rounds,
        startedAt: mark.time,
        endedAt: end,
        movingTime: movingTimeOf(after, end) - movingTimeOf(before, mark.time),
        metres: measured
            ? (distanceOf(after) ?? 0) - (distanceOf(before) ?? 0)
            : null,
      ),
    );
  }
  return WorkoutPlan(
    name: plan.name,
    laps: laps,
    maxHeartRate: recording.planMaxHeartRate,
  );
}

/// [recording] as it stood at [time]: its fixes, heart rates, frames and
/// pauses until then.
Recording recordingUntil(Recording recording, DateTime time) => Recording(
  activity: recording.activity,
  startedAt: recording.startedAt,
  fixes: [
    for (final fix in recording.fixes)
      if (!fix.time.isAfter(time)) fix,
  ],
  heartRates: [
    for (final rate in recording.heartRates)
      if (!rate.time.isAfter(time)) rate,
  ],
  pauses: [
    for (final mark in recording.pauses)
      if (!mark.time.isAfter(time)) mark,
  ],
  rowing: [
    for (final sample in recording.rowing)
      if (!sample.time.isAfter(time)) sample,
  ],
  wheel: [
    for (final reading in recording.wheel)
      if (!reading.time.isAfter(time)) reading,
  ],
  wheelMm: recording.wheelMm,
);

/// How far it went in metres: on the rower, the metres it counted while
/// moving (D28); on a bike whose wheel GPS fell short of (D49), the wheel's;
/// else the track's length, null without fixes, from fix to fix while it
/// moves, the imprecise ones left out, starting afresh after each pause.
int? distanceOf(Recording recording) {
  if (recording.rowing.isNotEmpty) {
    return rowedMetresOf(recording);
  }
  final gps = _metres(recording);
  final wheel = wheelMetresOf(recording);
  if (usesWheel(gps, wheel)) {
    return wheel!.round();
  }
  return gps?.round();
}

/// The wheel's share GPS must reach for its track to give the distance
/// (D49): below it, GPS couldn't (a turbo trainer, a tunnel).
const _wheelShare = 0.9;

/// Whether the distance is the wheel's [wheel] metres rather than GPS's
/// [gps].
bool usesWheel(double? gps, double? wheel) =>
    wheel != null && wheel > 0 && (gps == null || gps < wheel * _wheelShare);

/// Whether [recording]'s distance is its wheel's (D49).
bool rodeByWheel(Recording recording) =>
    recording.rowing.isEmpty &&
    usesWheel(_metres(recording), wheelMetresOf(recording));

/// The metres the wheel turned while not paused (D49), by its
/// circumference; null without either.
double? wheelMetresOf(Recording recording) {
  final mm = recording.wheelMm;
  final revolutions = _wheelTurns(recording);
  if (mm == null || revolutions == null) {
    return null;
  }
  return revolutions * mm / 1000;
}

/// The wheel's revolutions while not paused: each reading's growth over
/// the one before, those taken while paused left out; null without any.
int? _wheelTurns(Recording recording) {
  if (recording.wheel.isEmpty) {
    return null;
  }
  final pauses = recording.pauses;
  var next = 0;
  var paused = false;
  int? before;
  var turns = 0;
  for (final reading in recording.wheel) {
    while (next < pauses.length && !pauses[next].time.isAfter(reading.time)) {
      paused = pauses[next++].paused;
    }
    if (before != null && !paused && reading.value > before) {
      turns += reading.value - before;
    }
    before = reading.value;
  }
  return turns;
}

/// The wheel's circumference, in millimetres, [recording] measured by GPS
/// (D49): its track's length over the wheel's revolutions, where GPS
/// covered the ride's moving time (`_gpsCovered`; a tunnel's straight line
/// would read as another wheel), it went 2 km at least and they make a
/// wheel (1 to 3 m, as one typed may be); else null. Held to time, not to
/// the wheel taken: a smaller wheel's ride falls short of it.
int? measuredWheelMm(Recording recording) {
  final gps = _metres(recording);
  final turns = _wheelTurns(recording);
  if (gps == null ||
      turns == null ||
      turns == 0 ||
      gps < 2000 ||
      !_gpsCovered(recording)) {
    return null;
  }
  final mm = (gps * 1000 / turns).round();
  return mm >= 1000 && mm <= 3000 ? mm : null;
}

/// The longest GPS may go without a precise fix while moving, its track
/// still the way it went.
const _longestGap = Duration(seconds: 30);

/// The share of the moving time GPS must cover for its track to measure
/// the wheel.
const _coveredShare = 0.95;

/// Whether precise fixes followed [recording] for [_coveredShare] of its
/// moving time, from its first wheel reading to its last: the time between
/// two fixes counts where it is at most [_longestGap] and no pause falls
/// between them.
bool _gpsCovered(Recording recording) {
  final wheel = recording.wheel;
  if (wheel.length < 2) {
    return false;
  }
  final from = wheel.first.time;
  final to = wheel.last.time;
  final pauses = recording.pauses;
  var next = 0;
  var paused = false;
  Fix? last;
  var covered = Duration.zero;
  for (final fix in recording.fixes) {
    if (fix.time.isBefore(from) || fix.time.isAfter(to)) {
      continue;
    }
    while (next < pauses.length && !pauses[next].time.isAfter(fix.time)) {
      paused = pauses[next++].paused;
      last = null;
    }
    if (paused || fix.accuracyCm > maxAccuracyCm) {
      continue;
    }
    if (last != null) {
      final gap = fix.time.difference(last.time);
      if (gap <= _longestGap) {
        covered += gap;
      }
    }
    last = fix;
  }
  final moving = _movingBetween(recording, from, to);
  return moving > Duration.zero &&
      covered.inMilliseconds >= moving.inMilliseconds * _coveredShare;
}

/// How long [recording] moved between [from] and [to], its pauses left out.
Duration _movingBetween(Recording recording, DateTime from, DateTime to) {
  DateTime clamp(DateTime time) =>
      time.isBefore(from) ? from : (time.isAfter(to) ? to : time);
  var moving = to.difference(from);
  DateTime? pausedAt;
  for (final mark in recording.pauses) {
    if (mark.paused) {
      pausedAt ??= clamp(mark.time);
    } else if (pausedAt != null) {
      moving -= clamp(mark.time).difference(pausedAt);
      pausedAt = null;
    }
  }
  if (pausedAt != null) {
    moving -= to.difference(pausedAt);
  }
  return moving;
}

/// The metres the rower counted while not paused: each frame's growth over
/// the one before, those taken while paused left out.
int rowedMetresOf(Recording recording) {
  final pauses = recording.pauses;
  var next = 0;
  var paused = false;
  int? before;
  var metres = 0;
  for (final sample in recording.rowing) {
    while (next < pauses.length && !pauses[next].time.isAfter(sample.time)) {
      paused = pauses[next++].paused;
    }
    final now = sample.metres;
    if (now == null) {
      continue;
    }
    if (before != null && !paused && now > before) {
      metres += now - before;
    }
    before = now;
  }
  return metres;
}

double? _metres(Recording recording) {
  if (recording.fixes.isEmpty) {
    return null;
  }
  final pauses = recording.pauses;
  var next = 0;
  var paused = false;
  Fix? last;
  var metres = 0.0;
  for (final fix in recording.fixes) {
    while (next < pauses.length && !pauses[next].time.isAfter(fix.time)) {
      paused = pauses[next].paused;
      next++;
      last = null;
    }
    if (paused || fix.accuracyCm > maxAccuracyCm) {
      continue;
    }
    if (last != null) {
      metres += metresBetween(last, fix);
    }
    last = fix;
  }
  return metres;
}

/// How far [recording] went over its last [window] up to [now], and how
/// long that took from its first fix there to its last: the pace now.
(double metres, Duration time)? recentOf(
  Recording recording,
  DateTime now, {
  Duration window = const Duration(seconds: 30),
}) {
  final from = now.subtract(window);
  final fixes = [
    for (final fix in recording.fixes)
      if (!fix.time.isBefore(from) && fix.accuracyCm <= maxAccuracyCm) fix,
  ];
  if (fixes.length < 2) {
    return null;
  }
  final metres = _metres(
    Recording(
      activity: recording.activity,
      startedAt: recording.startedAt,
      fixes: fixes,
      pauses: recording.pauses,
    ),
  )!;
  return (metres, fixes.last.time.difference(fixes.first.time));
}

/// How long it moved: from start to [endedAt], each pause's time left out, one
/// still open at the end running to it.
Duration movingTimeOf(Recording recording, DateTime endedAt) {
  var moving = endedAt.difference(recording.startedAt);
  DateTime? pausedAt;
  for (final mark in recording.pauses) {
    if (mark.paused) {
      pausedAt ??= mark.time;
    } else if (pausedAt != null) {
      moving -= mark.time.difference(pausedAt);
      pausedAt = null;
    }
  }
  if (pausedAt != null) {
    moving -= endedAt.difference(pausedAt);
  }
  return moving;
}

/// The great-circle distance between two fixes (haversine), on the mean
/// earth radius.
double metresBetween(Fix a, Fix b) {
  const radius = 6371008.8;
  const perUnit = pi / 180 / 1e7;
  final (lat1, lat2) = (a.latE7 * perUnit, b.latE7 * perUnit);
  final dLat = lat2 - lat1;
  final dLon = (b.lonE7 - a.lonE7) * perUnit;
  final h =
      pow(sin(dLat / 2), 2) + cos(lat1) * cos(lat2) * pow(sin(dLon / 2), 2);
  return 2 * radius * asin(sqrt(h));
}

/// Every sample as its series' chunks, a kind without samples left out;
/// a session brought in from Health Connect is saved so too (D31).
List<SeriesChunk> seriesOf(Recording recording) {
  final start = recording.startedAt;
  List<int> times(Iterable<DateTime> of) => [
    for (final time in of) time.difference(start).inMilliseconds,
  ];
  int flag(bool value) => value ? 1 : 0;
  final fixes = recording.fixes;
  final rates = recording.heartRates;
  final pauses = recording.pauses;
  final rowing = recording.rowing;
  final pressures = recording.pressures;
  List<SeriesChunk> readings(
    SeriesKind kind,
    String column,
    List<Reading> readings,
  ) => chunksOf(
    kind,
    start: start,
    times: times(readings.map((reading) => reading.time)),
    columns: {
      column: [for (final reading in readings) reading.value],
    },
  );
  return [
    ...chunksOf(
      SeriesKind.position,
      start: start,
      times: times(fixes.map((fix) => fix.time)),
      columns: {
        'lat': [for (final fix in fixes) fix.latE7],
        'lon': [for (final fix in fixes) fix.lonE7],
        'alt': [for (final fix in fixes) fix.altitudeCm],
        'acc': [for (final fix in fixes) fix.accuracyCm],
      },
    ),
    ...chunksOf(
      SeriesKind.heartRate,
      start: start,
      times: times(rates.map((rate) => rate.time)),
      columns: {
        'bpm': [for (final rate in rates) rate.bpm],
      },
    ),
    ...chunksOf(
      SeriesKind.rowing,
      start: start,
      times: times(rowing.map((sample) => sample.time)),
      columns: {
        'rate2': [
          for (final sample in rowing)
            if (sample.strokeRate case final rate?)
              (rate * 2).round()
            else
              null,
        ],
        'strokes': [for (final sample in rowing) sample.strokes],
        'metres': [for (final sample in rowing) sample.metres],
        'watts': [for (final sample in rowing) sample.watts],
      },
    ),
    ...switch (cadenceOf(recording)) {
      final cadence => chunksOf(
        SeriesKind.cadence,
        start: start,
        times: times(cadence.map((sample) => sample.time)),
        columns: {
          'spm': [for (final sample in cadence) sample.spm],
        },
      ),
    },
    ...chunksOf(
      SeriesKind.pressure,
      start: start,
      times: times(pressures.map((pressure) => pressure.time)),
      columns: {
        'dpa': [for (final pressure in pressures) pressure.decipascals],
      },
    ),
    ...chunksOf(
      SeriesKind.wheel,
      start: start,
      times: times(recording.wheel.map((reading) => reading.time)),
      columns: {
        'revs': [for (final reading in recording.wheel) reading.value],
        // The same for each: a column delta-coded costs next to nothing.
        'mm': [for (final _ in recording.wheel) recording.wheelMm],
      },
    ),
    ...readings(SeriesKind.pedalling, 'rpm', recording.pedalling),
    ...readings(SeriesKind.power, 'watts', recording.power),
    ...chunksOf(
      SeriesKind.pauses,
      start: start,
      times: times(pauses.map((mark) => mark.time)),
      columns: {
        'paused': [for (final mark in pauses) flag(mark.paused)],
        'auto': [for (final mark in pauses) flag(mark.auto)],
      },
    ),
  ];
}

/// How often [cadenceOf] samples the steps.
const cadenceWindow = Duration(seconds: 10);

/// [recording]'s steps as a cadence (D48): from its start, each
/// [cadenceWindow] that ends at or before its last step and isn't paused
/// at either end, the steps in it a minute, timed at its end.
List<({DateTime time, int spm})> cadenceOf(Recording recording) {
  final steps = recording.steps;
  if (steps.isEmpty) {
    return const [];
  }
  final pauses = recording.pauses;
  bool pausedAt(DateTime time) {
    var paused = false;
    for (final mark in pauses) {
      if (mark.time.isAfter(time)) {
        break;
      }
      paused = mark.paused;
    }
    return paused;
  }

  final perMinute =
      const Duration(minutes: 1).inMilliseconds / cadenceWindow.inMilliseconds;
  final samples = <({DateTime time, int spm})>[];
  var next = 0;
  for (
    var from = recording.startedAt;
    !from.add(cadenceWindow).isAfter(steps.last.add(cadenceWindow ~/ 2));
    from = from.add(cadenceWindow)
  ) {
    final to = from.add(cadenceWindow);
    var count = 0;
    while (next < steps.length && steps[next].isBefore(to)) {
      if (!steps[next].isBefore(from)) {
        count++;
      }
      next++;
    }
    // A window touching a pause holds a part of a minute's steps only.
    final touchesPause = pauses.any(
      (mark) => mark.time.isAfter(from) && mark.time.isBefore(to),
    );
    if (pausedAt(from) ||
        pausedAt(to.subtract(const Duration(milliseconds: 1))) ||
        touchesPause) {
      continue;
    }
    samples.add((time: to, spm: (count * perMinute).round()));
  }
  return samples;
}
