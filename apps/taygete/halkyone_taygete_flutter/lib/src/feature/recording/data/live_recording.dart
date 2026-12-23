import 'package:halkyone_taygete_flutter/src/feature/plan/model/plan.dart';
import 'package:halkyone_taygete_flutter/src/feature/recording/data/recorded_workout.dart';
import 'package:halkyone_taygete_flutter/src/feature/recording/model/live_recording.dart';
import 'package:halkyone_taygete_flutter/src/feature/recording/model/recording.dart';
import 'package:halkyone_taygete_flutter/src/feature/workout/model/workout.dart';
import 'package:latlong2/latlong.dart';

/// Whether [activity] is recorded with GPS: all but what is done indoors.
bool usesGps(Activity activity) =>
    activity != Activity.indoorRowing && activity != Activity.indoorCycling;

/// How old a heart rate, a stroke rate or watts may be and still show: a
/// strap and a rower send about once a second.
const freshHeartRate = Duration(seconds: 5);

/// How long without any fix before the screen asks whether location is on
/// and precise (D65): a phone finds its first fix outdoors within seconds to
/// half a minute.
const gpsSilentAfter = Duration(minutes: 1);

/// The split per 500 m over the rower's last [window] up to [now], from its
/// metres; null without metres enough.
Duration? _splitOf(
  Recording recording,
  DateTime now, {
  Duration window = const Duration(seconds: 30),
}) {
  final from = now.subtract(window);
  final recent = [
    for (final sample in recording.rowing)
      if (!sample.time.isBefore(from) && sample.metres != null) sample,
  ];
  if (recent.length < 2) {
    return null;
  }
  final metres = recent.last.metres! - recent.first.metres!;
  final time = recent.last.time.difference(recent.first.time);
  if (metres < 10 || time.inSeconds < 10) {
    return null;
  }
  return Duration(milliseconds: (time.inMilliseconds * 500 / metres).round());
}

/// How far the wheel went over the last 30 s up to [now] and how long that
/// took (D49), as [recentOf] has GPS's.
(double, Duration)? _wheelRecent(Recording recording, DateTime now) {
  final from = now.subtract(const Duration(seconds: 30));
  final recent = [
    for (final reading in recording.wheel)
      if (!reading.time.isBefore(from)) reading,
  ];
  if (recent.length < 2 || recording.wheelMm == null) {
    return null;
  }
  return (
    (recent.last.value - recent.first.value) * recording.wheelMm! / 1000,
    recent.last.time.difference(recent.first.time),
  );
}

/// What the recording screen shows of [recording] at [now] (ADR 0030, D21),
/// worked out as a saved workout's totals are (D16, D20).
LiveRecording liveOf(Recording recording, DateTime now) {
  final gps = usesGps(recording.activity);
  final last = recording.pauses.lastOrNull;
  final paused = last?.paused ?? false;
  final recent = paused
      ? null
      : rodeByWheel(recording)
      ? _wheelRecent(recording, now)
      : recentOf(recording, now);
  final (pace, kmh) = switch (recent) {
    (final metres, final time) when metres >= 10 && time.inSeconds >= 10 => (
      Duration(milliseconds: (time.inMilliseconds * 1000 / metres).round()),
      metres / time.inMilliseconds * 3600,
    ),
    _ => (null, null),
  };
  final lastFix = recording.fixes.lastOrNull;
  final strap = recording.straps.lastOrNull?.state;
  final loop = recording.loops.lastOrNull?.state;
  final rate = recording.heartRates.lastOrNull;
  final rows = recording.rowing.isNotEmpty || recording.rowers.isNotEmpty;
  final lastRowing = recording.rowing.lastOrNull;
  final rowingFresh =
      lastRowing != null && now.difference(lastRowing.time) <= freshHeartRate;
  int? fresh(List<Reading> readings) => switch (readings.lastOrNull) {
    final reading?
        when !paused && now.difference(reading.time) <= freshHeartRate =>
      reading.value,
    _ => null,
  };
  final track = [
    for (final fix in recording.fixes)
      if (fix.accuracyCm <= maxAccuracyCm)
        LatLng(fix.latE7 / 1e7, fix.lonE7 / 1e7),
  ];
  return LiveRecording(
    activity: recording.activity,
    movingTime: movingTimeOf(recording, now),
    distanceMetres: gps || rows || recording.speedSensors.isNotEmpty
        ? distanceOf(recording) ?? 0
        : null,
    pace: pace,
    kmh: kmh,
    accuracyMetres: switch (lastFix) {
      final fix? => (fix.accuracyCm / 100).round(),
      null => null,
    },
    waitingForGps:
        gps && !recording.fixes.any((fix) => fix.accuracyCm <= maxAccuracyCm),
    gpsSilent:
        gps &&
        now.difference(lastFix?.time ?? recording.startedAt) >= gpsSilentAfter,
    paused: paused,
    autoPaused: paused && last!.auto,
    strap: strap,
    loop: loop,
    bpm:
        (strap == LinkState.connected || loop == LinkState.connected) &&
            rate != null &&
            now.difference(rate.time) <= freshHeartRate
        ? rate.bpm
        : null,
    rower: recording.rowers.lastOrNull?.state,
    split: paused ? null : _splitOf(recording, now),
    strokeRate: rowingFresh && !paused ? lastRowing.strokeRate : null,
    watts: rowingFresh && !paused ? lastRowing.watts : fresh(recording.power),
    bikeSensors:
        recording.speedSensors.isNotEmpty || recording.powerMeters.isNotEmpty,
    cadence: fresh(recording.pedalling),
    plan: _planOf(recording, now),
    route: _routeOf(recording, track.lastOrNull),
    track: track,
    heading: _headingOf(track),
  );
}

const _distance = Distance();

/// Where following [recording]'s route stands (D45), the person last at
/// [here]; null without a route or a way planned.
LiveRoute? _routeOf(Recording recording, LatLng? here) {
  final route = recording.route;
  final planned = route?.planned;
  if (route == null || planned == null) {
    return null;
  }
  GuideMark? last(Set<GuideKind> kinds) {
    for (final mark in recording.guidance.reversed) {
      if (kinds.contains(mark.kind)) {
        return mark;
      }
    }
    return null;
  }

  final next = switch (last({GuideKind.next})) {
    GuideMark(:final index) when index < planned.hints.length =>
      planned.hints[index],
    _ => null,
  };
  final off = switch (last({GuideKind.off, GuideKind.on})) {
    final mark? when mark.kind == GuideKind.off => mark,
    _ => null,
  };
  final turnAt = next == null
      ? null
      : planned.points.elementAtOrNull(next.index);
  return LiveRoute(
    route: route,
    next: next,
    metresToNext: here == null || turnAt == null
        ? null
        : (_distance(here, turnAt) / 10).round() * 10,
    offMetres: off?.metres,
    offBearing: off?.bearing,
    arrived: recording.guidance.any((mark) => mark.kind == GuideKind.arrived),
  );
}

/// The heading of [track]'s last stretch of 5 m or more, in degrees from
/// north; null where it has none.
double? _headingOf(List<LatLng> track) {
  final last = track.lastOrNull;
  if (last == null) {
    return null;
  }
  for (final point in track.reversed.skip(1)) {
    if (_distance(point, last) >= 5) {
      return (_distance.bearing(point, last) + 360) % 360;
    }
  }
  return null;
}

/// Where [recording]'s plan stands at [now] (D42), from its last step mark:
/// the moving time and the distance since, as the recorder counts them; null
/// without a plan, or before its first step.
LivePlan? _planOf(Recording recording, DateTime now) {
  final plan = recording.plan;
  final mark = recording.planSteps.lastOrNull;
  if (plan == null || mark == null) {
    return null;
  }
  final run = plan.run;
  final index = mark.index;
  if (index == null || index >= run.length) {
    return LivePlan(name: plan.name, index: run.length, count: run.length);
  }
  final step = run[index];
  final before = recordingUntil(recording, mark.time);
  return LivePlan(
    name: plan.name,
    step: step,
    index: index,
    count: run.length,
    timeLeft: switch (step.step.end) {
      EndAfterTime(:final time) => _atLeastZero(
        time - (movingTimeOf(recording, now) - movingTimeOf(before, mark.time)),
      ),
      _ => null,
    },
    metresLeft: switch (step.step.end) {
      EndAfterDistance(:final metres) =>
        (metres - ((distanceOf(recording) ?? 0) - (distanceOf(before) ?? 0)))
            .clamp(0, metres),
      _ => null,
    },
    next: index + 1 < run.length ? run[index + 1] : null,
  );
}

Duration _atLeastZero(Duration time) => time.isNegative ? Duration.zero : time;
