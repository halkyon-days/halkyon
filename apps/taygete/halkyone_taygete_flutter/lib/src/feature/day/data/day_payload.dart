import 'dart:convert';
import 'dart:developer';
import 'dart:io';
import 'dart:typed_data';

import 'package:halkyone_taygete_flutter/src/feature/day/model/day.dart';

/// The schema of a day's, a night's and a day's heart rate's payloads this
/// app writes and reads.
const daySchemaVersion = 1;

/// [day] as its row's payload, before sealing (ADR 0030, D37): JSON, times
/// in seconds (a skin sample's in milliseconds, as the band gives it),
/// gzipped.
ByteData encodeDay(DayContent day) => _gzipped(_dayJson(day));

/// [day] as an archive's record (ADR 0075, D3): the JSON of [encodeDay], not
/// gzipped, as the archive is a ZIP file itself.
ByteData encodeDayRecord(DayContent day) => _plain(_dayJson(day));

Map<String, Object?> _dayJson(DayContent day) => {
  'schemaVersion': daySchemaVersion,
  'date': dayKey(day.date),
  'steps': ?day.steps,
  'metres': ?day.metres,
  'activityCalories': ?day.activityCalories,
  'trainingCalories': ?day.trainingCalories,
  'bmrCalories': ?day.bmrCalories,
  'goal': ?day.goal,
  'achieved': ?day.achieved,
  if (day.times.isNotEmpty)
    'times': {
      for (final MapEntry(:key, :value) in day.times.entries)
        key.name: value.inSeconds,
    },
  if (day.recharge case final recharge?)
    'recharge': {
      'ansStatus': ?recharge.ansStatus,
      'recovery': ?recharge.recovery,
      'recoverySubLevel': ?recharge.recoverySubLevel,
      'ansRate': ?recharge.ansRate,
      'rri': ?recharge.rri,
      'rmssd': ?recharge.rmssd,
      'breathInterval': ?recharge.breathInterval,
      'baselineRri': ?recharge.baselineRri,
      'baselineRriSd': ?recharge.baselineRriSd,
      'baselineRmssd': ?recharge.baselineRmssd,
      'baselineRmssdSd': ?recharge.baselineRmssdSd,
      'baselineBreathInterval': ?recharge.baselineBreathInterval,
      'baselineBreathIntervalSd': ?recharge.baselineBreathIntervalSd,
    },
  if (day.skin.isNotEmpty)
    'skin': [
      for (final (at, celsius) in day.skin) [at.inMilliseconds, celsius],
    ],
};

/// The day [payload] holds, opened; null for a blank one (a row being
/// deleted), one of a newer schema, or one it can't read.
DayContent? decodeDay(ByteData payload) => _read(payload, 'day', _dayOf);

/// The day an archive's record holds ([encodeDayRecord]);
/// null as for [decodeDay].
DayContent? decodeDayRecord(ByteData payload) =>
    _read(payload, 'day', _dayOf, gzipped: false);

DayContent _dayOf(Map<String, Object?> json) {
  final date = dateOfKey(json['date'])!;
  return DayContent(
    date: date,
    steps: json['steps'] as int?,
    metres: _double(json['metres']),
    activityCalories: json['activityCalories'] as int?,
    trainingCalories: json['trainingCalories'] as int?,
    bmrCalories: json['bmrCalories'] as int?,
    goal: _double(json['goal']),
    achieved: _double(json['achieved']),
    times: {
      if (json['times'] case final Map<String, Object?> times)
        for (final MapEntry(:key, :value) in times.entries)
          if ((ActivityClass.values.asNameMap()[key], value) case (
            final kind?,
            final int seconds,
          ))
            kind: Duration(seconds: seconds),
    },
    recharge: switch (json['recharge']) {
      final Map<String, Object?> r => Recharge(
        ansStatus: _double(r['ansStatus']),
        recovery: r['recovery'] as int?,
        recoverySubLevel: r['recoverySubLevel'] as int?,
        ansRate: r['ansRate'] as int?,
        rri: r['rri'] as int?,
        rmssd: r['rmssd'] as int?,
        breathInterval: r['breathInterval'] as int?,
        baselineRri: r['baselineRri'] as int?,
        baselineRriSd: r['baselineRriSd'] as int?,
        baselineRmssd: r['baselineRmssd'] as int?,
        baselineRmssdSd: r['baselineRmssdSd'] as int?,
        baselineBreathInterval: r['baselineBreathInterval'] as int?,
        baselineBreathIntervalSd: r['baselineBreathIntervalSd'] as int?,
      ),
      _ => null,
    },
    // In order also where a day was kept before it was sorted (D65).
    skin: skinInOrder([
      for (final sample in _list(json['skin']))
        if (sample case [final int ms, final num celsius])
          (Duration(milliseconds: ms), celsius.toDouble()),
    ]),
  );
}

/// [night] as its row's payload, before sealing: as [encodeDay], its start
/// and end in UTC milliseconds.
ByteData encodeNight(NightContent night) => _gzipped(_nightJson(night));

/// [night] as an archive's record, as [encodeDayRecord].
ByteData encodeNightRecord(NightContent night) => _plain(_nightJson(night));

Map<String, Object?> _nightJson(NightContent night) => {
  'schemaVersion': daySchemaVersion,
  'date': dayKey(night.date),
  'start': ?night.start?.toUtc().millisecondsSinceEpoch,
  'end': ?night.end?.toUtc().millisecondsSinceEpoch,
  'goalMinutes': ?night.goalMinutes,
  if (night.phases.isNotEmpty)
    'phases': [
      for (final (at, state) in night.phases) [at.inSeconds, state.name],
    ],
  if (night.cycles.isNotEmpty)
    'cycles': [
      for (final (at, depth) in night.cycles) [at.inSeconds, depth],
    ],
  'rating': ?night.rating?.name,
  'batteryRanOut': ?night.batteryRanOut,
  'skinCelsius': ?night.skinCelsius,
  'skinDeviation': ?night.skinDeviation,
};

/// The night [payload] holds, opened; null as for [decodeDay]. A state this
/// app doesn't know is [SleepState.unknown], a rating left out.
NightContent? decodeNight(ByteData payload) =>
    _read(payload, 'night', _nightOf);

/// The night an archive's record holds
/// ([encodeNightRecord]); null as for [decodeDay].
NightContent? decodeNightRecord(ByteData payload) =>
    _read(payload, 'night', _nightOf, gzipped: false);

NightContent _nightOf(Map<String, Object?> json) {
  DateTime? time(String key) => switch (json[key]) {
    final int ms => DateTime.fromMillisecondsSinceEpoch(ms, isUtc: true),
    _ => null,
  };
  return NightContent(
    date: dateOfKey(json['date'])!,
    start: time('start'),
    end: time('end'),
    goalMinutes: json['goalMinutes'] as int?,
    phases: [
      for (final phase in _list(json['phases']))
        if (phase case [final int seconds, final String state])
          (
            Duration(seconds: seconds),
            SleepState.values.asNameMap()[state] ?? SleepState.unknown,
          ),
    ],
    cycles: [
      for (final cycle in _list(json['cycles']))
        if (cycle case [final int seconds, final num depth])
          (Duration(seconds: seconds), depth.toDouble()),
    ],
    rating: SleepRating.values.asNameMap()[json['rating']],
    batteryRanOut: json['batteryRanOut'] as bool?,
    skinCelsius: _double(json['skinCelsius']),
    skinDeviation: _double(json['skinDeviation']),
  );
}

/// A chunk of a day's 24/7 heart rate as its row's payload: each
/// measurement's start in seconds into the day, its trigger and samples.
ByteData encodeHeart(List<HeartRun> runs) => _gzipped({
  'schemaVersion': daySchemaVersion,
  'runs': [
    for (final run in runs) [run.at.inSeconds, run.trigger.name, run.bpm],
  ],
});

/// The measurements [payload] holds, opened; null as for [decodeDay].
List<HeartRun>? decodeHeart(ByteData payload) => _read(
  payload,
  'heart',
  (json) => [
    for (final run in _list(json['runs']))
      if (run case [
        final int seconds,
        final String trigger,
        final List<Object?> bpm,
      ])
        HeartRun(
          at: Duration(seconds: seconds),
          trigger:
              HeartTrigger.values.asNameMap()[trigger] ?? HeartTrigger.unknown,
          bpm: bpm.cast<int>(),
        ),
  ],
);

ByteData _gzipped(Map<String, Object?> json) => ByteData.sublistView(
  Uint8List.fromList(GZipCodec(level: 9).encode(utf8.encode(jsonEncode(json)))),
);

ByteData _plain(Map<String, Object?> json) =>
    ByteData.sublistView(Uint8List.fromList(utf8.encode(jsonEncode(json))));

T? _read<T>(
  ByteData payload,
  String what,
  T Function(Map<String, Object?> json) read, {
  bool gzipped = true,
}) {
  if (payload.lengthInBytes == 0) {
    return null;
  }
  try {
    final bytes = Uint8List.sublistView(payload);
    final json = jsonDecode(
      utf8.decode(gzipped ? GZipCodec().decode(bytes) : bytes),
    ) as Map<String, Object?>;
    final version = json['schemaVersion']! as int;
    if (version > daySchemaVersion) {
      log('A $what of schema $version skipped', name: 'Days');
      return null;
    }
    return read(json);
  } on Object catch (error) {
    log('A $what not read: ${error.runtimeType}', name: 'Days');
    return null;
  }
}

List<Object?> _list(Object? value) => value is List ? value : const [];

double? _double(Object? value) => value is num ? value.toDouble() : null;
