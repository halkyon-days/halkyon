import 'dart:math';

import 'package:latlong2/latlong.dart';

/// Where a waypoint pulled out of a route's [line] at [at] goes among its
/// [waypoints] (ADR 0030, D59): the index it is inserted at, between the
/// two waypoints of the stretch nearest [at], from 1 to one before the
/// last. [line] is the way planned through the waypoints, or the waypoints
/// themselves while none is.
int insertionIndex(List<LatLng> waypoints, List<LatLng> line, LatLng at) {
  assert(waypoints.length > 1 && line.isNotEmpty, 'A route with a line');
  final grabbed = _nearestStretch(line, at);
  // Each waypoint's place on the line, found from the one before's on, so
  // that a way passing a waypoint twice keeps its stretches in order.
  var place = 0;
  for (var index = 1; index < waypoints.length - 1; index++) {
    place = _nearest(line, waypoints[index], from: place);
    if (grabbed < place) {
      return index;
    }
  }
  return waypoints.length - 1;
}

/// The index of the stretch of [line] nearest [point], from its point of
/// that index to the next; the first of those as near.
int _nearestStretch(List<LatLng> line, LatLng point) {
  var best = 0;
  var bestDistance = double.infinity;
  for (var index = 0; index < line.length - 1; index++) {
    final distance = _toStretch(line[index], line[index + 1], point);
    if (distance < bestDistance) {
      best = index;
      bestDistance = distance;
    }
  }
  return best;
}

/// The index of [line]'s point nearest [point], from [from] on; the first
/// of those as near.
int _nearest(List<LatLng> line, LatLng point, {required int from}) {
  var best = from;
  var bestDistance = double.infinity;
  for (var index = from; index < line.length; index++) {
    final distance = _toStretch(line[index], line[index], point);
    if (distance < bestDistance) {
      best = index;
      bestDistance = distance;
    }
  }
  return best;
}

/// The squared distance from [point] to the stretch from [a] to [b], in
/// degrees of latitude, longitude scaled by the latitude: enough to compare
/// points a route's length apart.
double _toStretch(LatLng a, LatLng b, LatLng point) {
  final scale = cos(point.latitude * pi / 180);
  final (ax, ay) = (a.longitude * scale, a.latitude);
  final (bx, by) = (b.longitude * scale, b.latitude);
  final (px, py) = (point.longitude * scale, point.latitude);
  final (dx, dy) = (bx - ax, by - ay);
  final length = dx * dx + dy * dy;
  final along = length == 0
      ? 0.0
      : (((px - ax) * dx + (py - ay) * dy) / length).clamp(0.0, 1.0);
  final (x, y) = (ax + along * dx - px, ay + along * dy - py);
  return x * x + y * y;
}
