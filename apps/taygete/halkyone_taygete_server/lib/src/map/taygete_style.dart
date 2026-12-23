/// The languages the style names places in where the tiles have them; any
/// other leaves the tiles' own names (each place's local one).
const styleLanguages = {'en', 'de'};

/// Taygete's map style (ADR 0030, D50): a MapLibre style for Protomaps'
/// basemap (schema v4) at [tiles], an `{z}/{x}/{y}` template, light or
/// [dark], for running and riding: land, woods, parks, water, roads by class
/// with paths, tracks and cycleways set apart, rail, buildings from zoom 14,
/// boundaries, and the names of places, roads and water in [language] where
/// the tiles have it ([styleLanguages]). No icons, no glyphs: the app draws
/// text with its own fonts. Only expressions vector_tile_renderer reads.
Map<String, Object?> taygeteStyle({
  required String tiles,
  required bool dark,
  String? language,
}) {
  final colours = dark ? _dark : _light;
  final name = styleLanguages.contains(language)
      ? [
          'coalesce',
          ['get', 'name:$language'],
          ['get', 'name'],
        ]
      : ['get', 'name'];
  Map<String, Object?> layer(
    String id,
    String type,
    String sourceLayer, {
    Object? filter,
    int? minzoom,
    Map<String, Object?>? layout,
    required Map<String, Object?> paint,
  }) => {
    'id': id,
    'type': type,
    'source': 'protomaps',
    'source-layer': sourceLayer,
    'filter': ?filter,
    'minzoom': ?minzoom,
    'layout': ?layout,
    'paint': paint,
  };
  Object kindIn(List<String> kinds) => [
    'match',
    ['get', 'kind'],
    kinds,
    true,
    false,
  ];
  Object detailIn(List<String> details) => [
    'match',
    ['get', 'kind_detail'],
    details,
    true,
    false,
  ];
  Object width(num at12, num at18) => [
    'interpolate',
    ['exponential', 1.6],
    ['zoom'],
    12,
    at12,
    18,
    at18,
  ];
  Map<String, Object?> label(String colour) => {
    'text-color': colour,
    'text-halo-color': colours.halo,
    'text-halo-width': 1.5,
  };
  final roadLayout = {'line-cap': 'round', 'line-join': 'round'};
  const majorRoads = ['highway', 'major_road'];
  const paths = ['footway', 'path', 'pedestrian', 'steps', 'bridleway'];
  return {
    'version': 8,
    'name': dark ? 'Taygete, dark' : 'Taygete',
    'sources': {
      'protomaps': {
        'type': 'vector',
        'tiles': [tiles],
        'minzoom': 0,
        'maxzoom': 15,
        'attribution':
            '<a href="https://www.openstreetmap.org/copyright">'
            '© OpenStreetMap contributors</a> · '
            '<a href="https://protomaps.com">Protomaps</a>',
      },
    },
    'layers': [
      {
        'id': 'background',
        'type': 'background',
        'paint': {'background-color': colours.water},
      },
      layer('earth', 'fill', 'earth', paint: {'fill-color': colours.land}),
      layer(
        'landcover',
        'fill',
        'landcover',
        paint: {
          'fill-color': [
            'match',
            ['get', 'kind'],
            ['forest', 'scrub'],
            colours.wood,
            ['grassland', 'farmland'],
            colours.grass,
            'glacier',
            colours.ice,
            'barren',
            colours.sand,
            colours.urban,
          ],
        },
      ),
      layer(
        'landuse-wood',
        'fill',
        'landuse',
        filter: kindIn(['forest', 'wood', 'orchard', 'scrub']),
        paint: {'fill-color': colours.wood},
      ),
      layer(
        'landuse-park',
        'fill',
        'landuse',
        filter: kindIn([
          'park',
          'garden',
          'grass',
          'meadow',
          'recreation_ground',
          'playground',
          'dog_park',
          'golf_course',
          'nature_reserve',
          'national_park',
          'protected_area',
          'cemetery',
          'camp_site',
        ]),
        paint: {'fill-color': colours.park},
      ),
      layer(
        'landuse-pitch',
        'fill',
        'landuse',
        filter: kindIn(['pitch', 'stadium']),
        paint: {'fill-color': colours.pitch},
      ),
      layer(
        'landuse-sand',
        'fill',
        'landuse',
        filter: kindIn(['beach', 'sand', 'bare_rock']),
        paint: {'fill-color': colours.sand},
      ),
      layer(
        'landuse-wetland',
        'fill',
        'landuse',
        filter: kindIn(['wetland']),
        paint: {'fill-color': colours.wetland},
      ),
      layer(
        'landuse-built',
        'fill',
        'landuse',
        filter: kindIn([
          'industrial',
          'commercial',
          'railway',
          'military',
          'aerodrome',
          'hospital',
          'school',
          'college',
          'university',
          'kindergarten',
        ]),
        paint: {'fill-color': colours.built},
      ),
      layer(
        'landuse-runway',
        'fill',
        'landuse',
        filter: kindIn(['runway', 'taxiway']),
        paint: {'fill-color': colours.runway},
      ),
      layer(
        'water',
        'fill',
        'water',
        filter: [
          '==',
          ['geometry-type'],
          'Polygon',
        ],
        paint: {'fill-color': colours.water},
      ),
      layer(
        'water-lines',
        'line',
        'water',
        filter: [
          '==',
          ['geometry-type'],
          'LineString',
        ],
        minzoom: 9,
        layout: roadLayout,
        paint: {
          'line-color': colours.water,
          'line-width': [
            'match',
            ['get', 'kind_detail'],
            ['river', 'canal'],
            width(1.5, 12),
            width(0.5, 3),
          ],
        },
      ),
      layer(
        'buildings',
        'fill',
        'buildings',
        filter: kindIn(['building', 'building_part']),
        minzoom: 14,
        paint: {'fill-color': colours.building},
      ),
      layer(
        'boundaries',
        'line',
        'boundaries',
        filter: kindIn(['country', 'region']),
        paint: {
          'line-color': colours.boundary,
          'line-width': [
            'match',
            ['get', 'kind'],
            'country',
            1.5,
            0.8,
          ],
          'line-dasharray': [3, 2],
        },
      ),
      layer(
        'rail',
        'line',
        'roads',
        filter: kindIn(['rail']),
        minzoom: 10,
        paint: {'line-color': colours.rail, 'line-width': width(0.8, 3)},
      ),
      layer(
        'roads-major-casing',
        'line',
        'roads',
        filter: kindIn(majorRoads),
        minzoom: 7,
        layout: roadLayout,
        paint: {'line-color': colours.casing, 'line-width': width(3, 22)},
      ),
      layer(
        'roads-minor-casing',
        'line',
        'roads',
        filter: kindIn(['minor_road']),
        minzoom: 13,
        layout: roadLayout,
        paint: {'line-color': colours.casing, 'line-width': width(1.5, 14)},
      ),
      layer(
        'roads-minor',
        'line',
        'roads',
        filter: kindIn(['minor_road']),
        minzoom: 11,
        layout: roadLayout,
        paint: {'line-color': colours.road, 'line-width': width(0.8, 11)},
      ),
      layer(
        'roads-major',
        'line',
        'roads',
        filter: kindIn(majorRoads),
        minzoom: 5,
        layout: roadLayout,
        paint: {
          'line-color': [
            'match',
            ['get', 'kind'],
            'highway',
            colours.highway,
            colours.major,
          ],
          'line-width': width(2, 18),
        },
      ),
      // The ways Taygete is for, each set apart: tracks brown, footpaths
      // dotted, cycleways in a colour of their own.
      layer(
        'tracks',
        'line',
        'roads',
        filter: [
          'all',
          kindIn(['path', 'minor_road']),
          detailIn(['track']),
        ],
        minzoom: 12,
        layout: roadLayout,
        paint: {
          'line-color': colours.track,
          'line-width': width(1, 4),
          'line-dasharray': [4, 1.5],
        },
      ),
      layer(
        'footpaths',
        'line',
        'roads',
        filter: [
          'all',
          kindIn(['path']),
          detailIn(paths),
        ],
        minzoom: 13,
        paint: {
          'line-color': colours.path,
          'line-width': width(1, 3.5),
          'line-dasharray': [1.5, 1.5],
        },
      ),
      layer(
        'cycleways',
        'line',
        'roads',
        filter: [
          'all',
          kindIn(['path']),
          detailIn(['cycleway']),
        ],
        minzoom: 12,
        layout: roadLayout,
        paint: {'line-color': colours.cycleway, 'line-width': width(1, 4)},
      ),
      layer(
        'water-names',
        'symbol',
        'water',
        filter: ['has', 'name'],
        minzoom: 12,
        layout: {
          'symbol-placement': 'line',
          'text-field': name,
          'text-size': 12,
        },
        paint: label(colours.waterText),
      ),
      layer(
        'road-names',
        'symbol',
        'roads',
        filter: [
          'all',
          ['has', 'name'],
          kindIn(['highway', 'major_road', 'minor_road', 'path']),
        ],
        minzoom: 14,
        layout: {
          'symbol-placement': 'line',
          'text-field': name,
          'text-size': 12,
        },
        paint: label(colours.text),
      ),
      layer(
        'places-local',
        'symbol',
        'places',
        filter: kindIn(['neighbourhood', 'macrohood']),
        minzoom: 13,
        layout: {
          'text-field': name,
          'text-size': 12,
          'text-transform': 'uppercase',
          'text-letter-spacing': 0.08,
        },
        paint: label(colours.minorText),
      ),
      layer(
        'places-locality',
        'symbol',
        'places',
        filter: kindIn(['locality']),
        layout: {
          'text-field': name,
          'text-size': [
            'interpolate',
            ['linear'],
            ['get', 'population_rank'],
            1,
            11,
            15,
            18,
          ],
        },
        paint: label(colours.text),
      ),
      layer(
        'places-region',
        'symbol',
        'places',
        filter: kindIn(['region']),
        layout: {
          'text-field': name,
          'text-size': 12,
          'text-transform': 'uppercase',
        },
        paint: label(colours.minorText),
      ),
      layer(
        'places-country',
        'symbol',
        'places',
        filter: kindIn(['country']),
        layout: {'text-field': name, 'text-size': 15},
        paint: label(colours.text),
      ),
    ],
  };
}

/// A theme's colours: quiet, so that a track in cobalt stands out.
final class const _Colours({
  required final String land,
  required final String water,
  required final String waterText,
  required final String wood,
  required final String grass,
  required final String park,
  required final String pitch,
  required final String sand,
  required final String wetland,
  required final String ice,
  required final String urban,
  required final String built,
  required final String runway,
  required final String building,
  required final String boundary,
  required final String rail,
  required final String casing,
  required final String road,
  required final String major,
  required final String highway,
  required final String track,
  required final String path,
  required final String cycleway,
  required final String text,
  required final String minorText,
  required final String halo,
});

const _light = _Colours(
  land: '#f4f1ea',
  water: '#b9d3e3',
  waterText: '#3f6a86',
  wood: '#cfe0c3',
  grass: '#e6ecd6',
  park: '#d8e8cc',
  pitch: '#cde3c0',
  sand: '#eee4c8',
  wetland: '#d6e4dc',
  ice: '#fbfcfd',
  urban: '#ece8e0',
  built: '#e7e2dd',
  runway: '#dcd8d3',
  building: '#dfd9d1',
  boundary: '#9b8fa8',
  rail: '#a7a4a0',
  casing: '#d2ccc2',
  road: '#ffffff',
  major: '#fdf3dc',
  highway: '#f6dcb1',
  track: '#9a6b3c',
  path: '#b0563a',
  cycleway: '#2f7f7a',
  text: '#3a3631',
  minorText: '#6e675e',
  halo: '#f9f7f2',
);

const _dark = _Colours(
  land: '#1d2024',
  water: '#1b3042',
  waterText: '#8fb2cb',
  wood: '#22302a',
  grass: '#222a24',
  park: '#233127',
  pitch: '#253427',
  sand: '#2e2c25',
  wetland: '#20302d',
  ice: '#2b3036',
  urban: '#212428',
  built: '#25272b',
  runway: '#2c2e32',
  building: '#2a2c30',
  boundary: '#7d7290',
  rail: '#55575b',
  casing: '#15171a',
  road: '#3a3d42',
  major: '#4b4639',
  highway: '#6a573a',
  track: '#b88a5a',
  path: '#d07a5c',
  cycleway: '#5fb5ae',
  text: '#e2ded8',
  minorText: '#a29b92',
  halo: '#1d2024',
);
