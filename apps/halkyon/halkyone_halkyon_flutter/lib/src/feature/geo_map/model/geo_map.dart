import 'dart:math' as math;

/// A point on a map: degrees of longitude and latitude.
typedef GeoPoint = (double lon, double lat);

/// A closed ring of points, the first repeated last.
typedef Ring = List<GeoPoint>;

/// One area of a polygon: its outline first, then its holes.
typedef Polygon = List<Ring>;

/// A box of longitude and latitude: west, south, east, north. East may lie
/// beyond 180° for a box across the antimeridian, as the Pacific's.
typedef GeoBox = (double west, double south, double east, double north);

/// A region of a map, e.g. a prefecture or a country: its code, its names
/// and its outline in one or more polygons (islands).
final class const MapRegion({
  /// Its ISO code: ISO 3166-2 for a prefecture (`JP-13`), ISO 3166-1 for a
  /// country (`CY`).
  required final String code,

  /// Its names by language tag (`en`, `ja`, `zh-Hans`); English always.
  required final Map<String, String> names,

  /// Its areas.
  required final List<Polygon> polygons,

  /// Where to mark it when it is too small to tap; the middle of its
  /// largest area when the map gives none.
  final GeoPoint? label,
}) {
  /// Its English name.
  String get name => names['en']!;

  /// Its name in [language] (a tag, as `de` or `zh-Hans`), else null.
  String? nameIn(String? language) => names[language];

  /// Where to mark it when it is too small to tap.
  GeoPoint get marker => label ?? boxOf(_largest).center;

  Polygon get _largest =>
      polygons.reduce((a, b) => _area(a.first) >= _area(b.first) ? a : b);

  /// Whether [point] lies inside the region: in an outline and in none of
  /// its holes. Its longitude may be given beyond ±180°.
  bool contains(GeoPoint point) {
    final (lon, lat) = point;
    final normal = (_wrap(lon), lat);
    return polygons.any(
      (polygon) =>
          _inRing(polygon.first, normal) &&
          !polygon.skip(1).any((hole) => _inRing(hole, normal)),
    );
  }
}

/// A part of a map one looks at first, e.g. a continent: the regions in it
/// ([members]) and the box that frames them, or that of the members'
/// outlines when null.
final class const MapGroup({
  /// Its id, which names it (`mapGroupName`).
  required final String id,

  /// The codes of its regions. A region may be in several groups (Cyprus in
  /// Europe and in Western Asia).
  required final Set<String> members,

  /// The box it shows.
  final GeoBox? frame,
});

/// A map of regions, e.g. Japan's prefectures, as the app bundles it.
final class const GeoMap({
  /// Its id, as cards name it, e.g. `japan`.
  required final String id,

  /// Its regions, by code.
  required final List<MapRegion> regions,

  /// Land that belongs to no region and can't be picked, e.g. a glacier two
  /// countries claim.
  final List<Polygon> land = const [],

  /// The parts one picks first, then a region in them; none for a map
  /// picked from at once.
  final List<MapGroup> groups = const [],

  /// The map's own language, its regions named in it beside the app's
  /// (Japanese for Japan's prefectures); null for none.
  final String? language,
}) {
  /// The region [code], or null.
  MapRegion? region(String? code) =>
      regions.where((region) => region.code == code).firstOrNull;

  /// The region at [point], or null for the sea between them.
  MapRegion? regionAt(GeoPoint point) =>
      regions.where((region) => region.contains(point)).firstOrNull;

  /// The groups [code] is in, in the map's order.
  List<MapGroup> groupsOf(String code) => [
    for (final group in groups)
      if (group.members.contains(code)) group,
  ];

  /// The box [group] shows: its frame, else its members' outlines.
  GeoBox frameOf(MapGroup group) =>
      group.frame ??
      unionOf([
        for (final region in regions)
          if (group.members.contains(region.code))
            for (final polygon in region.polygons) boxOf(polygon),
      ]);

  /// The smallest box holding every region: west, south, east, north.
  (double, double, double, double) get bounds => unionOf([
    for (final region in regions)
      for (final polygon in region.polygons) boxOf(polygon),
  ]);
}

/// The box of [polygon]'s outline.
GeoBox boxOf(Polygon polygon) {
  var (west, south, east, north) = (180.0, 90.0, -180.0, -90.0);
  for (final (lon, lat) in polygon.first) {
    west = math.min(west, lon);
    east = math.max(east, lon);
    south = math.min(south, lat);
    north = math.max(north, lat);
  }
  return (west, south, east, north);
}

/// The smallest box holding all of [boxes].
GeoBox unionOf(Iterable<GeoBox> boxes) => boxes.reduce(
  (a, b) => (
    math.min(a.$1, b.$1),
    math.min(a.$2, b.$2),
    math.max(a.$3, b.$3),
    math.max(a.$4, b.$4),
  ),
);

/// The middle and the extent of a [GeoBox].
extension GeoBoxParts on GeoBox {
  /// Its middle.
  GeoPoint get center => (($1 + $3) / 2, ($2 + $4) / 2);

  /// How wide it is, in degrees of longitude.
  double get width => $3 - $1;

  /// How tall it is, in degrees of latitude.
  double get height => $4 - $2;
}

/// [lon] brought within -180° to 180°.
double _wrap(double lon) => (lon + 180) % 360 - 180;

/// The area of [ring], in square degrees (shoelace).
double _area(Ring ring) {
  var sum = 0.0;
  for (var i = 0, j = ring.length - 1; i < ring.length; j = i++) {
    sum += ring[j].$1 * ring[i].$2 - ring[i].$1 * ring[j].$2;
  }
  return sum.abs() / 2;
}

/// Whether [point] lies inside [ring], by the even-odd rule.
bool _inRing(Ring ring, GeoPoint point) {
  final (x, y) = point;
  var inside = false;
  for (var i = 0, j = ring.length - 1; i < ring.length; j = i++) {
    final (xi, yi) = ring[i];
    final (xj, yj) = ring[j];
    if ((yi > y) != (yj > y) && x < (xj - xi) * (y - yi) / (yj - yi) + xi) {
      inside = !inside;
    }
  }
  return inside;
}
