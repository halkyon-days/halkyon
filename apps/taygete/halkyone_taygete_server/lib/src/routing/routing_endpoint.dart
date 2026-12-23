import 'package:halkyone_taygete_server/src/generated/protocol.dart';
import 'package:halkyone_taygete_server/src/routing/routing.dart';
import 'package:serverpod/serverpod.dart';
import 'package:serverpod_auth_idp_server/core.dart';

/// Routes planned by the instance's BRouter (ADR 0030, D11, D44), for those
/// signed in: BRouter has no sign-in of its own, so the server alone reaches
/// it. Neither the waypoints nor the route are kept or logged. Refusals are
/// `RouteRefused`.
class RoutingEndpoint extends Endpoint {
  @override
  bool get requireLogin => true;

  /// Whether the instance plans routes.
  Future<bool> offered(Session session) async =>
      Routing.of(session.serverpod).router != null;

  /// The route through [waypoints], in order, for [profile]. Refused where
  /// the instance has no BRouter or it fails, for fewer than two or more
  /// than `Routing.maxWaypoints` waypoints, and beyond `Routing.perMinute`
  /// plans a minute.
  Future<PlannedRoute> plan(
    Session session,
    List<RoutePoint> waypoints,
    RouteProfile profile,
  ) => Routing.of(
    session.serverpod,
  ).plan(session.authenticated!.authUserId, waypoints, profile);
}
