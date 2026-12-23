import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_taygete_flutter/src/feature/route/model/route_legs.dart';
import 'package:latlong2/latlong.dart';

/// Where a waypoint pulled out of the route's line goes (ADR 0030, D59):
/// between the two waypoints of the stretch it was grabbed on.
void main() {
  const start = LatLng(47.55, 9.68);
  const middle = LatLng(47.53, 9.71);
  const end = LatLng(47.50, 9.74);

  /// The way planned through start, middle and end: points between each.
  const line = [
    start,
    LatLng(47.545, 9.69),
    LatLng(47.54, 9.70),
    middle,
    LatLng(47.52, 9.72),
    LatLng(47.51, 9.73),
    end,
  ];

  test(
    'a point grabbed on the first stretch goes after the first waypoint',
    () {
      expect(
        insertionIndex(
          const [start, middle, end],
          line,
          const LatLng(47.54, 9.70),
        ),
        1,
      );
    },
  );

  test('a point grabbed on the last stretch goes before the last waypoint', () {
    expect(
      insertionIndex(
        const [start, middle, end],
        line,
        const LatLng(47.515, 9.725),
      ),
      2,
    );
  });

  test('a point grabbed beside the line goes on the stretch nearest it', () {
    expect(
      insertionIndex(
        const [start, middle, end],
        line,
        const LatLng(47.50, 9.70),
      ),
      2,
    );
  });

  test('a route of two waypoints takes it between them, wherever grabbed', () {
    expect(insertionIndex(const [start, end], line, start), 1);
    expect(insertionIndex(const [start, end], line, end), 1);
  });

  test('a route that comes back past a waypoint keeps its stretches in '
      'order', () {
    // Out to the turn and back the same way: the way back passes the
    // first stretch's points again.
    const turn = LatLng(47.53, 9.71);
    const back = [start, LatLng(47.54, 9.70), turn, LatLng(47.54, 9.70), start];
    expect(
      insertionIndex(
        const [start, turn, start],
        back,
        const LatLng(47.5401, 9.7001),
      ),
      1,
    );
  });

  test('without a way planned, the straight lines between the waypoints are '
      'the line', () {
    expect(
      insertionIndex(
        const [start, middle, end],
        const [start, middle, end],
        const LatLng(47.52, 9.725),
      ),
      2,
    );
  });
}
