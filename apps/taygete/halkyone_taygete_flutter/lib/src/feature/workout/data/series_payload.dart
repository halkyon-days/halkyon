import 'dart:convert';
import 'dart:developer';
import 'dart:io';
import 'dart:typed_data';

import 'package:halkyone_taygete_flutter/src/feature/workout/model/series_chunk.dart';

/// The schema of a series' payload this app writes and reads.
const seriesSchemaVersion = 1;

/// [chunk] as its row's payload, before sealing (ADR 0030, D14): JSON, the
/// times and each column as differences from the value before (a missing
/// value stays `null` and moves nothing), gzipped, since sealed bytes
/// compress no more.
ByteData encodeSeries(SeriesChunk chunk) {
  final json = {
    'schemaVersion': seriesSchemaVersion,
    'kind': chunk.kind.name,
    'start': chunk.start.toUtc().millisecondsSinceEpoch,
    'times': _differences(chunk.times),
    'columns': {
      for (final MapEntry(:key, :value) in chunk.columns.entries)
        key: _differences(value),
    },
  };
  return ByteData.sublistView(
    Uint8List.fromList(
      GZipCodec(level: 9).encode(utf8.encode(jsonEncode(json))),
    ),
  );
}

/// The chunk [payload] holds, opened; null for a blank one (a row being
/// deleted), one of a newer schema or a kind this app doesn't know, or one
/// it can't read: skipped, never read half.
SeriesChunk? decodeSeries(ByteData payload) {
  if (payload.lengthInBytes == 0) {
    return null;
  }
  try {
    final json = jsonDecode(
      utf8.decode(GZipCodec().decode(Uint8List.sublistView(payload))),
    ) as Map<String, Object?>;
    final version = json['schemaVersion']! as int;
    if (version > seriesSchemaVersion) {
      log('A series of schema $version skipped', name: 'Workouts');
      return null;
    }
    final kind = SeriesKind.values.asNameMap()[json['kind']];
    if (kind == null) {
      log('A series of kind ${json['kind']} skipped', name: 'Workouts');
      return null;
    }
    final times = _sums((json['times']! as List).cast<int?>());
    final columns = {
      for (final MapEntry(:key, :value)
          in (json['columns']! as Map<String, Object?>).entries)
        key: _sums((value! as List).cast<int?>()),
    };
    return SeriesChunk(
      kind: kind,
      start: DateTime.fromMillisecondsSinceEpoch(
        json['start']! as int,
        isUtc: true,
      ),
      times: [for (final t in times) t!],
      columns: columns,
    );
  } on Object catch (error) {
    log('A series not read: ${error.runtimeType}', name: 'Workouts');
    return null;
  }
}

/// Each value as its difference from the value before it that isn't
/// missing; the first as it is.
List<int?> _differences(List<int?> values) {
  final differences = <int?>[];
  int? last;
  for (final value in values) {
    if (value == null) {
      differences.add(null);
    } else {
      differences.add(value - (last ?? 0));
      last = value;
    }
  }
  return differences;
}

/// [_differences] undone.
List<int?> _sums(List<int?> differences) {
  var last = 0;
  return [
    for (final difference in differences)
      if (difference == null) null else last += difference,
  ];
}
