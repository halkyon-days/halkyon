import 'dart:convert';

import 'package:halkyone_halkyon_flutter/src/feature/geo_map/model/geo_map.dart';

/// Reads the map [id] from GeoJSON as the app's map scripts write it: a
/// feature per region, with its `code`, its names (`names` by language, or
/// `name` in English and `name_ja`), perhaps a `label` point, and a polygon
/// or several; a feature without a code is land no region holds. The map
/// is divided into [groups] and has [language] as its own, if any.
///
/// Throws a [FormatException] for anything else.
GeoMap parseGeoMap(
  String id,
  String geojson, {
  List<MapGroup> groups = const [],
  String? language,
}) {
  final json = jsonDecode(geojson);
  if (json case {'features': final List<Object?> features}) {
    final regions = <MapRegion>[];
    final land = <Polygon>[];
    for (final feature in features) {
      if (feature case {'properties': {'code': _}}) {
        regions.add(_region(feature));
      } else {
        land.addAll(_polygons(feature));
      }
    }
    return GeoMap(
      id: id,
      regions: regions,
      land: land,
      groups: groups,
      language: language,
    );
  }
  throw const FormatException('Not a map.');
}

MapRegion _region(Object? feature) {
  if (feature case {
    'properties':
        {'code': final String code} && final Map<Object?, Object?> properties,
  }) {
    return MapRegion(
      code: code,
      names: switch (properties) {
        {'names': final Map<Object?, Object?> names} => {
          for (final MapEntry(:key, :value) in names.entries)
            if ((key, value) case (final String tag, final String name))
              tag: name,
        },
        {'name': final String name} => {
          'en': name,
          if (properties['name_ja'] case final String japanese) 'ja': japanese,
        },
        _ => throw FormatException('The region $code has no name.'),
      },
      label: switch (properties['label']) {
        [final num lon, final num lat] => (lon.toDouble(), lat.toDouble()),
        _ => null,
      },
      polygons: _polygons(feature),
    );
  }
  throw const FormatException('Not a region.');
}

List<Polygon> _polygons(Object? feature) {
  if (feature case {
    'geometry': {
      'type': final String type,
      'coordinates': final List<Object?> coordinates,
    },
  }) {
    return switch (type) {
      'Polygon' => [_polygon(coordinates)],
      'MultiPolygon' => [for (final polygon in coordinates) _polygon(polygon)],
      _ => throw FormatException('An area of the unknown kind $type.'),
    };
  }
  throw const FormatException('Not an area.');
}

Polygon _polygon(Object? json) => switch (json) {
  final List<Object?> rings => [for (final ring in rings) _ring(ring)],
  _ => throw const FormatException('Not a polygon.'),
};

Ring _ring(Object? json) => switch (json) {
  final List<Object?> points => [
    for (final point in points)
      switch (point) {
        [final num lon, final num lat] => (lon.toDouble(), lat.toDouble()),
        _ => throw const FormatException('Not a point.'),
      },
  ],
  _ => throw const FormatException('Not a ring.'),
};
