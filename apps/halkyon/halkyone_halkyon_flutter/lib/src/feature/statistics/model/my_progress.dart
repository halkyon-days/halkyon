import 'package:equatable/equatable.dart';
import 'package:halkyone_halkyon_flutter/src/feature/home/model/study_activity.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/model/rating.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/model/review.dart';

/// How much My progress shows at a time (the developer's, 27 Nov 2026, as
/// Vaia's): a week, Monday to Sunday, a day a bar; a month, a day a bar; a
/// year, a month a bar.
enum ProgressRange() {
  week,
  month,
  year,
}

/// A bar of My progress: the day or month from [start], the time studied
/// in it by top-level studyset, and how its cards were rated.
final class const ProgressBar({
  required final DateTime start,
  required final Map<String, Duration> time,
  final Map<Rating, int> ratings = const {},
}) with Equatable {
  /// How many reviews it holds.
  int get reviews => ratings.values.fold(0, (sum, count) => sum + count);

  /// The time studied in it in all.
  Duration get total =>
      time.values.fold(Duration.zero, (sum, each) => sum + each);

  @override
  List<Object?> get props => [start, time, ratings];
}

/// The person's progress in a week, a month or a year ([range], from
/// [start]): its [bars], the time studied in all against the same period
/// before, the cards learned (each card rated, once), the days studied of
/// those so far, and the time by top-level studyset, the most first.
final class const MyProgress({
  required final ProgressRange range,
  required final DateTime start,
  required final List<ProgressBar> bars,

  /// The time of each bar's counterpart in the period before, bar by bar.
  required final List<Duration> previous,
  required final Duration total,
  required final Duration previousTotal,
  required final int cardsLearned,
  required final int learningDays,

  /// The days of the period up to today, or all of a past one.
  required final int daysSoFar,
  required final List<(String, Duration)> byStudyset,

  /// Whether the period may be stepped forward: it isn't the current one.
  required final bool past,
}) with Equatable {
  /// The total's change against the period before, 0.5 for half as much
  /// again; null when nothing was studied before.
  double? get change => previousTotal == Duration.zero
      ? null
      : total.inSeconds / previousTotal.inSeconds - 1;

  @override
  List<Object?> get props => [
    range,
    start,
    bars,
    previous,
    total,
    previousTotal,
    cardsLearned,
    learningDays,
    daysSoFar,
    byStudyset,
    past,
  ];
}

/// The starts of the bars of the [range] [back] periods before the one
/// holding [today], and where the period ends (its day after).
({List<DateTime> starts, DateTime end}) _periodOf(
  ProgressRange range,
  DateTime today,
  int back,
) {
  switch (range) {
    case ProgressRange.week:
      final start = addDays(mondayOf(today), -7 * back);
      return (
        starts: [for (var i = 0; i < 7; i++) addDays(start, i)],
        end: addDays(start, 7),
      );
    case ProgressRange.month:
      final start = DateTime(today.year, today.month - back);
      final end = DateTime(start.year, start.month + 1);
      return (
        starts: [
          for (var day = start; day.isBefore(end); day = addDays(day, 1)) day,
        ],
        end: end,
      );
    case ProgressRange.year:
      final start = DateTime(today.year - back);
      return (
        starts: [for (var m = 1; m <= 12; m++) DateTime(start.year, m)],
        end: DateTime(start.year + 1),
      );
  }
}

/// My progress in the [range] [back] periods before the one holding [now],
/// of [reviews] whose cards [studysetOf] puts in a top-level studyset (those
/// it doesn't, as of studysets deleted, left out), only [only]'s where
/// given. Every rating counts, crammed ones too; a fresh start isn't
/// studying; days are the device's local days.
MyProgress myProgress(
  Iterable<Review> reviews, {
  required DateTime now,
  required ProgressRange range,
  required int back,
  required Map<String, String> studysetOf,
  String? only,
}) {
  final today = localDay(now);
  final (:starts, :end) = _periodOf(range, today, back);
  final before = _periodOf(range, today, back + 1);
  final times = [for (final _ in starts) <String, Duration>{}];
  final ratings = [for (final _ in starts) <Rating, int>{}];
  final previous = List.filled(starts.length, Duration.zero);
  var previousTotal = Duration.zero;
  final cards = <String>{};
  final days = <DateTime>{};
  int indexIn(List<DateTime> starts, DateTime day) =>
      starts.lastIndexWhere((start) => !day.isBefore(start));
  for (final review in reviews) {
    final studyset = studysetOf[review.cardId];
    if (!review.mode.rates || studyset == null) {
      continue;
    }
    if (only != null && studyset != only) {
      continue;
    }
    final day = localDay(review.reviewedAt);
    final time = review.studyTime;
    if (!day.isBefore(starts.first) && day.isBefore(end)) {
      final index = indexIn(starts, day);
      final bar = times[index];
      bar[studyset] = (bar[studyset] ?? Duration.zero) + time;
      ratings[index][review.rating] = (ratings[index][review.rating] ?? 0) + 1;
      cards.add(review.cardId);
      days.add(day);
    } else if (!day.isBefore(before.starts.first) && day.isBefore(before.end)) {
      final index = indexIn(before.starts, day);
      // A month of 31 days before one of 30: its last day falls outside.
      if (index < previous.length) {
        previous[index] += time;
      }
      previousTotal += time;
    }
  }
  final byStudyset = <String, Duration>{};
  for (final bar in times) {
    for (final MapEntry(key: studyset, value: time) in bar.entries) {
      byStudyset[studyset] = (byStudyset[studyset] ?? Duration.zero) + time;
    }
  }
  final past = !today.isBefore(end);
  return MyProgress(
    range: range,
    start: starts.first,
    bars: [
      for (final (index, start) in starts.indexed)
        ProgressBar(
          start: start,
          time: times[index],
          ratings: ratings[index],
        ),
    ],
    previous: previous,
    total: byStudyset.values.fold(Duration.zero, (sum, each) => sum + each),
    previousTotal: previousTotal,
    cardsLearned: cards.length,
    learningDays: days.length,
    daysSoFar: past
        // Rounded: a day with a clock change is 23 or 25 hours long.
        ? (end.difference(starts.first).inHours / 24).round()
        : (today.difference(starts.first).inHours / 24).round() + 1,
    byStudyset: [
      for (final MapEntry(:key, :value) in byStudyset.entries) (key, value),
    ]..sort((a, b) => b.$2.compareTo(a.$2)),
    past: past,
  );
}
