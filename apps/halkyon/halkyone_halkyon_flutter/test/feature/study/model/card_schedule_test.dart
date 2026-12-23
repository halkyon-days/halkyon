import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/model/card_schedule.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/model/rating.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/model/review.dart';

final start = DateTime.utc(2026, 10, 1, 8);

Review review(String id, Rating rating, DateTime at) => Review(
  id: id,
  cardId: 'card',
  rating: rating,
  reviewedAt: at,
  duration: const Duration(seconds: 5),
);

/// Good every time the card is due, [times] times.
List<Review> studiedWell(int times) {
  final reviews = <Review>[];
  var at = start;
  for (var i = 0; i < times; i++) {
    reviews.add(review('r$i', Rating.good, at));
    at = scheduleOf('card', reviews).due!;
  }
  return reviews;
}

void main() {
  test('a card never reviewed is new, without a due date', () {
    final schedule = scheduleOf('card', const []);

    expect(schedule.isNew, isTrue);
    expect(schedule.due, isNull);
  });

  test('a card is mature once remembered for three weeks', () {
    expect(scheduleOf('card', const []).isMature, isFalse);
    // Studied well three times, it is remembered for about two weeks; a
    // fourth time, for about six.
    expect(scheduleOf('card', studiedWell(3)).isMature, isFalse);
    expect(scheduleOf('card', studiedWell(4)).isMature, isTrue);
  });

  test('a first rating starts the learning steps', () {
    final schedule = scheduleOf('card', [review('r1', Rating.good, start)]);

    expect(schedule.isNew, isFalse);
    expect(schedule.isLearning, isTrue);
    expect(schedule.firstReviewedAt, start);
    expect(schedule.due!.isAfter(start), isTrue);
  });

  test('knows when the card was last reviewed, whatever order the reviews '
      'arrive in', () {
    final reviews = studiedWell(3);

    expect(
      scheduleOf('card', reviews.reversed).lastReviewedAt,
      reviews.last.reviewedAt,
    );
    expect(scheduleOf('card', const []).lastReviewedAt, isNull);
  });

  test('good answers space the reviews further and further apart', () {
    final reviews = studiedWell(6);
    final intervals = [
      for (var i = 1; i < reviews.length; i++)
        reviews[i].reviewedAt.difference(reviews[i - 1].reviewedAt),
    ];

    for (var i = 1; i < intervals.length; i++) {
      expect(intervals[i], greaterThanOrEqualTo(intervals[i - 1]));
    }
    expect(intervals.last, greaterThan(const Duration(days: 3)));
  });

  test('every device computes the same schedule, whatever order the '
      'reviews arrive in', () {
    final reviews = studiedWell(5);

    expect(
      scheduleOf('card', reviews.reversed),
      scheduleOf('card', reviews),
    );
  });

  test('a preview shows what recording that rating yields', () {
    final reviews = studiedWell(4);
    final schedule = scheduleOf('card', reviews);
    final now = schedule.due!;

    final previews = nextDueDates('card', schedule, now);

    for (final rating in Rating.values) {
      expect(
        scheduleOf('card', [...reviews, review('next', rating, now)]).due,
        previews[rating],
        reason: '$rating',
      );
    }
    expect(previews[Rating.again]!.isBefore(previews[Rating.easy]!), isTrue);
  });

  group('the fuzz', () {
    test('leaves short intervals exact', () {
      expect(fuzzedDays(2, 0.99), 2);
    });

    test('stays within FSRS range and covers it evenly', () {
      // For 10 days, FSRS spreads over 8 to 12 days.
      expect(fuzzedDays(10, 0), 8);
      expect(fuzzedDays(10, 0.5), 10);
      expect(fuzzedDays(10, 0.999), 12);
    });

    test('depends only on the card and its reviews', () {
      final reviews = studiedWell(6);

      expect(
        scheduleOf('card', reviews).due,
        scheduleOf('card', [...reviews]).due,
      );
    });
  });
}
