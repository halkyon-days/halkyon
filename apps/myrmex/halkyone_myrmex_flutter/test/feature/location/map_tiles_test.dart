import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_myrmex_flutter/src/feature/location/widget/map_tiles.dart';
import 'package:vector_map_tiles/vector_map_tiles.dart';
import 'package:vector_tile_renderer/vector_tile_renderer.dart'
    show ThemeReader;

/// OpenFreeMap's styles name themselves nothing, and vector_map_tiles keeps
/// its drawn tiles under a style's name.
void main() {
  Style unnamed() => Style(
    theme: ThemeReader().read({'version': 8, 'layers': <Object?>[]}),
    providers: const TileProviders({}),
  );

  test('a style read has no name of its own', () {
    expect(unnamed().theme.id, 'default');
  });

  test('a dark theme and a light one ask for their own style', () {
    expect(mapStyleName(dark: true), 'dark');
    expect(mapStyleName(dark: false), 'liberty');
  });

  test('dark and light are kept apart', () {
    final dark = namedMapStyle(unnamed(), mapStyleName(dark: true));
    final light = namedMapStyle(unnamed(), mapStyleName(dark: false));
    expect(dark.theme.id, isNot(light.theme.id));
  });
}
