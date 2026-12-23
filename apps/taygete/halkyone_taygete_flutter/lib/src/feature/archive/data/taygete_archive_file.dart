import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:halkyone_taygete_flutter/src/feature/archive/model/taygete_archive.dart';
import 'package:halkyone_taygete_flutter/src/feature/day/data/day_payload.dart';
import 'package:halkyone_taygete_flutter/src/feature/day/model/day.dart';
import 'package:halkyone_taygete_flutter/src/feature/equipment/data/place_payload.dart';
import 'package:halkyone_taygete_flutter/src/feature/plan/data/plan_payload.dart';
import 'package:halkyone_taygete_flutter/src/feature/profile/data/profile_payload.dart';
import 'package:halkyone_taygete_flutter/src/feature/route/data/route_payload.dart';
import 'package:halkyone_taygete_flutter/src/feature/strength/data/strength_payload.dart';
import 'package:halkyone_taygete_flutter/src/feature/weight/data/weight_payload.dart';
import 'package:halkyone_taygete_flutter/src/feature/workout/data/series_payload.dart';
import 'package:halkyone_taygete_flutter/src/feature/workout/data/workout_payload.dart';

/// What an archive's `taygete.json` names itself.
const taygeteArchiveFormat = 'taygete.all';

/// The version of the archive this app writes and reads (ADR 0075, D3).
/// Each record in it is its synced payload's JSON, which names its own
/// schema, so a record changing its schema needs no new version here.
const taygeteArchiveVersion = 1;

/// The file holding everything but the series and the heart rates.
const _index = 'taygete.json';

/// Where the chunk [n] of the workout [id]'s series is.
String _seriesPath(String id, int n) =>
    'series/$id/${n.toString().padLeft(4, '0')}';

/// Where the heart rate of the day [date] is.
String _heartPath(DateTime date) => 'heart/${dayKey(date)}';

Map<String, Object?> _json(ByteData payload) =>
    jsonDecode(utf8.decode(Uint8List.sublistView(payload)))
        as Map<String, Object?>;

ByteData _payload(Map<String, Object?> json) =>
    ByteData.sublistView(Uint8List.fromList(utf8.encode(jsonEncode(json))));

/// [archive] as a `.zip` (ADR 0075, D3), laid out as Myrmex's (ADR 0052,
/// D17): `taygete.json`, each record as its synced payload's JSON, and what
/// is large beside it as the app encodes it, gzipped already and so stored
/// as it is: a workout's series at `series/<workout>/<n>`, a day's heart
/// rate at `heart/<date>`.
Uint8List zipTaygeteArchive(TaygeteArchive archive) {
  final files = <String, Uint8List>{};
  String kept(String path, ByteData bytes) {
    files[path] = Uint8List.sublistView(bytes);
    return path;
  }

  List<Map<String, Object?>> rows<T>(
    List<Archived<T>> records,
    ByteData Function(T) encode,
  ) => [
    for (final (:id, :content) in records)
      {'id': id, 'payload': _json(encode(content))},
  ];
  final index = {
    'format': taygeteArchiveFormat,
    'version': taygeteArchiveVersion,
    if (archive.profile case final profile?)
      'profile': _json(encodeProfile(profile)),
    'workouts': [
      for (final (:id, :content, :series) in archive.workouts)
        {
          'id': id,
          'payload': _json(encodeWorkout(content)),
          'series': [
            for (final (n, chunk) in series.indexed)
              kept(_seriesPath(id, n), encodeSeries(chunk)),
          ],
        },
    ],
    'days': [
      for (final (:day, :heart) in archive.days)
        {
          'payload': _json(encodeDayRecord(day)),
          if (heart.isNotEmpty)
            'heart': kept(_heartPath(day.date), encodeHeart(heart)),
        },
    ],
    'nights': [
      for (final night in archive.nights)
        {'payload': _json(encodeNightRecord(night))},
    ],
    'weights': rows(archive.weights, encodeWeight),
    'plans': rows(archive.plans, encodePlan),
    'routes': rows(archive.routes, encodeRouteRecord),
    'places': rows(archive.places, encodePlace),
    'strengthPlans': rows(archive.strengthPlans, encodeStrengthPlan),
  };
  final zip = Archive()
    ..add(
      ArchiveFile.bytes(
        _index,
        utf8.encode(const JsonEncoder.withIndent('  ').convert(index)),
      ),
    );
  for (final MapEntry(:key, :value) in files.entries) {
    zip.add(ArchiveFile.bytes(key, value)..compression = CompressionType.none);
  }
  return ZipEncoder().encodeBytes(zip);
}

/// The archive [bytes] hold, read whole (ADR 0075, D5); throws
/// [ArchiveRefused] where it isn't one, doesn't read here in every part, or
/// lacks a file it names.
TaygeteArchive readTaygeteArchive(Uint8List bytes) {
  final Map<String, Uint8List> contents;
  final Map<String, Object?> index;
  try {
    contents = {
      for (final file in ZipDecoder().decodeBytes(bytes).files)
        if (file.isFile) file.name: file.content,
    };
    index = jsonDecode(utf8.decode(contents[_index]!)) as Map<String, Object?>;
  } on Object {
    throw const ArchiveRefused(ArchiveRefusal.notAnArchive);
  }
  if (index['format'] != taygeteArchiveFormat) {
    throw const ArchiveRefused(ArchiveRefusal.notAnArchive);
  }
  if (index['version'] case final int version
      when version > taygeteArchiveVersion) {
    throw const ArchiveRefused(ArchiveRefusal.unreadable);
  }

  const unreadable = ArchiveRefused(ArchiveRefusal.unreadable);
  // What its app's decoder makes of a payload's JSON: of a newer schema, or
  // not read, and the archive is refused.
  T read<T>(Object? payload, T? Function(ByteData) decode) => switch (payload) {
    final Map<String, Object?> json =>
      decode(_payload(json)) ?? (throw unreadable),
    _ => throw unreadable,
  };
  // What its app's decoder makes of the file a record names.
  T file<T>(Object? path, T? Function(ByteData) decode) {
    if (path is! String) {
      throw unreadable;
    }
    final bytes = contents[path];
    if (bytes == null) {
      throw const ArchiveRefused(ArchiveRefusal.fileMissing);
    }
    return decode(ByteData.sublistView(bytes)) ?? (throw unreadable);
  }

  List<Map<String, Object?>> rows(String key) => switch (index[key]) {
    null => const [],
    final List<Object?> rows => [
      for (final row in rows)
        if (row case final Map<String, Object?> row) row else throw unreadable,
    ],
    _ => throw unreadable,
  };
  String idOf(Map<String, Object?> row) => switch (row['id']) {
    final String id when id.isNotEmpty && !id.contains('/') => id,
    _ => throw unreadable,
  };
  List<Archived<T>> records<T>(String key, T? Function(ByteData) decode) => [
    for (final row in rows(key))
      (id: idOf(row), content: read(row['payload'], decode)),
  ];

  return (
    profile: switch (index['profile']) {
      null => null,
      final payload => read(payload, decodeProfile),
    },
    workouts: [
      for (final row in rows('workouts'))
        (
          id: idOf(row),
          content: read(row['payload'], decodeWorkout),
          series: switch (row['series']) {
            null => const [],
            final List<Object?> paths => [
              for (final path in paths) file(path, decodeSeries),
            ],
            _ => throw unreadable,
          },
        ),
    ],
    days: [
      for (final row in rows('days'))
        (
          day: read(row['payload'], decodeDayRecord),
          heart: switch (row['heart']) {
            null => const <HeartRun>[],
            final path => file(path, decodeHeart),
          },
        ),
    ],
    nights: [
      for (final row in rows('nights')) read(row['payload'], decodeNightRecord),
    ],
    weights: records('weights', decodeWeight),
    plans: records('plans', decodePlan),
    routes: records('routes', decodeRouteRecord),
    places: records('places', decodePlace),
    strengthPlans: records('strengthPlans', decodeStrengthPlan),
  );
}
