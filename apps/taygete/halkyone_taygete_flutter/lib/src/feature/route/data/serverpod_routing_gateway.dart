import 'dart:developer';

import 'package:halkyone_taygete_client/halkyone_taygete_client.dart'
    as protocol;
import 'package:halkyone_taygete_flutter/src/feature/route/data/routing_gateway.dart';
import 'package:halkyone_taygete_flutter/src/feature/route/model/route.dart';
import 'package:latlong2/latlong.dart';

/// [RoutingGateway] on Taygete's server (`routing`).
class ServerpodRoutingGateway(final protocol.Client _client)
    implements RoutingGateway {
  @override
  Future<bool> offered() async {
    try {
      return await _client.routing.offered();
    } on Object catch (error) {
      log('Routing not asked: ${error.runtimeType}', name: 'Routes');
      return false;
    }
  }

  @override
  Future<RouteGeometry> plan(
    List<LatLng> waypoints,
    RouteProfile profile,
  ) async {
    try {
      return routeGeometryOf(
        await _client.routing.plan(
          [
            for (final point in waypoints)
              protocol.RoutePoint(lat: point.latitude, lon: point.longitude),
          ],
          protocol.RouteProfile.values.byName(profile.name),
        ),
      );
    } on protocol.RouteRefused catch (refused) {
      throw RoutingRefused(
        RoutingRefusal.values.asNameMap()[refused.reason] ??
            RoutingRefusal.unreachable,
      );
    } on Exception catch (error) {
      log('No route planned: ${error.runtimeType}', name: 'Routes');
      throw const RoutingRefused(RoutingRefusal.unreachable);
    }
  }
}

/// [planned] as the app keeps it, its turns by BRouter's commands (timode
/// 2); a turn of a command it doesn't know left out.
RouteGeometry routeGeometryOf(protocol.PlannedRoute planned) => RouteGeometry(
  points: [for (final point in planned.points) LatLng(point.lat, point.lon)],
  elevations: planned.elevations,
  distanceMetres: planned.distanceMetres,
  ascentMetres: planned.ascentMetres,
  descentMetres: planned.descentMetres,
  hints: [
    for (final hint in planned.hints)
      if (turnKindOf(hint.command) case final kind?)
        TurnHint(
          index: hint.index,
          kind: kind,
          exit: hint.exit,
          metres: hint.metres,
          angle: hint.angle,
        ),
  ],
  stretches: [
    for (final stretch in planned.stretches)
      RouteStretch(
        metres: stretch.metres,
        surface: stretch.surface,
        highway: stretch.highway,
      ),
  ],
);
