import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_taygete_flutter/src/feature/map/data/corridor.dart';
import 'package:latlong2/latlong.dart';

/// The tiles a route's map is kept offline with (ADR 0030, D45): 2 km
/// either side of its way, at zooms 10 to 16.
void main() {
  TileKey tileOf(LatLng point, int z) {
    final n = 1 << z;
    final phi = point.latitude * pi / 180;
    return (
      z: z,
      x: ((point.longitude + 180) / 360 * n).floor(),
      y: ((1 - log(tan(phi) + 1 / cos(phi)) / pi) / 2 * n).floor(),
    );
  }

  const distance = Distance();
  // About 11 km north along 10° E.
  const way = [LatLng(50, 10), LatLng(50.1, 10)];
  final tiles = corridorTiles(way);

  test('every zoom from 10 to 16, none other', () {
    expect({for (final tile in tiles) tile.z}, {10, 11, 12, 13, 14, 15, 16});
  });

  test('what lies 1.9 km either side of the way is kept, at every zoom, '
      'midway between its points too', () {
    const middle = LatLng(50.05, 10);
    for (final bearing in [90.0, 270.0, 45.0, 225.0]) {
      final aside = distance.offset(middle, 1900, bearing);
      for (var z = 10; z <= 16; z++) {
        expect(tiles, contains(tileOf(aside, z)), reason: '$bearing° at $z');
      }
    }
    // And around its ends.
    expect(tiles, contains(tileOf(distance.offset(way.last, 1900, 0), 16)));
  });

  test('what lies 3 km or more off the way is not, at the highest zoom', () {
    for (final bearing in [90.0, 270.0]) {
      final far = distance.offset(const LatLng(50.05, 10), 3000, bearing);
      expect(tiles, isNot(contains(tileOf(far, 16))));
    }
    expect(
      tiles,
      isNot(contains(tileOf(distance.offset(way.last, 3000, 0), 16))),
    );
  });

  test('zooms are kept to what the source has', () {
    final some = corridorTiles(way, minZoom: 12, maxZoom: 14);
    expect({for (final tile in some) tile.z}, {12, 13, 14});
    expect(some, everyElement(isIn(tiles)));
  });
}
