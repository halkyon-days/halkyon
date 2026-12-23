import 'dart:typed_data';

import 'package:halkyone_taygete_flutter/src/feature/plan/model/plan.dart';
import 'package:halkyone_taygete_flutter/src/feature/workout/data/workout_export.dart';
import 'package:halkyone_taygete_flutter/src/feature/workout/model/workout.dart';

/// FIT's epoch: 31 Dec 1989, 00:00 UTC.
final _epoch = DateTime.utc(1989, 12, 31);

/// [time] in FIT's seconds.
int fitTime(DateTime time) => time.toUtc().difference(_epoch).inSeconds;

/// A field's base type in FIT: its number, its size and its invalid value,
/// written for a field that has none.
enum FitBase(final int id, final int size, final int invalid) {
  enum8(0x00, 1, 0xFF),
  uint8(0x02, 1, 0xFF),
  uint16(0x84, 2, 0xFFFF),
  sint32(0x85, 4, 0x7FFFFFFF),
  uint32(0x86, 4, 0xFFFFFFFF),
}

/// FIT's CRC-16 of [bytes], as its SDK works it out.
int fitCrc(List<int> bytes, [int start = 0]) {
  const table = [
    0x0000, 0xCC01, 0xD801, 0x1400, 0xF001, 0x3C00, 0x2800, 0xE401, //
    0xA001, 0x6C00, 0x7800, 0xB401, 0x5000, 0x9C01, 0x8801, 0x4400,
  ];
  var crc = start;
  for (final byte in bytes) {
    var tmp = table[crc & 0xF];
    crc = (crc >> 4) & 0x0FFF;
    crc = crc ^ tmp ^ table[byte & 0xF];
    tmp = table[crc & 0xF];
    crc = (crc >> 4) & 0x0FFF;
    crc = crc ^ tmp ^ table[(byte >> 4) & 0xF];
  }
  return crc;
}

/// Writes a FIT file (the Garmin FIT SDK's protocol 1.0, little-endian):
/// each message type defined once under its local number, its messages
/// after; [finish] puts the header and the CRC around them.
class FitWriter() {
  final _data = BytesBuilder();
  final _fields = <int, List<FitBase>>{};

  /// Defines local message [local] as the global message [global] with
  /// [fields], each its number and base type.
  void define(int local, int global, List<(int, FitBase)> fields) {
    _data
      ..addByte(0x40 | local)
      ..addByte(0)
      // Little-endian.
      ..addByte(0)
      ..add(_bytes(global, 2))
      ..addByte(fields.length);
    for (final (number, base) in fields) {
      _data.add([number, base.size, base.id]);
    }
    _fields[local] = [for (final (_, base) in fields) base];
  }

  /// A message of local type [local], its [values] in its fields' order;
  /// null is the field's invalid value.
  void write(int local, List<int?> values) {
    final fields = _fields[local]!;
    assert(values.length == fields.length, 'A value for each field');
    _data.addByte(local);
    for (final (i, base) in fields.indexed) {
      _data.add(_bytes(values[i] ?? base.invalid, base.size));
    }
  }

  Uint8List finish() {
    final data = _data.takeBytes();
    final header = BytesBuilder()
      ..addByte(14)
      ..addByte(0x10)
      // Profile 21.00.
      ..add(_bytes(2100, 2))
      ..add(_bytes(data.length, 4))
      ..add('.FIT'.codeUnits);
    final head = header.takeBytes();
    final file = BytesBuilder()
      ..add(head)
      ..add(_bytes(fitCrc(head), 2))
      ..add(data);
    final body = file.takeBytes();
    return (BytesBuilder()
          ..add(body)
          ..add(_bytes(fitCrc(body), 2)))
        .takeBytes();
  }

  static List<int> _bytes(int value, int size) => [
    for (var i = 0; i < size; i++) (value >> (8 * i)) & 0xFF,
  ];
}

/// [track] as a FIT activity file (D49): its file ID, a record each point,
/// the timer's events at the start, each pause and the end, a lap each with
/// its step's intensity, one session and the activity, as Garmin's devices
/// write them; a run's cadence in strides, positions in semicircles,
/// distances in centimetres, times in milliseconds.
Uint8List fitOf(WorkoutContent content, ExportTrack track) {
  final (sport, subSport) = switch (content.activity) {
    Activity.running => (1, 0),
    Activity.cycling => (2, 0),
    // Cycling, indoor cycling (D66).
    Activity.indoorCycling => (2, 6),
    Activity.walking => (11, 0),
    Activity.hiking => (17, 0),
    Activity.indoorRowing => (15, 14),
    // Training, strength training (ADR 0035, D6).
    Activity.strength => (10, 20),
    Activity.other => (0, 0),
  };
  int semicircles(int e7) => (e7 / 1e7 * 2147483648 / 180).round();
  ({int? average, int? max}) heartOf(DateTime from, DateTime to) {
    final rates = [
      for (final point in track.points)
        if (!point.time.isBefore(from) && !point.time.isAfter(to)) ?point.bpm,
    ];
    if (rates.isEmpty) {
      return (average: null, max: null);
    }
    return (
      average: (rates.reduce((a, b) => a + b) / rates.length).round(),
      max: rates.reduce((a, b) => a > b ? a : b),
    );
  }

  final start = fitTime(content.startedAt);
  final end = fitTime(content.endedAt);
  final writer = FitWriter()
    ..define(0, 0, [
      (0, FitBase.enum8),
      (1, FitBase.uint16),
      (2, FitBase.uint16),
      (4, FitBase.uint32),
    ])
    // An activity, by a development manufacturer.
    ..write(0, [4, 255, 0, start])
    ..define(1, 21, [
      (253, FitBase.uint32),
      (0, FitBase.enum8),
      (1, FitBase.enum8),
    ])
    // The timer started.
    ..write(1, [start, 0, 0])
    ..define(2, 20, [
      (253, FitBase.uint32),
      (0, FitBase.sint32),
      (1, FitBase.sint32),
      (2, FitBase.uint16),
      (3, FitBase.uint8),
      (4, FitBase.uint8),
      (5, FitBase.uint32),
      (7, FitBase.uint16),
    ]);
  final pauses = [...track.pauses];
  for (final point in track.points) {
    while (pauses.isNotEmpty && !pauses.first.time.isAfter(point.time)) {
      final pause = pauses.removeAt(0);
      // The timer stopped (stop all), or started again.
      final type = pause.paused ? 4 : 0;
      writer.write(1, [fitTime(pause.time), 0, type]);
    }
    writer.write(2, [
      fitTime(point.time),
      switch (point.latE7) {
        final lat? => semicircles(lat),
        null => null,
      },
      switch (point.lonE7) {
        final lon? => semicircles(lon),
        null => null,
      },
      switch (point.altitude) {
        final metres? => ((metres + 500) * 5).round().clamp(0, 0xFFFE),
        null => null,
      },
      point.bpm?.clamp(0, 254),
      point.cadence?.clamp(0, 254),
      switch (point.metres) {
        final metres? => (metres * 100).round(),
        null => null,
      },
      point.watts?.clamp(0, 0xFFFE),
    ]);
  }
  writer
    ..write(1, [end, 0, 4])
    ..define(3, 19, [
      (253, FitBase.uint32),
      (0, FitBase.enum8),
      (1, FitBase.enum8),
      (2, FitBase.uint32),
      (7, FitBase.uint32),
      (8, FitBase.uint32),
      (9, FitBase.uint32),
      (15, FitBase.uint8),
      (16, FitBase.uint8),
      (23, FitBase.enum8),
      (24, FitBase.enum8),
      (25, FitBase.enum8),
    ]);
  for (final (index, lap) in track.laps.indexed) {
    final heart = heartOf(lap.start, lap.end);
    writer.write(3, [
      fitTime(lap.end),
      // A lap's stop.
      9,
      1,
      fitTime(lap.start),
      lap.end.difference(lap.start).inMilliseconds,
      lap.movingTime.inMilliseconds,
      switch (lap.metres) {
        final metres? => metres * 100,
        null => null,
      },
      heart.average,
      heart.max,
      switch (lap.kind) {
        StepKind.recovery => 1,
        StepKind.warmUp => 2,
        StepKind.coolDown => 3,
        StepKind.work || null => 0,
      },
      // Ended by hand, the last by the session's end.
      if (index == track.laps.length - 1) 7 else 0,
      sport,
    ]);
  }
  final heart = heartOf(content.startedAt, content.endedAt);
  final timer =
      (content.movingTime ?? content.endedAt.difference(content.startedAt))
          .inMilliseconds;
  final local = end + content.startedAt.toLocal().timeZoneOffset.inSeconds;
  writer
    ..define(4, 18, [
      (253, FitBase.uint32),
      (0, FitBase.enum8),
      (1, FitBase.enum8),
      (2, FitBase.uint32),
      (5, FitBase.enum8),
      (6, FitBase.enum8),
      (7, FitBase.uint32),
      (8, FitBase.uint32),
      (9, FitBase.uint32),
      (16, FitBase.uint8),
      (17, FitBase.uint8),
      (25, FitBase.uint16),
      (26, FitBase.uint16),
    ])
    ..write(4, [
      end,
      // The session's stop.
      8,
      1,
      start,
      sport,
      subSport,
      content.endedAt.difference(content.startedAt).inMilliseconds,
      timer,
      switch (content.distanceMetres) {
        final metres? => metres * 100,
        null => null,
      },
      heart.average,
      heart.max,
      0,
      track.laps.length,
    ])
    ..define(5, 34, [
      (253, FitBase.uint32),
      (0, FitBase.uint32),
      (1, FitBase.uint16),
      (2, FitBase.enum8),
      (3, FitBase.enum8),
      (4, FitBase.enum8),
      (5, FitBase.uint32),
    ])
    // One session, made by hand; the activity's stop.
    ..write(5, [end, timer, 1, 0, 26, 1, local]);
  return writer.finish();
}
