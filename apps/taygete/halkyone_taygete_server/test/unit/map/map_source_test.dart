import 'package:halkyone_taygete_server/src/map/map_source_config.dart';
import 'package:test/test.dart';

/// The instance's map source as its operator sets it (ADR 0030, D11, D22,
/// D50).
void main() {
  test('without a setting it is OpenFreeMap, named, with its attribution', () {
    final source = mapSourceFrom(const {});

    expect(source.name, 'OpenFreeMap');
    expect(source.styleUrl, 'https://tiles.openfreemap.org/styles/liberty');
    expect(source.attribution, contains('OpenStreetMap'));
    expect(source.aboutUrl, 'https://openfreemap.org');
    // Its dark style in a dark theme (D65).
    expect(source.darkStyleUrl, 'https://tiles.openfreemap.org/styles/dark');
  });

  test("an operator's provider is named as they set it", () {
    final source = mapSourceFrom(const {
      'MAP_STYLE_URL':
          'https://api.maptiler.com/maps/outdoor-v2/style.json?key=k',
      'MAP_SOURCE_NAME': 'MapTiler',
      'MAP_ATTRIBUTION': '© MapTiler © OpenStreetMap contributors',
      'MAP_ABOUT_URL': 'https://www.maptiler.com/privacy-policy/',
    });

    expect(source.name, 'MapTiler');
    expect(
      source.styleUrl,
      'https://api.maptiler.com/maps/outdoor-v2/style.json?key=k',
    );
    expect(source.attribution, '© MapTiler © OpenStreetMap contributors');
    expect(source.aboutUrl, 'https://www.maptiler.com/privacy-policy/');
  });

  test("an operator's provider has a dark style where they set one over "
      'HTTPS (D65), none otherwise', () {
    const style = 'https://maps.example.org/light.json';
    expect(
      mapSourceFrom(const {
        'MAP_STYLE_URL': style,
        'MAP_DARK_STYLE_URL': 'https://maps.example.org/dark.json',
      }).darkStyleUrl,
      'https://maps.example.org/dark.json',
    );
    for (final dark in [null, '', 'http://maps.example.org/dark.json']) {
      expect(
        mapSourceFrom({'MAP_STYLE_URL': style, 'MAP_DARK_STYLE_URL': ?dark})
            .darkStyleUrl,
        isNull,
        reason: dark,
      );
    }
  });

  test('a provider without a name is named by its host, and credits '
      'OpenStreetMap', () {
    final source = mapSourceFrom(const {
      'MAP_STYLE_URL': 'https://maps.example.org/style.json',
    });

    expect(source.name, 'maps.example.org');
    expect(source.attribution, '© OpenStreetMap contributors');
    expect(source.aboutUrl, isNull);
  });

  test("a style that isn't HTTPS, or isn't an address, is never used: the "
      'map stays OpenFreeMap', () {
    for (final url in [
      'http://maps.example.org/style.json',
      'maps.example.org/style.json',
      'https://',
      '  ',
    ]) {
      expect(
        mapSourceFrom({'MAP_STYLE_URL': url}).name,
        'OpenFreeMap',
        reason: url,
      );
    }
  });

  test("an about page that isn't HTTPS is left out", () {
    final source = mapSourceFrom(const {
      'MAP_STYLE_URL': 'https://maps.example.org/style.json',
      'MAP_ABOUT_URL': 'javascript:alert(1)',
    });

    expect(source.aboutUrl, isNull);
  });

  test("the instance's own tiles are drawn by Taygete's style beside them, "
      'light and dark, and come before a provider', () {
    final config = mapConfigFrom(const {
      'MAP_TILES_URL':
          'https://taygete.example.org/tiles/europe/{z}/{x}/{y}.mvt',
      'MAP_STYLE_URL': 'https://maps.example.org/style.json',
    });

    expect(
      config.tiles,
      'https://taygete.example.org/tiles/europe/{z}/{x}/{y}.mvt',
    );
    expect(config.source.name, 'taygete.example.org');
    expect(
      config.source.styleUrl,
      'https://taygete.example.org/map/style/light.json',
    );
    expect(
      config.source.darkStyleUrl,
      'https://taygete.example.org/map/style/dark.json',
    );
    expect(config.source.attribution, contains('Protomaps'));
    expect(config.source.tileKey, isNull);
  });

  test("tiles that aren't HTTPS or lack a coordinate are never used", () {
    for (final url in [
      'http://taygete.example.org/tiles/{z}/{x}/{y}.mvt',
      'https://taygete.example.org/tiles/{z}/{x}.mvt',
      'https://{z}/{x}/{y}',
      '',
    ]) {
      final config = mapConfigFrom({'MAP_TILES_URL': url});
      expect(config.tiles, isNull, reason: url);
      expect(config.source.name, 'OpenFreeMap', reason: url);
    }
  });
}
