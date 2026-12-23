import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_halkyon_core/feature/study/model/studyset_study_options.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/model/card_schedule.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/model/study_queue.dart';

final now = DateTime.utc(2026, 10, 5, 12);
final startOfToday = DateTime.utc(2026, 10, 5);

CardSchedule dueAt(DateTime due, {bool learning = false}) => CardSchedule(
  reviewCount: 1,
  due: due,
  firstReviewedAt: DateTime.utc(2026, 9, 5),
  isLearning: learning,
);

const fresh = CardSchedule(reviewCount: 0);

void main() {
  test('due cards come first, earliest first, then new cards in their '
      'studyset order', () {
    final queue = studyQueue(
      groups: [
        ['n1', 'late', 'n2', 'early'],
      ],
      schedules: {
        'n1': fresh,
        'late': dueAt(now.subtract(const Duration(hours: 1))),
        'n2': fresh,
        'early': dueAt(now.subtract(const Duration(days: 2))),
      },
      now: now,
      startOfToday: startOfToday,
    );

    expect(queue, ['early', 'late', 'n1', 'n2']);
  });

  test('leaves out cards set aside for the day, due or new', () {
    final queue = studyQueue(
      groups: [
        ['n1', 'due', 'n2', 'learning'],
      ],
      schedules: {
        'n1': fresh,
        'due': dueAt(now.subtract(const Duration(hours: 1))),
        'n2': fresh,
        'learning': dueAt(
          now.add(const Duration(minutes: 5)),
          learning: true,
        ),
      },
      now: now,
      startOfToday: startOfToday,
      setAside: {'due', 'n1', 'learning'},
    );

    expect(queue, ['n2']);
  });

  test('leaves out cards due later', () {
    final queue = studyQueue(
      groups: [
        ['later'],
      ],
      schedules: {'later': dueAt(now.add(const Duration(days: 1)))},
      now: now,
      startOfToday: startOfToday,
    );

    expect(queue, isEmpty);
  });

  test('starts at most 20 new cards a local day, counting those started '
      'today', () {
    final order = [for (var i = 0; i < 30; i++) 'n$i'];
    final schedules = {for (final id in order) id: fresh}
      ..['n0'] = CardSchedule(
        reviewCount: 1,
        due: now.add(const Duration(days: 1)),
        firstReviewedAt: startOfToday.add(const Duration(hours: 9)),
      );

    final queue = studyQueue(
      groups: [order],
      schedules: schedules,
      now: now,
      startOfToday: startOfToday,
    );

    expect(queue, hasLength(19));
    expect(queue.first, 'n1');
  });

  test('when nothing else is due, a learning card due within 20 minutes '
      'comes early', () {
    final queue = studyQueue(
      groups: [
        ['soon', 'later'],
      ],
      schedules: {
        'soon': dueAt(now.add(const Duration(minutes: 5)), learning: true),
        'later': dueAt(now.add(const Duration(minutes: 30)), learning: true),
      },
      now: now,
      startOfToday: startOfToday,
    );

    expect(queue, ['soon']);
  });

  group('over several studysets, as a studyset with what is inside it', () {
    test('due cards of every studyset come first, earliest first, then each '
        "studyset's new cards in tree order", () {
      final queue = studyQueue(
        groups: [
          ['parent-new', 'parent-late'],
          ['child-new', 'child-early'],
        ],
        schedules: {
          'parent-new': fresh,
          'parent-late': dueAt(now.subtract(const Duration(hours: 1))),
          'child-new': fresh,
          'child-early': dueAt(now.subtract(const Duration(days: 2))),
        },
        now: now,
        startOfToday: startOfToday,
      );

      expect(queue, ['child-early', 'parent-late', 'parent-new', 'child-new']);
    });

    test('the studied studyset starts its 20 new cards a local day with '
        'what is inside it, not 20 each, in tree order', () {
      final parent = [for (var i = 0; i < 5; i++) 'p$i'];
      final child = [for (var i = 0; i < 25; i++) 'c$i'];
      final other = [for (var i = 0; i < 25; i++) 'o$i'];

      final queue = studyQueue(
        groups: [parent, child, other],
        schedules: {
          for (final id in [...parent, ...child, ...other]) id: fresh,
        },
        now: now,
        startOfToday: startOfToday,
      );

      expect(queue, [...parent, ...child.take(15)]);
    });
  });

  group("a studyset's study options", () {
    /// A card reviewed before today, due at [due], last reviewed at
    /// [lastReviewedAt] (before today unless given).
    CardSchedule review(DateTime due, {DateTime? lastReviewedAt}) =>
        CardSchedule(
          reviewCount: 2,
          due: due,
          firstReviewedAt: DateTime.utc(2026, 9, 5),
          lastReviewedAt: lastReviewedAt ?? DateTime.utc(2026, 10, 2),
        );

    final overdue = now.subtract(const Duration(hours: 1));

    test('each studyset starts as many new cards a day as its options say', () {
      final queue = studyQueue(
        groups: [
          ['a1', 'a2', 'a3'],
          ['b1', 'b2', 'b3'],
          ['c1', 'c2'],
        ],
        options: const [
          StudysetStudyOptions(newPerDay: 6),
          StudysetStudyOptions(newPerDay: 1),
        ],
        newPerDay: 1,
        schedules: const {},
        now: now,
        startOfToday: startOfToday,
      );

      expect(queue, ['a1', 'a2', 'a3', 'b1', 'c1'], reason: 'c by default');
    });

    test("the studied studyset's limits hold for everything inside it "
        'together, counting what was studied today anywhere in it', () {
      final queue = studyQueue(
        groups: [
          ['started', 'a1', 'a2', 'reviewed', 'r1'],
          ['b1', 'b2', 'r2', 'r3', 'learning'],
        ],
        options: const [
          StudysetStudyOptions(newPerDay: 2, reviewsPerDay: 3),
          StudysetStudyOptions(newPerDay: StudysetStudyOptions.unlimited),
        ],
        schedules: {
          'started': CardSchedule(
            reviewCount: 1,
            due: now.add(const Duration(days: 1)),
            firstReviewedAt: startOfToday.add(const Duration(hours: 8)),
            lastReviewedAt: startOfToday.add(const Duration(hours: 8)),
          ),
          'reviewed': review(
            now.add(const Duration(days: 3)),
            lastReviewedAt: startOfToday.add(const Duration(hours: 8)),
          ),
          'r1': review(overdue),
          'r2': review(overdue.subtract(const Duration(days: 2))),
          'r3': review(overdue.subtract(const Duration(days: 1))),
          'learning': dueAt(overdue, learning: true),
        },
        now: now,
        startOfToday: startOfToday,
      );

      // One new card and two reviews left of the day's; the learning card
      // comes anyway.
      expect(queue, ['r2', 'r3', 'learning', 'a1']);
    });

    test('a studyset reviews at most as many cards a day as its options say, '
        'counting those reviewed today; cards in their learning steps come '
        'anyway', () {
      final queue = studyQueue(
        groups: [
          ['done', 'r1', 'r2', 'r3', 'learning'],
        ],
        options: const [StudysetStudyOptions(reviewsPerDay: 2)],
        schedules: {
          'done': review(
            now.add(const Duration(days: 3)),
            lastReviewedAt: startOfToday.add(const Duration(hours: 8)),
          ),
          'r1': review(overdue.subtract(const Duration(days: 2))),
          'r2': review(overdue.subtract(const Duration(days: 1))),
          'r3': review(overdue),
          'learning': dueAt(overdue, learning: true),
        },
        now: now,
        startOfToday: startOfToday,
      );

      expect(queue, ['r1', 'learning']);
    });

    test('new first puts the new cards before the due ones', () {
      final queue = studyQueue(
        groups: [
          ['due', 'n1', 'n2'],
        ],
        order: NewCardOrder.newFirst,
        schedules: {'due': review(overdue)},
        now: now,
        startOfToday: startOfToday,
      );

      expect(queue, ['n1', 'n2', 'due']);
    });

    test('shuffled, the reviews still come before the new cards', () {
      final queue = studyQueue(
        groups: [
          ['d1', 'd2', 'd3', 'n1', 'n2', 'n3'],
        ],
        shuffle: math.Random(7),
        schedules: {
          for (final (i, id) in ['d1', 'd2', 'd3'].indexed)
            id: review(overdue.add(Duration(minutes: i))),
        },
        now: now,
        startOfToday: startOfToday,
      );

      expect(queue.take(3).toSet(), {'d1', 'd2', 'd3'});
      expect(queue.skip(3).toSet(), {'n1', 'n2', 'n3'});
    });

    test('mixed spreads the new cards evenly among the due ones', () {
      final queue = studyQueue(
        groups: [
          ['d1', 'd2', 'd3', 'd4', 'n1'],
        ],
        order: NewCardOrder.mixed,
        schedules: {
          for (final (i, id) in ['d1', 'd2', 'd3', 'd4'].indexed)
            id: review(overdue.add(Duration(minutes: i))),
        },
        now: now,
        startOfToday: startOfToday,
      );

      expect(queue, ['d1', 'd2', 'n1', 'd3', 'd4']);
    });
  });

  // The developer's list of 17 Dec 2026: going on past the day's limits.
  test('extraNew starts that many more new cards than every limit allows', () {
    final order = [for (var i = 0; i < 30; i++) 'n$i'];
    final queue = studyQueue(
      groups: [order.sublist(0, 15), order.sublist(15)],
      schedules: {for (final id in order) id: fresh},
      options: const [
        StudysetStudyOptions(newPerDay: 5),
        StudysetStudyOptions(newPerDay: 5),
      ],
      now: now,
      startOfToday: startOfToday,
      extraNew: 10,
    );

    expect(queue, hasLength(15));
    expect(queue.first, 'n0');
  });

  test('reviewAheadUntil brings the cards due by then after the rest, '
      'earliest first, whatever the limit on reviews', () {
    final queue = studyQueue(
      groups: [
        ['tomorrow', 'due', 'tonight', 'next week'],
      ],
      schedules: {
        'tomorrow': dueAt(now.add(const Duration(days: 1))),
        'due': dueAt(now.subtract(const Duration(hours: 1))),
        'tonight': dueAt(now.add(const Duration(hours: 6))),
        'next week': dueAt(now.add(const Duration(days: 7))),
      },
      options: const [StudysetStudyOptions(reviewsPerDay: 1)],
      now: now,
      startOfToday: startOfToday,
      reviewAheadUntil: startOfToday.add(const Duration(days: 2)),
    );

    expect(queue, ['due', 'tonight', 'tomorrow']);
  });
}
