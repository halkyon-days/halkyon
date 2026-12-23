import 'package:halkyone_taygete_flutter/src/feature/route/model/route.dart';
import 'package:halkyone_taygete_flutter/src/feature/workout/data/workout_analysis.dart';
import 'package:latlong2/latlong.dart';

/// What a route runs on, as its page groups OpenStreetMap's `surface` tags
/// (ADR 0030, D44).
enum SurfaceKind() {
  /// Asphalt, concrete, paving stones, setts.
  paved,

  /// Compacted and fine gravel: firm, if not paved.
  compacted,

  /// Gravel and pebbles.
  gravel,

  /// Ground, dirt, grass, sand, wood chips: no surface laid.
  natural,

  /// Not tagged, or tagged as nothing above.
  unknown;

  /// The group of the OpenStreetMap `surface` [tag].
  static SurfaceKind of(String? tag) => switch (tag) {
    'asphalt' ||
    'paved' ||
    'concrete' ||
    'concrete:plates' ||
    'concrete:lanes' ||
    'paving_stones' ||
    'sett' ||
    'cobblestone' ||
    'unhewn_cobblestone' ||
    'chipseal' ||
    'metal' ||
    'wood' => paved,
    'compacted' || 'fine_gravel' => compacted,
    'gravel' || 'pebblestone' || 'rock' => gravel,
    'unpaved' ||
    'ground' ||
    'dirt' ||
    'earth' ||
    'grass' ||
    'grass_paver' ||
    'mud' ||
    'sand' ||
    'woodchips' => natural,
    _ => unknown,
  };
}

/// The route's elevation over its distance, in kilometres; empty where
/// BRouter gave no elevations.
List<ChartPoint> elevationProfile(RouteGeometry route) {
  if (route.elevations.length != route.points.length) {
    return const [];
  }
  const distance = Distance();
  var metres = 0.0;
  return [
    for (var i = 0; i < route.points.length; i++)
      (
        x:
            (metres += i == 0
                ? 0
                : distance(route.points[i - 1], route.points[i])) /
            1000,
        value: route.elevations[i],
      ),
  ];
}

/// How many metres of the route run on each kind of surface, the most
/// first; those it doesn't run on left out.
List<(SurfaceKind, int)> surfaceShares(RouteGeometry route) {
  final metres = <SurfaceKind, int>{};
  for (final stretch in route.stretches) {
    final kind = SurfaceKind.of(stretch.surface);
    metres[kind] = (metres[kind] ?? 0) + stretch.metres;
  }
  return [
    for (final MapEntry(:key, :value) in metres.entries)
      if (value > 0) (key, value),
  ]..sort((a, b) => b.$2.compareTo(a.$2));
}
