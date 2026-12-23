import 'package:halkyone_taygete_flutter/src/feature/route/model/route.dart';
import 'package:latlong2/latlong.dart';

/// Why the instance planned no route (ADR 0030, D44).
enum RoutingRefusal() {
  /// The instance plans none: no BRouter beside it.
  off,

  /// Too many waypoints, or one outside the world.
  invalid,

  /// More plans a minute than the instance allows.
  tooOften,

  /// No way between the waypoints: one off the map's ways, or outside the
  /// region the instance's BRouter covers.
  noRoute,

  /// The instance, or its BRouter, can't be reached now.
  unreachable,
}

/// The instance refused to plan, or couldn't.
final class const RoutingRefused(final RoutingRefusal reason)
    implements Exception;

/// Plans a route through the instance's BRouter (D11, D44).
abstract interface class RoutingGateway() {
  /// Whether the instance plans routes; false where it can't be asked.
  Future<bool> offered();

  /// The way through [waypoints] for [profile]; [RoutingRefused] where there
  /// is none.
  Future<RouteGeometry> plan(List<LatLng> waypoints, RouteProfile profile);
}

/// BRouter's voice hint [command] as a turn: 1 straight on, 2 left, 3
/// slightly, 4 sharply left, 5 right, 6 slightly, 7 sharply right, 8 and 9
/// keep left and right, 10 and 11 U-turns left and right, 12 off route, 13
/// a roundabout, 14 one turning left, 15 a U-turn, 16 a beeline, 17 and 18
/// exits left and right.
TurnKind? turnKindOf(int command) => switch (command) {
  1 => TurnKind.straight,
  2 => TurnKind.left,
  3 => TurnKind.slightLeft,
  4 => TurnKind.sharpLeft,
  5 => TurnKind.right,
  6 => TurnKind.slightRight,
  7 => TurnKind.sharpRight,
  8 => TurnKind.keepLeft,
  9 => TurnKind.keepRight,
  10 => TurnKind.uTurnLeft,
  11 => TurnKind.uTurnRight,
  12 => TurnKind.offRoute,
  13 => TurnKind.roundabout,
  14 => TurnKind.roundaboutLeft,
  15 => TurnKind.uTurn,
  16 => TurnKind.beeline,
  17 => TurnKind.exitLeft,
  18 => TurnKind.exitRight,
  _ => null,
};
