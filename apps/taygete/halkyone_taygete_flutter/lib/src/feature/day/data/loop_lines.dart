import 'dart:convert';
import 'dart:developer';

import 'package:halkyone_taygete_flutter/src/feature/day/model/day.dart';
import 'package:halkyone_taygete_flutter/src/feature/day/model/loop_session.dart';

/// What reads of the Loop brought (ADR 0030, D37): the lines `LoopDays.kt`
/// makes, from the method channel or the background job's file, sorted by
/// date; a later line of a kind and date in place of an earlier one.
final class LoopLines() {
  /// The dates each read was made on, by the band's calendar.
  final reads = <DateTime>[];

  /// Each day's summary: a [DayContent] with nothing of its night yet.
  final summaries = <DateTime, DayContent>{};
  final hearts = <DateTime, List<HeartRun>>{};
  final nights = <DateTime, NightContent>{};
  final recharges = <DateTime, Recharge>{};
  final skins = <DateTime, List<(Duration, double)>>{};

  /// The training sessions the band recorded (D39), by their ID.
  final sessions = <String, LoopSession>{};

  /// Whether nothing but reads came.
  bool get isEmpty =>
      summaries.isEmpty &&
      hearts.isEmpty &&
      nights.isEmpty &&
      recharges.isEmpty &&
      skins.isEmpty &&
      sessions.isEmpty;

  /// Every date a day's row is written for: a night and a session have rows
  /// of their own.
  Set<DateTime> get dates => {
    ...summaries.keys,
    ...hearts.keys,
    ...recharges.keys,
    ...skins.keys,
  };

  /// The last date every one of whose days a read has seen whole: the day
  /// before the latest read's; null without a read.
  DateTime? get completeUntil => reads.isEmpty
      ? null
      : reads
            .reduce((a, b) => a.isAfter(b) ? a : b)
            .subtract(const Duration(days: 1));

  /// Takes [line], one of `LoopDays.kt`'s; one it can't read is skipped.
  void add(Object? line) {
    if (line is! Map) {
      return;
    }
    final json = line.cast<String, Object?>();
    if (json['kind'] == 'read') {
      if (dateOfKey(json['on']) case final on?) {
        reads.add(on);
      }
      return;
    }
    final date = dateOfKey(json['date']);
    if (date == null) {
      return;
    }
    switch (json['kind']) {
      case 'summary':
        summaries[date] = _summaryOf(date, json);
      case 'heart':
        hearts[date] = [
          for (final run in _list(json['runs']))
            if (run is Map && run['at'] is int)
              HeartRun(
                at: Duration(seconds: run['at']! as int),
                trigger: _triggers[run['trigger']] ?? HeartTrigger.unknown,
                // What the band couldn't read is none, in its place (D65).
                bpm: [
                  for (final bpm in _list(run['bpm']))
                    if (bpm is num) heartRateOrNone(bpm.round()),
                ],
              ),
        ];
      case 'sleep':
        nights[date] = _nightOf(date, json);
      case 'recharge':
        recharges[date] = Recharge(
          ansStatus: _double(json['ansStatus']),
          recovery: _int(json['recovery']),
          recoverySubLevel: _int(json['recoverySubLevel']),
          ansRate: _int(json['ansRate']),
          rri: _int(json['rri']),
          rmssd: _int(json['rmssd']),
          breathInterval: _int(json['breathInterval']),
          baselineRri: _int(json['baselineRri']),
          baselineRriSd: _int(json['baselineRriSd']),
          baselineRmssd: _int(json['baselineRmssd']),
          baselineRmssdSd: _int(json['baselineRmssdSd']),
          baselineBreathInterval: _int(json['baselineBreathInterval']),
          baselineBreathIntervalSd: _int(json['baselineBreathIntervalSd']),
        );
      case 'session':
        if (_sessionOf(date, json) case final session?) {
          sessions[session.id] = session;
        }
      case 'skin':
        skins[date] = skinInOrder([
          for (final sample in _list(json['samples']))
            if (sample case [final num ms, final num celsius])
              (Duration(milliseconds: ms.round()), celsius.toDouble()),
        ]);
    }
  }

  /// Takes the background job's file, a line of JSON each; a line it can't
  /// read (one cut off as the phone died) is skipped.
  void addText(String text) {
    for (final line in const LineSplitter().convert(text)) {
      if (line.trim().isEmpty) {
        continue;
      }
      try {
        add(jsonDecode(line));
      } on FormatException {
        log('A line of the Loop not read', name: 'Loop');
      }
    }
  }
}

const _triggers = {
  'timed': HeartTrigger.timed,
  'low_activity': HeartTrigger.lowActivity,
  'high_activity': HeartTrigger.highActivity,
  'manual': HeartTrigger.manual,
};

const _states = {
  'wake': SleepState.wake,
  'rem': SleepState.rem,
  'nonrem12': SleepState.light,
  'nonrem3': SleepState.deep,
};

const _ratings = {
  'poorly': SleepRating.poorly,
  'somewhat_poorly': SleepRating.somewhatPoorly,
  'neither_poorly_nor_well': SleepRating.neither,
  'somewhat_well': SleepRating.somewhatWell,
  'well': SleepRating.well,
};

const _classes = {
  'nonWear': ActivityClass.nonWear,
  'sleep': ActivityClass.sleep,
  'sedentary': ActivityClass.sedentary,
  'light': ActivityClass.light,
  'continuousModerate': ActivityClass.continuousModerate,
  'intermittentModerate': ActivityClass.intermittentModerate,
  'continuousVigorous': ActivityClass.continuousVigorous,
  'intermittentVigorous': ActivityClass.intermittentVigorous,
};

DayContent _summaryOf(DateTime date, Map<String, Object?> json) => DayContent(
  date: date,
  steps: _int(json['steps']),
  metres: _double(json['metres']),
  activityCalories: _int(json['activityCalories']),
  trainingCalories: _int(json['trainingCalories']),
  bmrCalories: _int(json['bmrCalories']),
  goal: _double(json['goal']),
  achieved: _double(json['achieved']),
  times: {
    if (json['times'] case final Map<Object?, Object?> times)
      for (final MapEntry(:key, :value) in times.entries)
        if ((_classes[key], value) case (final kind?, final int seconds))
          kind: Duration(seconds: seconds),
  },
);

NightContent _nightOf(DateTime date, Map<String, Object?> json) => NightContent(
  date: date,
  start: _time(json['start']),
  end: _time(json['end']),
  goalMinutes: _int(json['goalMinutes']),
  phases: [
    for (final phase in _list(json['phases']))
      if (phase case [final int seconds, final String state])
        (Duration(seconds: seconds), _states[state] ?? SleepState.unknown),
  ],
  cycles: [
    for (final cycle in _list(json['cycles']))
      if (cycle case [final int seconds, final num depth])
        (Duration(seconds: seconds), depth.toDouble()),
  ],
  rating: _ratings[json['rating']],
  batteryRanOut: json['batteryRanOut'] as bool?,
  skinCelsius: _double(json['skinCelsius']),
  skinDeviation: _double(json['skinDeviation']),
);

LoopSession? _sessionOf(DateTime date, Map<String, Object?> json) {
  final id = json['id'];
  final start = _time(json['start']);
  final seconds = json['seconds'];
  if (id is! String || start == null || seconds is! num || seconds <= 0) {
    return null;
  }
  final interval = json['interval'];
  return LoopSession(
    id: id,
    date: date,
    start: start,
    duration: Duration(milliseconds: (seconds * 1000).round()),
    sport: _int(json['sport']),
    calories: _int(json['calories']),
    metres: _double(json['metres']),
    ascent: _double(json['ascent']),
    interval: interval is num && interval > 0
        ? Duration(milliseconds: (interval * 1000).round())
        : null,
    heart: [
      for (final bpm in _list(json['heart']))
        if (bpm is num && bpm > 0) bpm.round() else null,
    ],
  );
}

DateTime? _time(Object? value) =>
    value is String ? DateTime.tryParse(value)?.toUtc() : null;

List<Object?> _list(Object? value) => value is List ? value : const [];

int? _int(Object? value) => value is num ? value.round() : null;

double? _double(Object? value) => value is num ? value.toDouble() : null;
