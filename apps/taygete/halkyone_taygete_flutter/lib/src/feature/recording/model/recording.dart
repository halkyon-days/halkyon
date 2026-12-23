import 'package:equatable/equatable.dart';
import 'package:halkyone_taygete_flutter/src/feature/plan/model/plan.dart';
import 'package:halkyone_taygete_flutter/src/feature/route/model/route.dart';
import 'package:halkyone_taygete_flutter/src/feature/workout/model/workout.dart';

/// A position the phone delivered (ADR 0030, D20: every one, with its
/// accuracy), in the units of the position series.
final class const Fix({
  required final DateTime time,

  /// Where, in 1e-7 degrees.
  required final int latE7,
  required final int lonE7,

  /// How far off it may be, in centimetres, as the phone reported it.
  required final int accuracyCm,

  /// How high, in centimetres; null where the fix had none.
  final int? altitudeCm,
}) with Equatable {
  @override
  List<Object?> get props => [time, latE7, lonE7, accuracyCm, altitudeCm];
}

/// The heart's rate at [time].
final class const HeartRate({
  required final DateTime time,
  required final int bpm,
}) with Equatable {
  @override
  List<Object?> get props => [time, bpm];
}

/// The air's pressure at [time], in tenths of a pascal, from the phone's
/// barometer (D49): averaged over the few seconds before it.
final class const Pressure({
  required final DateTime time,
  required final int decipascals,
}) with Equatable {
  @override
  List<Object?> get props => [time, decipascals];
}

/// A reading of one of the bike's sensors at [time] (D49): the wheel's
/// revolutions since its first frame, the crank's turns a minute, or the
/// power meter's watts.
final class const Reading({
  required final DateTime time,
  required final int value,
}) with Equatable {
  @override
  List<Object?> get props => [time, value];
}

/// A frame of the rower's (D28): its stroke rate, and its strokes and metres
/// since the recording's first frame; each null where the frame lacks it.
final class const RowingSample({
  required final DateTime time,

  /// Strokes a minute, in halves.
  final double? strokeRate,
  final int? strokes,
  final int? metres,
  final int? watts,
}) with Equatable {
  @override
  List<Object?> get props => [time, strokeRate, strokes, metres, watts];
}

/// Where the strap, the rower or the Loop stands (D27, D28, D41), as the
/// recorder sees it.
enum LinkState() {
  /// Asked for, not answering yet: at the start, and out of reach.
  connecting,

  /// Sending.
  connected,

  /// Gone, the recorder asking for it again by itself.
  lost,
}

/// The strap's or the rower's state from [time] on.
final class const LinkMark({
  required final DateTime time,
  required final LinkState state,
}) with Equatable {
  @override
  List<Object?> get props => [time, state];
}

/// Paused, or going on again (D16), by the person or by Taygete itself.
final class const PauseMark({
  required final DateTime time,

  /// Whether it paused here; false: it went on.
  final bool paused = true,

  /// Whether Taygete did it by itself (auto-pause).
  final bool auto = false,
}) with Equatable {
  @override
  List<Object?> get props => [time, paused, auto];
}

/// A step of the recording's plan starting at [time] (D42): [index] in the
/// plan's run ([PlanContent.run]); null where the plan was done.
final class const StepMark({
  required final DateTime time,
  final int? index,
}) with Equatable {
  @override
  List<Object?> get props => [time, index];
}

/// What following a route gave (D45), as the recorder tells it.
enum GuideKind() {
  /// The turn to come is the route's hint [GuideMark.index] now; none where
  /// the index is past its last.
  next,

  /// Hint [GuideMark.index] was told, ahead.
  turn,

  /// Off the route, [GuideMark.metres] from its nearest point, which lies
  /// [GuideMark.bearing] degrees from north.
  off,

  /// Back on it.
  on,

  /// At its end.
  arrived,
}

/// A mark of following the route at [time].
final class const GuideMark({
  required final DateTime time,
  required final GuideKind kind,
  final int index = 0,
  final int metres = 0,
  final int bearing = 0,
}) with Equatable {
  @override
  List<Object?> get props => [time, kind, index, metres, bearing];
}

/// A recording as its file holds it (D18): what the recorder took, in the
/// order it took it, finished or cut off.
final class const Recording({
  required final Activity activity,

  /// When it started, in UTC.
  required final DateTime startedAt,
  final List<Fix> fixes = const [],
  final List<HeartRate> heartRates = const [],

  /// Each step the step detector counted (D16).
  final List<DateTime> steps = const [],
  final List<PauseMark> pauses = const [],

  /// The barometer's readings, where the phone has one (D49).
  final List<Pressure> pressures = const [],

  /// The strap's states, where it was recorded with one (D27).
  final List<LinkMark> straps = const [],

  /// The Loop's states, where its heart rate was read (D41).
  final List<LinkMark> loops = const [],

  /// The rower's frames and states (D28).
  final List<RowingSample> rowing = const [],
  final List<LinkMark> rowers = const [],

  /// The bike's sensors' readings and states (D49): the wheel's
  /// revolutions, the crank's cadence and the watts; the speed and cadence
  /// sensor's and the power meter's states.
  final List<Reading> wheel = const [],
  final List<Reading> pedalling = const [],
  final List<Reading> power = const [],
  final List<LinkMark> speedSensors = const [],
  final List<LinkMark> powerMeters = const [],

  /// The wheel's circumference in millimetres the recording started with,
  /// where it read a speed sensor (D49).
  final int? wheelMm,

  /// The interval plan it ran, where it ran one, its steps' starts, and
  /// the highest heart rate its zones were worked out from (D42).
  final PlanContent? plan,
  final List<StepMark> planSteps = const [],
  final int? planMaxHeartRate,

  /// The route it followed, where it followed one, and what following it
  /// gave (D45).
  final RouteContent? route,
  final List<GuideMark> guidance = const [],

  /// When the person stopped it; null for one cut off (D18).
  final DateTime? endedAt,
}) with Equatable {
  /// Whether the person stopped it, rather than it being cut off.
  bool get finished => endedAt != null;

  /// When its last sample was taken, or it started where it has none: where
  /// an unfinished one is saved up to (D18).
  DateTime get lastSampleAt => [
    startedAt,
    for (final fix in fixes) fix.time,
    for (final rate in heartRates) rate.time,
    ...steps,
    for (final mark in pauses) mark.time,
    for (final sample in rowing) sample.time,
    for (final pressure in pressures) pressure.time,
    for (final reading in [...wheel, ...pedalling, ...power]) reading.time,
  ].reduce((a, b) => b.isAfter(a) ? b : a);

  @override
  List<Object?> get props => [
    activity,
    startedAt,
    fixes,
    heartRates,
    steps,
    pauses,
    pressures,
    straps,
    loops,
    rowing,
    rowers,
    wheel,
    pedalling,
    power,
    speedSensors,
    powerMeters,
    wheelMm,
    plan,
    planSteps,
    planMaxHeartRate,
    route,
    guidance,
    endedAt,
  ];
}
