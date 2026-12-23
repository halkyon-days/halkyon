import 'package:equatable/equatable.dart';
import 'package:halkyone_taygete_flutter/src/feature/plan/model/plan.dart';
import 'package:halkyone_taygete_flutter/src/feature/strength/model/strength_done.dart';
import 'package:halkyone_taygete_flutter/src/feature/weather/model/workout_weather.dart';

/// What a workout was (ADR 0030, D17), each one of Health Connect's exercise
/// types. Stored by name, so one this app doesn't know is skipped and new ones
/// need no migration.
enum Activity() {
  running,
  walking,
  hiking,
  cycling,

  /// On a home trainer or an exercise bike (D66): no GPS, no route, what
  /// the person's sensors give.
  indoorCycling,
  indoorRowing,

  /// Strength training (ADR 0035): sets of exercises, in the app alone.
  strength,

  /// What Taygete has no activity of its own for: most of what the Loop
  /// detects by itself (ADR 0030, D39), which the person can name.
  other;

  /// Whether it is a ride, out of doors or in, with a bike's sensors and
  /// figures.
  bool get rides => this == cycling || this == indoorCycling;
}

/// The [WorkoutOrigin.app] of a workout the Polar Loop recorded (D39).
const loopApp = 'polar-loop';

/// Where a workout came from, where Taygete didn't record it (D31): the app
/// that wrote it to Health Connect, its package and its name where Android
/// let Taygete see it, and Health Connect's ID of the session; or the Polar
/// Loop ([loopApp]) and the band's reference of the session (D39).
final class const WorkoutOrigin({
  required final String app,
  final String? appName,
  required final String sessionId,
}) with Equatable {
  /// Whether it came from Health Connect, rather than from the Loop.
  bool get fromHealthConnect => app != loopApp;

  @override
  List<Object?> get props => [app, appName, sessionId];
}

/// A step of a plan as a workout ran it (D43): the step, which round of
/// how many, when it started and ended, how long it moved and how far it
/// went (null without a distance).
final class const WorkoutLap({
  required final PlanStep step,
  final int round = 1,
  final int rounds = 1,
  required final DateTime startedAt,
  required final DateTime endedAt,
  required final Duration movingTime,
  final int? metres,
}) with Equatable {
  @override
  List<Object?> get props => [
    step,
    round,
    rounds,
    startedAt,
    endedAt,
    movingTime,
    metres,
  ];
}

/// The interval plan a workout ran (D42, D43): its name, the highest heart
/// rate its zones were worked out from, and its steps as run, in order;
/// those it didn't reach left out.
final class const WorkoutPlan({
  required final String name,
  required final List<WorkoutLap> laps,
  final int? maxHeartRate,
}) with Equatable {
  @override
  List<Object?> get props => [name, laps, maxHeartRate];
}

/// What a workout is, as its sealed payload holds it (D14); its samples are
/// its series.
final class const WorkoutContent({
  /// What it was.
  required final Activity activity,

  /// When it started and ended, in UTC.
  required final DateTime startedAt,
  required final DateTime endedAt,

  /// What the person called it, and wrote about it.
  final String? name,
  final String? notes,

  /// How far it went, where it went anywhere.
  final int? distanceMetres,

  /// How long it moved, its pauses left out (D16).
  final Duration? movingTime,

  /// Where it came from; null for one Taygete recorded.
  final WorkoutOrigin? origin,

  /// The interval plan it ran; null without one.
  final WorkoutPlan? plan,

  /// The sets a strength workout did (ADR 0035, D3); null for any other.
  final WorkoutStrength? strength,

  /// The weather over it (ADR 0036); null until it is asked for, and for
  /// one without a track.
  final WorkoutWeather? weather,
}) with Equatable {
  /// As it is, with [weather] (null: without).
  WorkoutContent withWeather(WorkoutWeather? weather) => WorkoutContent(
    activity: activity,
    startedAt: startedAt,
    endedAt: endedAt,
    name: name,
    notes: notes,
    distanceMetres: distanceMetres,
    movingTime: movingTime,
    origin: origin,
    plan: plan,
    strength: strength,
    weather: weather,
  );

  /// As it is, named [name] with [notes] (each null or blank: none).
  WorkoutContent withText({String? name, String? notes, Activity? activity}) {
    String? text(String? value) =>
        value == null || value.trim().isEmpty ? null : value.trim();
    return WorkoutContent(
      activity: activity ?? this.activity,
      startedAt: startedAt,
      endedAt: endedAt,
      name: text(name),
      notes: text(notes),
      distanceMetres: distanceMetres,
      movingTime: movingTime,
      origin: origin,
      plan: plan,
      strength: strength,
      weather: weather,
    );
  }

  @override
  List<Object?> get props => [
    activity,
    startedAt,
    endedAt,
    name,
    notes,
    distanceMetres,
    movingTime,
    origin,
    plan,
    strength,
    weather,
  ];
}
