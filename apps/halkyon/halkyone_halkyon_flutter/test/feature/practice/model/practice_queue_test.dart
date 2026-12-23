import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_halkyon_core/feature/study/model/studyset_study_options.dart';
import 'package:halkyone_halkyon_flutter/src/feature/practice/model/practice_queue.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/model/card_schedule.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/model/rating.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/model/review.dart';

/// Today's practice (ADR 0082, D6).
void main() {
  final now = DateTime(2026, 12, 19, 15);

  /// A schedule after one rating [daysAgo] days ago, due [dueIn] from now.
  CardSchedule practisedOnce({required int daysAgo, required Duration dueIn}) {
    final at = now.subtract(Duration(days: daysAgo)).toUtc();
    final schedule = scheduleOf('s', [
      Review(
        id: 'r',
        cardId: 's',
        rating: Rating.good,
        reviewedAt: at,
        duration: Duration.zero,
        mode: StudyMode.practice,
      ),
    ]);
    return CardSchedule(
      reviewCount: schedule.reviewCount,
      due: now.add(dueIn).toUtc(),
      firstReviewedAt: at,
      lastReviewedAt: at,
      stability: schedule.stability,
    );
  }

  test('the scenarios due come first, then 2 new ones a day', () {
    final queue = practiceQueue(
      groups: [
        ['new 1', 'new 2', 'new 3', 'due'],
      ],
      options: [null],
      schedules: {
        'due': practisedOnce(daysAgo: 3, dueIn: const Duration(hours: -1)),
      },
      now: now,
    );

    expect(queue, ['due', 'new 1', 'new 2']);
  });

  test("a studyset's own limit holds, and the studied one's for its "
      'topics together, as with cards', () {
    final queue = practiceQueue(
      groups: [
        ['git 1'],
        ['branches 1', 'branches 2', 'branches 3'],
      ],
      options: [
        const StudysetStudyOptions(newScenariosPerDay: 3),
        const StudysetStudyOptions(newScenariosPerDay: 5),
      ],
      schedules: const {},
      now: now,
    );

    expect(queue, ['git 1', 'branches 1', 'branches 2']);
  });

  test('a scenario started today counts against the day, and one done in '
      'the session comes no more', () {
    final queue = practiceQueue(
      groups: [
        ['started', 'new 1', 'new 2', 'due'],
      ],
      options: [null],
      schedules: {
        'started': practisedOnce(daysAgo: 0, dueIn: const Duration(days: 3)),
        'due': practisedOnce(daysAgo: 3, dueIn: const Duration(hours: -1)),
      },
      now: now,
      done: {'due'},
    );

    expect(queue, ['new 1']);
  });
}
