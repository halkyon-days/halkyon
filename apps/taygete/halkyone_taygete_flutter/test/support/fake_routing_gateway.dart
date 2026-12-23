import 'dart:async';

import 'package:halkyone_taygete_flutter/src/feature/route/data/routing_gateway.dart';
import 'package:halkyone_taygete_flutter/src/feature/route/model/route.dart';
import 'package:latlong2/latlong.dart';

/// [RoutingGateway] planning straight lines between the waypoints, 100 m of
/// climb a waypoint after the first; or refusing with [refusal], or holding
/// its answers until [release] where [held].
class FakeRoutingGateway({
  var bool isOffered = true,
  var RoutingRefusal? refusal,
  var bool held = false,
}) implements RoutingGateway {
  /// What was asked for, in order.
  final asked = <({List<LatLng> waypoints, RouteProfile profile})>[];

  final _held = <Completer<void>>[];

  /// Answers every plan held so far.
  void release() {
    for (final answer in _held) {
      answer.complete();
    }
    _held.clear();
  }

  @override
  Future<bool> offered() async => isOffered;

  @override
  Future<RouteGeometry> plan(
    List<LatLng> waypoints,
    RouteProfile profile,
  ) async {
    asked.add((waypoints: [...waypoints], profile: profile));
    final refused = refusal;
    if (held) {
      final answer = Completer<void>();
      _held.add(answer);
      await answer.future;
    }
    if (refused != null) {
      throw RoutingRefused(refused);
    }
    return straightRoute(waypoints);
  }
}

/// The straight lines through [waypoints], as [FakeRoutingGateway] plans.
RouteGeometry straightRoute(List<LatLng> waypoints) {
  const distance = Distance();
  var metres = 0.0;
  for (var i = 1; i < waypoints.length; i++) {
    metres += distance(waypoints[i - 1], waypoints[i]);
  }
  return RouteGeometry(
    points: waypoints,
    elevations: [for (var i = 0; i < waypoints.length; i++) 500.0 + 100 * i],
    distanceMetres: metres.round(),
    ascentMetres: 100 * (waypoints.length - 1),
    hints: [
      for (var i = 1; i < waypoints.length - 1; i++)
        TurnHint(index: i, kind: TurnKind.left, metres: 0),
    ],
    stretches: [
      RouteStretch(metres: metres.round(), surface: 'asphalt'),
    ],
  );
}
