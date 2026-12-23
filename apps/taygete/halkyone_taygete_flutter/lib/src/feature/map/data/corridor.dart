import 'dart:math';

import 'package:latlong2/latlong.dart';

/// A map tile, as slippy maps number them: zoom, column, row.
typedef TileKey = ({int z, int x, int y});

/// How far either side of a route its map is kept offline (ADR 0030, D45).
const corridorMetres = 2000.0;

/// The lowest zoom a route's map is kept at offline (D45), a town's
/// streets, and the highest, a path's turns.
const corridorMinZoom = 10;
const corridorMaxZoom = 16;

/// The tiles within [metres] of the line through [points] at the zooms
/// [minZoom] to [maxZoom]: for each zoom, the tiles under a square of
/// [metres] each way around every point of the line, taken every 250 m, which
/// holds a band at least [metres] wide either side.
Set<TileKey> corridorTiles(
  List<LatLng> points, {
  double metres = corridorMetres,
  int minZoom = corridorMinZoom,
  int maxZoom = corridorMaxZoom,
}) {
  final along = <LatLng>[];
  const distance = Distance();
  for (final (index, point) in points.indexed) {
    if (index == 0) {
      along.add(point);
      continue;
    }
    final from = points[index - 1];
    final length = distance.as(LengthUnit.Meter, from, point);
    final steps = max(1, (length / 250).ceil());
    for (var step = 1; step <= steps; step++) {
      final t = step / steps;
      along.add(
        LatLng(
          from.latitude + (point.latitude - from.latitude) * t,
          from.longitude + (point.longitude - from.longitude) * t,
        ),
      );
    }
  }
  final tiles = <TileKey>{};
  for (final point in along) {
    final lat = metres / 111195;
    final lon = metres / (111195 * cos(point.latitude * pi / 180));
    for (var z = minZoom; z <= maxZoom; z++) {
      final west = _column(point.longitude - lon, z);
      final east = _column(point.longitude + lon, z);
      final north = _row(point.latitude + lat, z);
      final south = _row(point.latitude - lat, z);
      for (var x = west; x <= east; x++) {
        for (var y = north; y <= south; y++) {
          tiles.add((z: z, x: x, y: y));
        }
      }
    }
  }
  return tiles;
}

int _column(double lon, int z) {
  final n = 1 << z;
  return ((lon + 180) / 360 * n).floor().clamp(0, n - 1);
}

int _row(double lat, int z) {
  final n = 1 << z;
  final phi = lat.clamp(-85.0511, 85.0511) * pi / 180;
  return ((1 - log(tan(phi) + 1 / cos(phi)) / pi) / 2 * n).floor().clamp(
    0,
    n - 1,
  );
}
