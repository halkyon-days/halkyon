import 'dart:io';

import 'package:halkyone_taygete_server/src/generated/protocol.dart';

/// The map source where the operator sets none (ADR 0030, D11): OpenFreeMap,
/// which takes no key and makes no contract, its Liberty style, and its Dark
/// one in a dark theme (D65).
final openFreeMap = MapSource(
  name: 'OpenFreeMap',
  styleUrl: 'https://tiles.openfreemap.org/styles/liberty',
  darkStyleUrl: 'https://tiles.openfreemap.org/styles/dark',
  attribution: 'OpenFreeMap © OpenMapTiles Data from OpenStreetMap',
  aboutUrl: 'https://openfreemap.org',
);

/// The instance's map, as its operator's environment sets it: its source
/// and, where the tiles are the instance's own, their tiles template.
typedef MapConfig = ({MapSource source, String? tiles});

/// The instance's map, from its environment.
MapConfig mapConfig() => mapConfigFrom(Platform.environment);

/// The map [environment] sets. `MAP_TILES_URL` (D50), the instance's own
/// Protomaps tiles as an HTTPS `{z}/{x}/{y}` template, drawn by Taygete's
/// style, served beside them at `/map/style/light.json` and `dark.json`;
/// else `MAP_STYLE_URL`, a provider's MapLibre style over HTTPS, with
/// `MAP_DARK_STYLE_URL` its dark one (HTTPS, else none, D65); else
/// [openFreeMap]. Both with `MAP_SOURCE_NAME` (else the host),
/// `MAP_ATTRIBUTION` (else OpenStreetMap's credit, and Protomaps' for the
/// instance's tiles) and `MAP_ABOUT_URL` (HTTPS, else none).
MapConfig mapConfigFrom(Map<String, String> environment) {
  String? set(String name) => switch (environment[name]?.trim()) {
    final value? when value.isNotEmpty => value,
    _ => null,
  };
  final about = _https(environment['MAP_ABOUT_URL'])?.toString();
  if (_template(environment['MAP_TILES_URL']) case (final tiles, final at)) {
    String style(String name) => Uri(
      scheme: 'https',
      host: at.host,
      port: at.port,
      path: '/map/style/$name.json',
    ).toString();
    return (
      source: MapSource(
        name: set('MAP_SOURCE_NAME') ?? at.host,
        styleUrl: style('light'),
        darkStyleUrl: style('dark'),
        attribution:
            set('MAP_ATTRIBUTION') ??
            '© OpenStreetMap contributors · Protomaps',
        aboutUrl: about,
      ),
      tiles: tiles,
    );
  }
  final style = _https(environment['MAP_STYLE_URL']);
  if (style == null) {
    return (source: openFreeMap, tiles: null);
  }
  return (
    source: MapSource(
      name: set('MAP_SOURCE_NAME') ?? style.host,
      styleUrl: style.toString(),
      darkStyleUrl: _https(environment['MAP_DARK_STYLE_URL'])?.toString(),
      attribution: set('MAP_ATTRIBUTION') ?? '© OpenStreetMap contributors',
      aboutUrl: about,
    ),
    tiles: null,
  );
}

/// [value] as an HTTPS address with a host; null for anything else.
Uri? _https(String? value) {
  final uri = Uri.tryParse(value?.trim() ?? '');
  return uri != null && uri.isScheme('https') && uri.host.isNotEmpty
      ? uri
      : null;
}

/// [value] as a tiles template, with the address before its first `{`;
/// null unless it is HTTPS and has `{z}`, `{x}` and `{y}`.
(String, Uri)? _template(String? value) {
  final template = value?.trim() ?? '';
  if (!['{z}', '{x}', '{y}'].every(template.contains)) {
    return null;
  }
  final at = _https(template.substring(0, template.indexOf('{')));
  return at == null ? null : (template, at);
}

/// The source [environment] sets ([mapConfigFrom]'s).
MapSource mapSourceFrom(Map<String, String> environment) =>
    mapConfigFrom(environment).source;
