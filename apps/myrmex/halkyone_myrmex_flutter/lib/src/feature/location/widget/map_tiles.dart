import 'package:material_ui/material_ui.dart';
import 'package:vector_map_tiles/vector_map_tiles.dart';

/// The closest the map zooms: the tile layer, drawing the tiles as pictures
/// (vector_map_tiles' raster mode), draws nothing beyond zoom 18 (as Taygete's).
const mapMaxZoom = 18.0;

/// OpenFreeMap's credit, shown on the map.
const mapAttribution = 'OpenFreeMap © OpenMapTiles Data from OpenStreetMap';

/// Builds the map's tile layer: [vectorTiles] in the app, none in widget
/// tests, which reach no network.
typedef MapTiles = Widget Function();

/// OpenFreeMap's vector tiles (ADR 0033, D32), which take no key and make no
/// contract: its Liberty style, its Dark one in a dark theme; a small copy of
/// Taygete's `vectorTiles`, which is the same source without a setting. Nothing
/// while the style loads, nor where it can't be read.
Widget vectorTiles() => const _VectorTiles();

/// The name of OpenFreeMap's style for a [dark] theme or a light one.
String mapStyleName({required bool dark}) => dark ? 'dark' : 'liberty';

/// OpenFreeMap's style for a [dark] theme or a light one. Neither names
/// itself, and vector_map_tiles keeps the tiles it draws on the device under
/// the style's name (`default` for both): unnamed, a dark app gets the tiles
/// it drew while light, so each is given its own.
Future<Style> readMapStyle({required bool dark}) async {
  final name = mapStyleName(dark: dark);
  return namedMapStyle(
    await StyleReader(uri: 'https://tiles.openfreemap.org/styles/$name').read(),
    name,
  );
}

/// [style] under [name].
Style namedMapStyle(Style style, String name) => Style(
  theme: style.theme.copyWith(id: name),
  providers: style.providers,
  sprites: style.sprites,
  zoom: style.zoom,
  center: style.center,
);

class const _VectorTiles() extends StatefulWidget {
  @override
  State<_VectorTiles> createState() => _VectorTilesState();
}

class _VectorTilesState() extends State<_VectorTiles> {
  Future<Style>? _style;
  bool? _dark;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final dark = Theme.of(context).brightness == Brightness.dark;
    if (dark != _dark) {
      _dark = dark;
      _style = readMapStyle(dark: dark);
    }
  }

  @override
  Widget build(BuildContext context) => FutureBuilder(
    future: _style,
    builder: (context, snapshot) => switch (snapshot.data) {
      final style? => VectorTileLayer(
        theme: style.theme,
        sprites: style.sprites,
        tileProviders: style.providers,
      ),
      null => const SizedBox.shrink(),
    },
  );
}
