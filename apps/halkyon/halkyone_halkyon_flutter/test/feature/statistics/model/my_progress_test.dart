import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_halkyon_flutter/src/feature/statistics/model/my_progress.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/model/rating.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/model/review.dart';

/// My progress, as Vaia's (the developer's, 27 Nov 2026): a week, a month
/// or a year at a time, against the one before.
void main() {
  // Wednesday, 25 November 2026, in the afternoon, local time.
  final now = DateTime(2026, 11, 25, 15);
  var ids = 0;

  Review review(
    DateTime at, {
    String card = 'kana',
    Duration duration = const Duration(minutes: 1),
    StudyMode mode = StudyMode.review,
  }) => Review(
    id: 'review-${ids++}',
    cardId: card,
    rating: Rating.good,
    reviewedAt: at.toUtc(),
    duration: duration,
    mode: mode,
  );

  const studysetOf = {'kana': 'japanese', 'kanji': 'japanese', 'cell': 'bio'};

  MyProgress of(
    List<Review> reviews, {
    ProgressRange range = ProgressRange.week,
    int back = 0,
    String? only,
  }) => myProgress(
    reviews,
    now: now,
    range: range,
    back: back,
    studysetOf: studysetOf,
    only: only,
  );

  test('a week is Monday to Sunday, a day a bar; a month its days; a year '
      'its months; back steps to the ones before', () {
    final week = of([]);
    expect(week.start, DateTime(2026, 11, 23));
    expect(week.bars, hasLength(7));
    expect(week.bars.last.start, DateTime(2026, 11, 29));

    final month = of([], range: ProgressRange.month);
    expect(month.start, DateTime(2026, 11));
    expect(month.bars, hasLength(30));

    final year = of([], range: ProgressRange.year, back: 1);
    expect(year.start, DateTime(2025));
    expect(year.bars, hasLength(12));
    expect(year.bars[1].start, DateTime(2025, 2));

    expect(of([], back: 1).start, DateTime(2026, 11, 16));
  });

  test('the time of each bar by studyset, the total against the period '
      'before, and the period before bar by bar', () {
    final progress = of([
      review(DateTime(2026, 11, 23, 9)),
      review(DateTime(2026, 11, 23, 10), card: 'cell'),
      review(DateTime(2026, 11, 25, 9), card: 'kanji'),
      // Last week's Monday, two minutes.
      review(DateTime(2026, 11, 16, 9)),
      review(DateTime(2026, 11, 16, 9, 5)),
      // A fresh start is no studying.
      review(DateTime(2026, 11, 24), mode: StudyMode.reset),
    ]);

    expect(progress.bars.first.time, {
      'japanese': const Duration(minutes: 1),
      'bio': const Duration(minutes: 1),
    });
    expect(progress.total, const Duration(minutes: 3));
    expect(progress.previousTotal, const Duration(minutes: 2));
    expect(progress.change, closeTo(0.5, 0.001));
    expect(progress.previous.first, const Duration(minutes: 2));
    expect(progress.byStudyset, [
      ('japanese', const Duration(minutes: 2)),
      ('bio', const Duration(minutes: 1)),
    ]);
  });

  test('cards learned are the cards rated, each once; learning days are '
      'the days studied, of the days so far', () {
    final progress = of([
      review(DateTime(2026, 11, 23, 9)),
      review(DateTime(2026, 11, 23, 9, 1)),
      review(DateTime(2026, 11, 25, 9), card: 'kanji'),
    ]);

    expect(progress.cardsLearned, 2);
    expect(progress.learningDays, 2);
    // Monday to today, Wednesday.
    expect(progress.daysSoFar, 3);
    expect(of([], back: 1).daysSoFar, 7);
  });

  test('narrowed to a studyset, only its cards count; with nothing before, '
      'there is no change to show', () {
    final progress = of([
      review(DateTime(2026, 11, 23, 9)),
      review(DateTime(2026, 11, 23, 10), card: 'cell'),
    ], only: 'bio');

    expect(progress.total, const Duration(minutes: 1));
    expect(progress.byStudyset, [('bio', const Duration(minutes: 1))]);
    expect(progress.change, isNull);
  });
}
