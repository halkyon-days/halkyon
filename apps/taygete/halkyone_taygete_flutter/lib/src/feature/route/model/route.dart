import 'package:equatable/equatable.dart';
import 'package:halkyone_taygete_flutter/src/feature/workout/model/workout.dart';
import 'package:latlong2/latlong.dart';

/// What a route is planned for (ADR 0030, D44): the instance's BRouter
/// profile each names.
enum RouteProfile() {
  /// Taygete's own: paths, parks and quiet roads first, any surface.
  run,
  hike,
  roadBike,
  trekkingBike,
  gravel,
  mtb;

  /// The profile a route for [activity] is planned with unless the person
  /// picks another.
  static RouteProfile of(Activity? activity) => switch (activity) {
    Activity.hiking => hike,
    Activity.cycling => trekkingBike,
    _ => run,
  };
}

/// What a turn is, as BRouter tells it (its voice hints, D45).
enum TurnKind() {
  straight,
  left,
  slightLeft,
  sharpLeft,
  right,
  slightRight,
  sharpRight,
  keepLeft,
  keepRight,
  uTurnLeft,
  uTurnRight,
  uTurn,
  roundabout,
  roundaboutLeft,
  exitLeft,
  exitRight,
  offRoute,
  beeline,
}

/// A turn at the route's point [index]: what it is, the roundabout's exit
/// (0 for none), how far it is to the next one and the angle turned.
final class const TurnHint({
  required final int index,
  required final TurnKind kind,
  final int exit = 0,
  required final int metres,
  final int angle = 0,
}) with Equatable {
  @override
  List<Object?> get props => [index, kind, exit, metres, angle];
}

/// A stretch of the route on one surface and one kind of way, as
/// OpenStreetMap tags them (`surface`, `highway`); null where untagged.
final class const RouteStretch({
  required final int metres,
  final String? surface,
  final String? highway,
}) with Equatable {
  @override
  List<Object?> get props => [metres, surface, highway];
}

/// The way BRouter planned through a route's waypoints: its points and
/// their elevations (as many, empty where it had none), its distance, climb
/// and descent, its turns and its stretches.
final class const RouteGeometry({
  required final List<LatLng> points,
  final List<double> elevations = const [],
  required final int distanceMetres,
  final int ascentMetres = 0,
  final int descentMetres = 0,
  final List<TurnHint> hints = const [],
  final List<RouteStretch> stretches = const [],
}) with Equatable {
  @override
  List<Object?> get props => [
    points,
    elevations,
    distanceMetres,
    ascentMetres,
    descentMetres,
    hints,
    stretches,
  ];
}

/// A route as the person keeps it (D44): its name, what it is for, the
/// profile it is planned with, the waypoints tapped and the way planned
/// through them ([planned] null until two waypoints are).
final class const RouteContent({
  required final String name,
  final Activity? activity,
  required final RouteProfile profile,
  required final List<LatLng> waypoints,
  final RouteGeometry? planned,
}) with Equatable {
  @override
  List<Object?> get props => [name, activity, profile, waypoints, planned];
}

/// A route as the person's devices keep it: its id and what it is, or
/// [content] null where it doesn't open here: shown as locked, never half.
final class const StoredRoute(final String id, final RouteContent? content)
    with Equatable {
  @override
  List<Object?> get props => [id, content];
}
