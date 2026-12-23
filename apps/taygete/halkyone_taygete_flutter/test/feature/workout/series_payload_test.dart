import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_taygete_flutter/src/feature/workout/data/series_payload.dart';
import 'package:halkyone_taygete_flutter/src/feature/workout/model/series_chunk.dart';

void main() {
  final start = DateTime.utc(2026, 10, 28, 7, 30);

  /// Ten minutes of a run at one fix a second, as a phone records them:
  /// latitude and longitude in 1e-7 degrees, altitude and accuracy in
  /// centimetres, the altitude missing now and then.
  SeriesChunk run() => SeriesChunk(
    kind: SeriesKind.position,
    start: start,
    times: [for (var i = 0; i < 600; i++) i * 1000 + (i % 3) * 7],
    columns: {
      'lat': [for (var i = 0; i < 600; i++) 525200000 + i * 27 - (i % 5)],
      'lon': [for (var i = 0; i < 600; i++) 134050000 - i * 31 + (i % 4)],
      'alt': [
        for (var i = 0; i < 600; i++)
          if (i % 50 == 7) null else 3400 + i % 13,
      ],
      'acc': [for (var i = 0; i < 600; i++) 300 + (i % 9) * 10],
    },
  );

  test('a chunk comes back as it was written, missing values and all', () {
    final chunk = run();

    expect(decodeSeries(encodeSeries(chunk)), chunk);
  });

  test('columns go as differences from the value before, gzipped, so ten '
      'minutes of positions take a few KB', () {
    final bytes = encodeSeries(run());
    final list = Uint8List.sublistView(bytes);

    // gzip's magic number.
    expect(list.take(2), [0x1f, 0x8b]);
    expect(bytes.lengthInBytes, lessThan(6 * 1024));

    final json = jsonDecode(
      utf8.decode(GZipCodec().decode(list)),
    ) as Map<String, Object?>;
    expect(json['schemaVersion'], 1);
    expect(json['kind'], 'position');
    final lat = (json['columns']! as Map<String, Object?>)['lat']! as List;
    expect(lat.take(3), [525200000, 26, 26]);
  });

  test("a missing value doesn't move the value the next one differs from", () {
    final chunk = SeriesChunk(
      kind: SeriesKind.heartRate,
      start: start,
      times: [0, 1000, 2000, 3000],
      columns: {
        'bpm': [120, null, 125, 124],
      },
    );
    final list = Uint8List.sublistView(encodeSeries(chunk));
    final json = jsonDecode(
      utf8.decode(GZipCodec().decode(list)),
    ) as Map<String, Object?>;

    expect((json['columns']! as Map<String, Object?>)['bpm'], [
      120,
      null,
      5,
      -1,
    ]);
    expect(decodeSeries(encodeSeries(chunk)), chunk);
  });

  test("a chunk of a newer schema, a kind this app doesn't know, a blank "
      'payload or one that is no gzip is skipped, never read half', () {
    ByteData gzipped(Map<String, Object?> json) => ByteData.sublistView(
      Uint8List.fromList(GZipCodec().encode(utf8.encode(jsonEncode(json)))),
    );

    expect(
      decodeSeries(
        gzipped({
          'schemaVersion': 2,
          'kind': 'position',
          'start': 0,
          'times': <int>[],
          'columns': <String, Object?>{},
        }),
      ),
      isNull,
    );
    expect(
      decodeSeries(
        gzipped({
          'schemaVersion': 1,
          'kind': 'oxygen',
          'start': 0,
          'times': <int>[],
          'columns': <String, Object?>{},
        }),
      ),
      isNull,
    );
    expect(decodeSeries(ByteData(0)), isNull);
    expect(
      decodeSeries(ByteData.sublistView(Uint8List.fromList([1, 2, 3]))),
      isNull,
    );
  });

  test('a series is cut into chunks of at most 10 minutes, each starting at '
      'its first sample', () {
    final times = [for (var s = 0; s < 25 * 60; s += 5) s * 1000];
    final chunks = chunksOf(
      SeriesKind.heartRate,
      start: start,
      times: times,
      columns: {
        'bpm': [for (var i = 0; i < times.length; i++) 100 + i % 40],
      },
    );

    expect(chunks.map((chunk) => chunk.times.length), [120, 120, 60]);
    expect(chunks[1].start, start.add(const Duration(minutes: 10)));
    expect(chunks[1].times.first, 0);
    expect(chunks[2].columns['bpm']!.first, 100 + 240 % 40);
    expect(
      [for (final chunk in chunks) ...chunk.absoluteTimes],
      [for (final t in times) start.add(Duration(milliseconds: t))],
    );
  });
}
