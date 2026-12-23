import 'dart:convert';
import 'dart:developer';
import 'dart:io';

import 'package:halkyone_taygete_flutter/src/feature/map/model/map_source.dart';

/// Asks the instance for its map source (ADR 0030, D22).
abstract interface class MapSourceGateway() {
  Future<MapSource> source();
}

/// The instance's map source, asked once it is needed and kept while the
/// person's app runs; asked again after a failure (offline, say), and then
/// the one last asked where it is remembered in [_kept] (D45: a route's
/// map offline needs its source).
class MapSourceRepository(
  final MapSourceGateway _gateway, {
  final File? _kept,
}) {
  MapSource? _source;

  /// The map source; null where the instance can't be asked now and none is
  /// remembered.
  Future<MapSource?> source() async {
    if (_source case final source?) {
      return source;
    }
    try {
      final source = _source = await _gateway.source();
      try {
        await _kept?.writeAsString(jsonEncode(source.toJson()));
      } on FileSystemException catch (error) {
        log('The map source not kept: ${error.message}', name: 'Map');
      }
      return source;
    } on Object catch (error) {
      log('The map source not asked: ${error.runtimeType}', name: 'Map');
      return await _remembered();
    }
  }

  Future<MapSource?> _remembered() async {
    try {
      if (_kept case final file? when file.existsSync()) {
        return MapSource.fromJson(
          jsonDecode(await file.readAsString()) as Map<String, dynamic>,
        );
      }
    } on Object catch (error) {
      log('No map source remembered: ${error.runtimeType}', name: 'Map');
    }
    return null;
  }
}
