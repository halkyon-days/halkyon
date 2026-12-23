import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_taygete_flutter/src/feature/map/data/map_source_repository.dart';
import 'package:halkyone_taygete_flutter/src/feature/map/model/map_source.dart';
import 'package:path/path.dart' as p;

/// The instance's map source, remembered for a map drawn offline (ADR 0030,
/// D22, D45).
void main() {
  late Directory folder;
  const source = MapSource(
    name: 'OpenFreeMap',
    styleUrl: 'https://tiles.openfreemap.org/styles/liberty',
    attribution: 'OpenFreeMap © OpenMapTiles Data from OpenStreetMap',
  );

  setUp(() => folder = Directory.systemTemp.createTempSync('map_source'));
  tearDown(() => folder.deleteSync(recursive: true));

  test('the source asked once online is the source offline, the app '
      'opened again', () async {
    final kept = File(p.join(folder.path, 'map_source.json'));
    expect(
      await MapSourceRepository(_Gateway(source), kept: kept).source(),
      source,
    );
    expect(
      await MapSourceRepository(_Gateway(null), kept: kept).source(),
      source,
    );
  });

  test('none offline where none was ever asked', () async {
    final kept = File(p.join(folder.path, 'map_source.json'));
    expect(
      await MapSourceRepository(_Gateway(null), kept: kept).source(),
      null,
    );
    expect(await MapSourceRepository(_Gateway(null)).source(), null);
  });
}

class _Gateway(final MapSource? _source) implements MapSourceGateway {
  @override
  Future<MapSource> source() async => _source ?? (throw StateError('offline'));
}
