import 'package:halkyone_taygete_flutter/src/feature/map/model/map_source.dart';

/// The style [source] draws by (ADR 0030, D50): its dark one for a [dark]
/// theme where it has one; the instance's own (those handed with a key)
/// naming places in [language].
String styleUrlOf(MapSource source, {bool dark = false, String? language}) {
  final url = dark ? source.darkStyleUrl ?? source.styleUrl : source.styleUrl;
  if (source.tileKey == null || language == null) {
    return url;
  }
  final uri = Uri.parse(url);
  return uri
      .replace(queryParameters: {...uri.queryParameters, 'lang': language})
      .toString();
}

/// What [source]'s requests carry: the instance's key for its own tiles
/// (D50), as a bearer's; nothing for any other source.
Map<String, String>? tileHeadersOf(MapSource source) =>
    switch (source.tileKey) {
      final key? => {'authorization': 'Bearer $key'},
      null => null,
    };

/// [style] (a MapLibre style's JSON) naming places in [language] (ADR 0030,
/// D63): where its labels ask for the English name (`name_en`, as
/// OpenFreeMap's styles do), the name in [language] (OpenMapTiles'
/// `name:<language>`) instead, the name on the spot where there is none, as
/// before. English, and a style asking for no English name (the instance's
/// own, named in its language by its server, D50), stay as they are.
Map<String, Object?> labelledIn(Map<String, Object?> style, String language) {
  if (language == 'en') {
    return style;
  }
  final name = 'name:$language';
  Object? relabel(Object? value) => switch (value) {
    'name_en' => name,
    final String text => text.replaceAll('{name_en}', '{$name}'),
    final List<Object?> list => [for (final item in list) relabel(item)],
    final Map<String, Object?> map => {
      for (final MapEntry(:key, value: item) in map.entries) key: relabel(item),
    },
    _ => value,
  };
  return {
    ...style,
    if (style['layers'] case final List<Object?> layers)
      'layers': [
        for (final layer in layers)
          switch (layer) {
            {'layout': final Map<String, Object?> layout} => {
              ...layer as Map<String, Object?>,
              'layout': relabel(layout),
            },
            _ => layer,
          },
      ],
  };
}
