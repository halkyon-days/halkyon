import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/model/card_schedule.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/model/study_progress.dart';

final now = DateTime.utc(2026, 10, 5, 12);
final startOfToday = DateTime.utc(2026, 10, 5);

/// A card reviewed before, due at [due], remembered for [stability] days.
CardSchedule reviewed(DateTime due, {double stability = 5}) => CardSchedule(
  reviewCount: 3,
  due: due,
  firstReviewedAt: DateTime.utc(2026, 9, 2),
  stability: stability,
);

const fresh = CardSchedule(reviewCount: 0);

void main() {
  test('counts the cards, those a session would study now, the reviews '
      'among them, and the mature ones', () {
    final progress = studyProgress(
      groups: [
        ['due', 'new', 'later', 'mature'],
      ],
      schedules: {
        'due': reviewed(now.subtract(const Duration(hours: 1))),
        'new': fresh,
        'later': reviewed(now.add(const Duration(days: 3))),
        'mature': reviewed(now.add(const Duration(days: 40)), stability: 45),
      },
      now: now,
      startOfToday: startOfToday,
    );

    expect(
      progress,
      const StudyProgress(cards: 4, due: 2, reviewsDue: 1, mature: 1),
    );
    expect(progress.mastery, 0.25);
  });

  test('names when a card among them was last rated, for the library to '
      "shelve by (the developer's decision of 10 Nov 2026)", () {
    CardSchedule ratedAt(DateTime at) => CardSchedule(
      reviewCount: 1,
      due: now.add(const Duration(days: 2)),
      firstReviewedAt: at,
      lastReviewedAt: at,
    );
    final progress = studyProgress(
      groups: [
        ['old', 'new'],
        ['recent'],
      ],
      schedules: {
        'old': ratedAt(DateTime.utc(2026, 9)),
        'new': fresh,
        'recent': ratedAt(DateTime.utc(2026, 10, 4)),
      },
      now: now,
      startOfToday: startOfToday,
    );

    expect(progress.lastStudied, DateTime.utc(2026, 10, 4));
    expect(
      progress.withContent(notes: 1, paths: 0, files: 0).lastStudied,
      DateTime.utc(2026, 10, 4),
    );
    expect(
      studyProgress(
        groups: [
          ['new'],
        ],
        schedules: {'new': fresh},
        now: now,
        startOfToday: startOfToday,
      ).lastStudied,
      isNull,
    );
  });

  test('counts only as many new cards as today still starts', () {
    final order = [for (var i = 0; i < 30; i++) 'n$i'];

    final progress = studyProgress(
      groups: [order],
      schedules: {for (final id in order) id: fresh},
      now: now,
      startOfToday: startOfToday,
    );

    expect(progress.due, 20);
    expect(progress.reviewsDue, 0);
  });

  test('has no mastery without cards', () {
    final progress = studyProgress(
      groups: const [],
      schedules: const {},
      now: now,
      startOfToday: startOfToday,
    );

    expect(
      progress,
      const StudyProgress(cards: 0, due: 0, reviewsDue: 0, mature: 0),
    );
    expect(progress.mastery, isNull);
  });
}
