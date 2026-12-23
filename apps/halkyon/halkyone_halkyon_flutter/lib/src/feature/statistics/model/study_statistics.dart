import 'package:equatable/equatable.dart';
import 'package:halkyone_halkyon_flutter/src/feature/home/model/study_activity.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/model/rating.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/model/review.dart';

/// What a bar of the statistics stands for: a day, a week (from Monday) or
/// a month.
enum StatisticsSpan() {
  days,
  weeks,
  months;

  /// How many bars it shows: ten days or weeks, a year of months.
  int get shown => this == months ? 12 : 10;

  /// The local dates the bars shown on [today] start on, the oldest first,
  /// the last one's period holding [today].
  List<DateTime> startsOn(DateTime today) => switch (this) {
    days => [for (var i = shown - 1; i >= 0; i--) addDays(today, -i)],
    weeks => [
      for (var i = shown - 1; i >= 0; i--) addDays(mondayOf(today), -7 * i),
    ],
    months => [
      for (var i = shown - 1; i >= 0; i--)
        DateTime(today.year, today.month - i),
    ],
  };
}

/// A bar of the statistics: the day, week or month from [start], the time
/// studied in it, and how its cards were rated.
final class const StatisticsPeriod({
  /// The local date it starts on.
  required final DateTime start,

  /// The time studied, each review counted at most [Review.maxStudyTime].
  required final Duration time,

  /// How many reviews had each rating.
  required final Map<Rating, int> ratings,
}) with Equatable {
  /// How many reviews it holds.
  int get reviews => ratings.values.fold(0, (sum, count) => sum + count);

  @override
  List<Object?> get props => [start, time, ratings];
}

/// The person's statistics (decided 2026-10-12, as Vaia shows them): the
/// time studied in all, per day since the first day studied, and the most
/// in one day; and for each day, week or month shown its time and ratings.
/// Every rating counts, crammed ones too; a fresh start isn't studying.
final class const StudyStatistics({
  /// The time studied in all.
  required final Duration total,

  /// The time studied per day on average, every day from the first day
  /// studied to today counted, studied or not.
  required final Duration perDay,

  /// The most time studied in one day.
  required final Duration record,

  /// The days, weeks or months shown, the oldest first.
  required final List<StatisticsPeriod> periods,

  /// Whether anything was studied yet: a card rated, however quickly.
  required final bool studied,
}) with Equatable {
  @override
  List<Object?> get props => [total, perDay, record, periods, studied];
}

/// The statistics of [reviews] as of [now], the bars by [span]; days are
/// the device's local days.
StudyStatistics studyStatistics(
  Iterable<Review> reviews, {
  required DateTime now,
  required StatisticsSpan span,
}) {
  final today = localDay(now);
  final starts = span.startsOn(today);
  final end = addDays(today, 1);
  final times = List.filled(starts.length, Duration.zero);
  final ratings = [for (final _ in starts) <Rating, int>{}];
  final byDay = <DateTime, Duration>{};
  var total = Duration.zero;
  DateTime? first;
  for (final review in reviews) {
    // A fresh start of a card's progress is no studying.
    if (!review.mode.rates) {
      continue;
    }
    final day = localDay(review.reviewedAt);
    final time = review.studyTime;
    total += time;
    byDay[day] = (byDay[day] ?? Duration.zero) + time;
    if (first == null || day.isBefore(first)) {
      first = day;
    }
    if (day.isBefore(starts.first) || !day.isBefore(end)) {
      continue;
    }
    final index = starts.lastIndexWhere((start) => !day.isBefore(start));
    times[index] += time;
    ratings[index][review.rating] = (ratings[index][review.rating] ?? 0) + 1;
  }
  // Rounded: a day with a clock change is 23 or 25 hours long.
  final days = first == null
      ? 0
      : (today.difference(first).inHours / 24).round() + 1;
  return StudyStatistics(
    total: total,
    perDay: days == 0 ? Duration.zero : total ~/ days,
    record: byDay.values.fold(
      Duration.zero,
      (most, time) => time > most ? time : most,
    ),
    periods: [
      for (final (index, start) in starts.indexed)
        StatisticsPeriod(
          start: start,
          time: times[index],
          ratings: ratings[index],
        ),
    ],
    studied: first != null,
  );
}
