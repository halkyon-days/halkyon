import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_taygete_flutter/src/feature/route/data/route_analysis.dart';
import 'package:halkyone_taygete_flutter/src/feature/route/model/route.dart';
import 'package:latlong2/latlong.dart';

/// What a route's page shows of the way planned (ADR 0030, D44).
void main() {
  const route = RouteGeometry(
    // 0.01° of latitude apart: about 1.11 km each.
    points: [LatLng(48, 11), LatLng(48.01, 11), LatLng(48.02, 11)],
    elevations: [500, 520, 510],
    distanceMetres: 2224,
    stretches: [
      RouteStretch(metres: 900, surface: 'asphalt'),
      RouteStretch(metres: 400, surface: 'compacted'),
      RouteStretch(metres: 300, surface: 'paving_stones'),
      RouteStretch(metres: 500),
      RouteStretch(metres: 124, surface: 'grass'),
    ],
  );

  test('the elevation is drawn over the kilometres gone', () {
    final profile = elevationProfile(route);

    expect([for (final point in profile) point.value], [500, 520, 510]);
    expect(profile.first.x, 0);
    expect(profile[1].x, closeTo(1.112, 0.001));
    expect(profile[2].x, closeTo(2.224, 0.001));
  });

  test('a route without elevations has no profile', () {
    expect(
      elevationProfile(
        const RouteGeometry(
          points: [LatLng(48, 11), LatLng(48.01, 11)],
          distanceMetres: 1112,
        ),
      ),
      isEmpty,
    );
  });

  test("surfaces are grouped by OpenStreetMap's tags, the most first", () {
    expect(surfaceShares(route), [
      (SurfaceKind.paved, 1200),
      (SurfaceKind.unknown, 500),
      (SurfaceKind.compacted, 400),
      (SurfaceKind.natural, 124),
    ]);
  });
}
