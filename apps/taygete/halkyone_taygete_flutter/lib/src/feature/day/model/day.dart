import 'package:equatable/equatable.dart';

/// Polar's classes of the time of a day, from not worn to vigorous.
enum ActivityClass() {
  nonWear,
  sleep,
  sedentary,
  light,
  continuousModerate,
  intermittentModerate,
  continuousVigorous,
  intermittentVigorous,
}

/// Nightly Recharge (ADR 0030, D37): how the autonomic nervous system
/// settled during the first hours of sleep, against the person's own
/// baseline; each figure as Polar gives it, null where it gave none.
final class const Recharge({
  /// From -10 (far below the person's usual) to +10.
  final double? ansStatus,

  /// Polar's recovery indicator, 1 to 6, with its sub-level.
  final int? recovery,
  final int? recoverySubLevel,
  final int? ansRate,

  /// The night's mean beat-to-beat interval and HRV (RMSSD), in ms, and the
  /// mean breathing interval, in ms; with their baselines and deviations.
  final int? rri,
  final int? rmssd,
  final int? breathInterval,
  final int? baselineRri,
  final int? baselineRriSd,
  final int? baselineRmssd,
  final int? baselineRmssdSd,
  final int? baselineBreathInterval,
  final int? baselineBreathIntervalSd,
}) with Equatable {
  /// The figures as they can be shown: Polar marks a figure it has none of
  /// with a value out of its range (-1 for the recovery and the intervals,
  /// -100 for the nervous system's status, 0 for a baseline not yet
  /// learnt), which were shown as the person's own until 3 Nov 2026.
  Recharge get known {
    int? interval(int? ms) => ms != null && ms > 0 ? ms : null;
    int? deviation(int? ms) => ms != null && ms >= 0 ? ms : null;
    final level = switch (recovery) {
      final level? when level >= 1 && level <= 6 => level,
      _ => null,
    };
    return Recharge(
      ansStatus: switch (ansStatus) {
        final status? when status >= -10 && status <= 10 => status,
        _ => null,
      },
      recovery: level,
      recoverySubLevel: level == null ? null : deviation(recoverySubLevel),
      ansRate: switch (ansRate) {
        final rate? when rate >= 1 => rate,
        _ => null,
      },
      rri: interval(rri),
      rmssd: interval(rmssd),
      breathInterval: interval(breathInterval),
      baselineRri: interval(baselineRri),
      baselineRriSd: deviation(baselineRriSd),
      baselineRmssd: interval(baselineRmssd),
      baselineRmssdSd: deviation(baselineRmssdSd),
      baselineBreathInterval: interval(baselineBreathInterval),
      baselineBreathIntervalSd: deviation(baselineBreathIntervalSd),
    );
  }

  /// The night's mean heart rate, from its mean beat-to-beat interval.
  int? get heartRate => switch (rri) {
    final ms? when ms > 0 => (60000 / ms).round(),
    _ => null,
  };

  @override
  List<Object?> get props => [
    ansStatus,
    recovery,
    recoverySubLevel,
    ansRate,
    rri,
    rmssd,
    breathInterval,
    baselineRri,
    baselineRriSd,
    baselineRmssd,
    baselineRmssdSd,
    baselineBreathInterval,
    baselineBreathIntervalSd,
  ];
}

/// A day as the Loop counted it (D37); what it didn't give is null.
final class const DayContent({
  /// The band's date, as UTC midnight.
  required final DateTime date,
  final int? steps,
  final double? metres,
  final int? activityCalories,
  final int? trainingCalories,
  final int? bmrCalories,

  /// The day's activity goal and how much of it was reached, in Polar's
  /// units (the reached share is their quotient).
  final double? goal,
  final double? achieved,
  final Map<ActivityClass, Duration> times = const {},

  /// The night ending this day's Nightly Recharge.
  final Recharge? recharge,

  /// Skin temperature through the day: each sample's time from the day's
  /// first and its degrees Celsius.
  final List<(Duration, double)> skin = const [],
}) with Equatable {
  /// The time moving: every class above sedentary.
  Duration get activeTime => [
    ActivityClass.light,
    ActivityClass.continuousModerate,
    ActivityClass.intermittentModerate,
    ActivityClass.continuousVigorous,
    ActivityClass.intermittentVigorous,
  ].fold(Duration.zero, (sum, kind) => sum + (times[kind] ?? Duration.zero));

  /// All calories of the day.
  int? get calories =>
      activityCalories == null &&
          trainingCalories == null &&
          bmrCalories == null
      ? null
      : (activityCalories ?? 0) + (trainingCalories ?? 0) + (bmrCalories ?? 0);

  @override
  List<Object?> get props => [
    date,
    steps,
    metres,
    activityCalories,
    trainingCalories,
    bmrCalories,
    goal,
    achieved,
    times,
    recharge,
    skin,
  ];
}

/// What a 24/7 measurement was started by.
enum HeartTrigger() {
  timed,
  lowActivity,
  highActivity,
  manual,
  unknown,
}

/// One 24/7 heart-rate measurement of the Loop's: when it began, in the
/// band's day, what started it and its samples, in beats per minute.
final class const HeartRun({
  required final Duration at,
  required final HeartTrigger trigger,
  required final List<int> bpm,
}) with Equatable {
  /// Its samples' mean, those the band couldn't read (0) left out (D65);
  /// null without one read.
  int? get mean {
    final read = bpm.where(isHeartRate).toList();
    return read.isEmpty
        ? null
        : (read.reduce((a, b) => a + b) / read.length).round();
  }

  @override
  List<Object?> get props => [at, trigger, bpm];
}

/// Polar's states of a night.
enum SleepState() {
  wake,
  rem,
  light,
  deep,
  unknown,
}

/// How the person rated a night on the band.
enum SleepRating() {
  poorly,
  somewhatPoorly,
  neither,
  somewhatWell,
  well,
}

/// A night as the Loop analysed it (D37), counted for the day it ended.
final class const NightContent({
  /// The date it counts for, as UTC midnight.
  required final DateTime date,
  final DateTime? start,
  final DateTime? end,
  final int? goalMinutes,

  /// Each phase's start, from the night's, and its state.
  final List<(Duration, SleepState)> phases = const [],

  /// Each cycle's start and the depth it began at.
  final List<(Duration, double)> cycles = const [],
  final SleepRating? rating,
  final bool? batteryRanOut,
  final double? skinCelsius,
  final double? skinDeviation,
}) with Equatable {
  /// How long it lasted, from falling asleep to waking.
  Duration? get length => switch ((start, end)) {
    (final from?, final to?) => to.difference(from),
    _ => null,
  };

  /// How long of it was sleep: every phase but those awake.
  Duration? get asleep {
    final from = start;
    final to = end;
    if (from == null || to == null || phases.isEmpty) {
      return null;
    }
    var sleep = Duration.zero;
    for (var i = 0; i < phases.length; i++) {
      final (begin, state) = phases[i];
      final until = i + 1 < phases.length
          ? phases[i + 1].$1
          : to.difference(from);
      if (state != SleepState.wake && state != SleepState.unknown) {
        sleep += until - begin;
      }
    }
    return sleep;
  }

  @override
  List<Object?> get props => [
    date,
    start,
    end,
    goalMinutes,
    phases,
    cycles,
    rating,
    batteryRanOut,
    skinCelsius,
    skinDeviation,
  ];
}

/// [date] as the band names its days: `YYYY-MM-DD`.
String dayKey(DateTime date) =>
    '${date.year.toString().padLeft(4, '0')}-'
    '${date.month.toString().padLeft(2, '0')}-'
    '${date.day.toString().padLeft(2, '0')}';

/// A band's `YYYY-MM-DD` as UTC midnight; null for anything else.
DateTime? dateOfKey(Object? key) => key is String && key.length == 10
    ? DateTime.tryParse('${key}T00:00:00Z')
    : null;

/// Whether [bpm] is a heart's rate the band read: the band writes 0 where it
/// lost contact (D65), and nothing beyond 250 is one.
bool isHeartRate(int bpm) => bpm > 0 && bpm <= 250;

/// [bpm] as a run keeps it: what isn't a heart's rate (`isHeartRate`) is 0,
/// none read, in its place, so the samples after keep their times (D65).
int heartRateOrNone(int bpm) => isHeartRate(bpm) ? bpm : 0;

/// How far apart a 24/7 run's samples are: a second, as the Loop measures
/// (Polar's SDK gives a run's start and its samples alone).
const heartSampleInterval = Duration(seconds: 1);

/// [runs]' samples a point a minute (D65): each minute's start in the band's
/// day and the mean of the samples read in it, across runs, in time order.
/// One mean a run zigzagged where runs lay close, and dropped to the zeros
/// of contact lost.
List<(Duration, int)> heartByMinute(Iterable<HeartRun> runs) {
  final sums = <int, (int, int)>{};
  for (final run in runs) {
    for (final (index, bpm) in run.bpm.indexed) {
      if (!isHeartRate(bpm)) {
        continue;
      }
      final minute = (run.at + heartSampleInterval * index).inMinutes;
      final (sum, count) = sums[minute] ?? (0, 0);
      sums[minute] = (sum + bpm, count + 1);
    }
  }
  return [
    for (final minute in sums.keys.toList()..sort())
      if (sums[minute] case (final sum, final count))
        (Duration(minutes: minute), (sum / count).round()),
  ];
}

/// [samples] of skin temperature in time order, a time given twice once, its
/// first (D65): the band's list isn't always in order, and the chart drew it
/// backwards.
List<(Duration, double)> skinInOrder(Iterable<(Duration, double)> samples) {
  final seen = <Duration>{};
  return [
    for (final sample in samples.toList()..sort((a, b) => a.$1.compareTo(b.$1)))
      if (sample.$2.isFinite && seen.add(sample.$1)) sample,
  ];
}
