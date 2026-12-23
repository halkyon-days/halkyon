import 'dart:collection';
import 'dart:io';

import 'package:clock/clock.dart';
import 'package:halkyone_taygete_server/src/generated/protocol.dart';
import 'package:halkyone_taygete_server/src/routing/brouter.dart';
import 'package:serverpod/serverpod.dart';

/// Planning routes on this instance (ADR 0030, D11, D44), through its
/// BRouter where it has one, for a person as often as [perMinute] allows.
/// Neither the waypoints nor the route are kept or logged; the counts live
/// in memory alone.
class Routing {
  Routing({this.router});

  /// The routing of [pod], made the first time it is asked for, from the
  /// operator's `BROUTER_URL` (empty: none). Tests set their own.
  factory Routing.of(Serverpod pod) => _ofPod[pod] ??= Routing(
    router: switch (Platform.environment['BROUTER_URL']?.trim()) {
      final url? when url.isNotEmpty => HttpBRouter(Uri.parse(url)),
      _ => null,
    },
  );
  static final _ofPod = Expando<Routing>('Routing');

  /// Makes [routing] the one of [pod].
  static void use(Serverpod pod, Routing routing) => _ofPod[pod] = routing;

  /// The instance's router; none: it plans nothing.
  final RoutePlanner? router;

  /// The most waypoints a route takes.
  static const maxWaypoints = 50;

  /// The most routes a person may ask for in a minute: the planner asks
  /// again as each waypoint is set or dragged.
  static const perMinute = 30;

  final _asked = HashMap<UuidValue, Queue<DateTime>>();

  /// The route through [waypoints] for [profile], planned for [person].
  /// Refused ([RouteRefused]) without a router, for waypoints it doesn't
  /// take, beyond [perMinute], where BRouter finds none or doesn't answer.
  Future<PlannedRoute> plan(
    UuidValue person,
    List<RoutePoint> waypoints,
    RouteProfile profile,
  ) async {
    final router = this.router;
    if (router == null) {
      throw RouteRefused(reason: 'off');
    }
    if (waypoints.length < 2 ||
        waypoints.length > maxWaypoints ||
        !waypoints.every(_onEarth)) {
      throw RouteRefused(reason: 'invalid');
    }
    _count(person);
    try {
      return plannedRouteOf(await router.route(waypoints, profile));
    } on NoRoute {
      throw RouteRefused(reason: 'noRoute');
    } on BRouterFailed {
      throw RouteRefused(reason: 'unreachable');
    }
  }

  static bool _onEarth(RoutePoint point) =>
      point.lat.isFinite &&
      point.lon.isFinite &&
      point.lat.abs() <= 90 &&
      point.lon.abs() <= 180;

  /// Counts a plan of [person]'s, refusing it beyond [perMinute] in the
  /// last minute.
  void _count(UuidValue person) {
    final now = clock.now();
    final asked = _asked.putIfAbsent(person, Queue.new);
    while (asked.isNotEmpty &&
        now.difference(asked.first) >= const Duration(minutes: 1)) {
      asked.removeFirst();
    }
    if (asked.length >= perMinute) {
      throw RouteRefused(reason: 'tooOften');
    }
    asked.addLast(now);
    // Those who planned nothing for a minute are forgotten.
    _asked.removeWhere(
      (_, times) =>
          times.isEmpty ||
          now.difference(times.last) >= const Duration(minutes: 1),
    );
  }
}
