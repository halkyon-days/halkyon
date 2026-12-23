import 'package:equatable/equatable.dart';
import 'package:halkyone_taygete_flutter/src/feature/plan/model/plan.dart';
import 'package:halkyone_taygete_flutter/src/feature/recording/model/recording.dart';
import 'package:halkyone_taygete_flutter/src/feature/route/model/route.dart';
import 'package:halkyone_taygete_flutter/src/feature/workout/model/workout.dart';
import 'package:latlong2/latlong.dart';

/// Where a recording's plan stands (D42): the step running, which of how
/// many, what is left of it, and the next; no step once the plan is done.
final class const LivePlan({
  required final String name,

  /// The step running, its index in the plan's run; null once done.
  final RunStep? step,
  final int index = 0,
  required final int count,

  /// What is left of a timed step, of a measured one; neither for a step
  /// ending with a lap tap.
  final Duration? timeLeft,
  final int? metresLeft,

  /// The step after this one; null for the last.
  final RunStep? next,
}) with Equatable {
  bool get done => step == null;

  @override
  List<Object?> get props => [
    name,
    step,
    index,
    count,
    timeLeft,
    metresLeft,
    next,
  ];
}

/// Where following a recording's route stands (D45): the next turn and how
/// far it is as the crow flies (to 10 m), the way back while off the route,
/// and whether its end was reached.
final class const LiveRoute({
  required final RouteContent route,

  /// The turn to come; null before the recorder placed the person on the
  /// route, and past its last turn.
  final TurnHint? next,
  final int? metresToNext,

  /// While off the route: how far its nearest point is, and its bearing,
  /// in degrees from north.
  final int? offMetres,
  final int? offBearing,
  final bool arrived = false,
}) with Equatable {
  bool get off => offMetres != null;

  @override
  List<Object?> get props => [
    route,
    next,
    metresToNext,
    offMetres,
    offBearing,
    arrived,
  ];
}

/// What the recording screen shows of a recording under way (ADR 0030, D21).
final class const LiveRecording({
  required final Activity activity,

  /// How long it moved so far, its pauses left out (D16).
  required final Duration movingTime,

  /// How far it went so far; null for an activity without GPS or rower.
  required final int? distanceMetres,

  /// How long a kilometre takes at the pace of the last half minute; null
  /// while paused, or without fixes enough.
  final Duration? pace,

  /// The speed of the last half minute, in km/h.
  final double? kmh,

  /// How far off the last fix may be, in whole metres; null before one.
  final int? accuracyMetres,

  /// Whether it waits for a fix precise enough (D20) to count distance.
  final bool waitingForGps = false,

  /// Whether no fix at all came for a minute, from Start or since the last
  /// (D65): location off, or allowed only approximately.
  final bool gpsSilent = false,

  /// Whether it is paused now, and whether Taygete paused it by itself.
  final bool paused = false,
  final bool autoPaused = false,

  /// The strap's state; null where it records without one (D27).
  final LinkState? strap,

  /// The Loop's state; null where it records without one (D41).
  final LinkState? loop,

  /// The heart's rate now, from a connected strap's or Loop's last few
  /// seconds.
  final int? bpm,

  /// The rower's state; null where it records without one (D28).
  final LinkState? rower,

  /// On the rower: how long 500 m take at the pace of the last half minute,
  /// and the stroke rate and watts of its last few seconds.
  final Duration? split,
  final double? strokeRate,
  final int? watts,

  /// On a bike with its sensors (D49): whether it has one, and the crank's
  /// cadence of its last few seconds; its watts are [watts].
  final bool bikeSensors = false,
  final int? cadence,

  /// The plan it runs; null without one (D42).
  final LivePlan? plan,

  /// The route it follows; null without one (D45).
  final LiveRoute? route,

  /// The fixes precise enough to count (D20), for the map, and the heading
  /// of the last few metres, in degrees from north; null before it moved.
  final List<LatLng> track = const [],
  final double? heading,
}) with Equatable {
  @override
  List<Object?> get props => [
    activity,
    movingTime,
    distanceMetres,
    pace,
    kmh,
    accuracyMetres,
    waitingForGps,
    gpsSilent,
    paused,
    autoPaused,
    strap,
    loop,
    bpm,
    rower,
    split,
    strokeRate,
    watts,
    bikeSensors,
    cadence,
    plan,
    route,
    track,
    heading,
  ];
}
