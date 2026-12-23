import 'dart:typed_data';

import 'package:flutter_map/flutter_map.dart';
import 'package:halkyone_taygete_flutter/l10n/app_localizations.dart';
import 'package:halkyone_taygete_flutter/src/feature/map/data/map_style.dart';
import 'package:halkyone_taygete_flutter/src/feature/map/data/offline_maps.dart';
import 'package:halkyone_taygete_flutter/src/feature/map/model/map_source.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:vector_map_tiles/vector_map_tiles.dart';
import 'package:vector_tile_renderer/vector_tile_renderer.dart'
    show SpriteIndexReader, ThemeReader;

/// The closest every map zooms: the tile layer, drawing the tiles as
/// pictures (vector_map_tiles' raster mode), draws nothing beyond zoom 18.
const mapMaxZoom = 18.0;

/// Builds the map's tile layer for a source: [vectorTiles] in the app, none
/// in widget tests, which reach no network.
typedef MapTiles = Widget Function(MapSource source);

/// The style for the app's theme and language (D50): dark or not, and the
/// language's code.
typedef _StyleFor = Future<Style> Function(bool dark, String language);

/// The source's vector tiles, drawn by its MapLibre style (ADR 0030, D11,
/// D23), the dark one in a dark theme (D50), the instance's own tiles asked
/// for with its key; nothing while the style loads, nor where it can't be
/// read.
Widget vectorTiles(MapSource source) => _VectorTiles(
  style: (dark, language) => StyleReader(
    uri: styleUrlOf(source, dark: dark, language: language),
    httpHeaders: tileHeadersOf(source),
  ).read(),
);

/// [vectorTiles] with what [maps] keeps offline (D45): the style as it was
/// last read where it can't be read now, and a kept route's tiles from the
/// device before the network.
MapTiles keptVectorTiles(OfflineMaps maps) =>
    (source) => _VectorTiles(
      style: (dark, language) => _keptStyle(maps, source, dark, language),
    );

Future<Style> _keptStyle(
  OfflineMaps maps,
  MapSource source,
  bool dark,
  String language,
) async {
  final style = await maps.style(source, dark: dark, language: language);
  if (style == null) {
    throw StateError('No style for ${source.name}');
  }
  final sprite = style.spriteIndex;
  final image = style.spriteImage;
  return Style(
    // Its places named in the app's language (D63).
    theme: ThemeReader().read(labelledIn(style.json, language)),
    providers: TileProviders({
      for (final MapEntry(:key, :value) in style.sources.entries)
        key: _KeptFirst(maps, key, value, tileHeadersOf(source)),
    }),
    sprites: sprite != null && image != null
        ? SpriteStyle(
            atlasProvider: () async => image,
            index: SpriteIndexReader().read(sprite),
          )
        : null,
  );
}

/// A source's tiles from what [_maps] keeps, else from the network.
class _KeptFirst(
  final OfflineMaps _maps,
  final String _name,
  final StyleSource _source,
  final Map<String, String>? _headers,
) extends VectorTileProvider {
  late final _network = NetworkVectorTileProvider(
    urlTemplate: _source.tiles,
    httpHeaders: _headers,
    type: type,
    maximumZoom: maximumZoom,
    minimumZoom: minimumZoom,
  );

  @override
  Future<Uint8List> provide(TileIdentity tile) async =>
      await _maps.tile(_name, tile.z, tile.x, tile.y) ??
      await _network.provide(tile);

  @override
  int get maximumZoom => _source.maxZoom;

  @override
  int get minimumZoom => _source.minZoom;

  @override
  TileOffset get tileOffset => TileOffset.DEFAULT;

  @override
  TileProviderType get type => _source.type == 'raster'
      ? TileProviderType.raster
      : TileProviderType.vector;
}

class const _VectorTiles({required final _StyleFor style})
    extends StatefulWidget {
  @override
  State<_VectorTiles> createState() => _VectorTilesState();
}

class _VectorTilesState() extends State<_VectorTiles> {
  Future<Style>? _style;
  (bool, String)? _for;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final wanted = (
      Theme.of(context).brightness == Brightness.dark,
      Localizations.localeOf(context).languageCode,
    );
    if (wanted != _for) {
      _for = wanted;
      _style = widget.style(wanted.$1, wanted.$2);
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

/// [source]'s credit over a map, folded into a button, as it is longer than
/// a phone is wide; open, on the theme's surface in the theme's colours,
/// readable in either (ADR 0030, D63: flutter_map's own, built on
/// `flutter/material`, never sees the app's theme, which is `material_ui`'s,
/// and put the theme's text on the fallback theme's white).
Widget mapAttribution(BuildContext context, MapSource source) {
  final scheme = Theme.of(context).colorScheme;
  final text = TextStyle(color: scheme.onSurface);
  return DefaultTextStyle.merge(
    style: text,
    child: RichAttributionWidget(
      popupBackgroundColor: scheme.surfaceContainerHigh,
      openButton: (context, open) => IconButton.filledTonal(
        tooltip: AppLocalizations.of(context).mapCredits,
        icon: const Icon(LucideIcons.info),
        onPressed: open,
      ),
      closeButton: (context, close) => IconButton(
        tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
        icon: Icon(LucideIcons.x, color: scheme.onSurface),
        onPressed: close,
      ),
      attributions: [
        TextSourceAttribution(source.attribution, textStyle: text),
      ],
    ),
  );
}
