import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_halkyon_core/feature/pdf_source/model/pdf_source.dart';
import 'package:halkyone_halkyon_flutter/src/feature/pdf_source/model/deadline_status.dart';

void main() {
  const today = (year: 2026, month: 10, day: 3);

  DeadlineStatus status({
    int target = 100,
    CalendarDay due = (year: 2026, month: 10, day: 12),
    CalendarDay? start,
    int furthest = 0,
  }) => DeadlineStatus.of(
    ReadingDeadline(targetPage: target, due: due, start: start),
    furthestPage: furthest,
    today: today,
  );

  test('spreads the pages left over the days left, today and the due day '
      'included', () {
    final ten = status(furthest: 40);

    expect(ten.pagesLeft, 60);
    expect(ten.daysLeft, 10);
    expect(ten.pagesPerDay, 6);
    expect(ten.pageToReachToday, 46);
    expect(ten.fraction, closeTo(0.4, 1e-9));
    expect(ten.state, DeadlineState.onTrack);
  });

  test('rounds the pace up, so the deadline is met', () {
    expect(status(target: 11, due: today).pagesPerDay, 11);
    expect(
      status(target: 11, due: (year: 2026, month: 10, day: 4)).pagesPerDay,
      6,
    );
  });

  test('is met once the target page is reached, whatever the day', () {
    final met = status(furthest: 100, due: (year: 2026, month: 9, day: 1));

    expect(met.state, DeadlineState.met);
    expect(met.pagesLeft, 0);
    expect(met.fraction, 1);
  });

  test('is due today on its last day, and overdue after it', () {
    expect(status(due: today, furthest: 90).state, DeadlineState.dueToday);
    expect(status(due: today, furthest: 90).pagesPerDay, 10);
    final passed = status(due: (year: 2026, month: 10, day: 1), furthest: 90);
    expect(passed.state, DeadlineState.overdue);
    expect(passed.pagesLeft, 10);
    expect(passed.pagesPerDay, 10);
  });

  test('is upcoming before its start, the pace counted from the start', () {
    final upcoming = status(start: (year: 2026, month: 10, day: 8));

    expect(upcoming.state, DeadlineState.upcoming);
    expect(upcoming.daysUntilStart, 5);
    expect(upcoming.pagesPerDay, 20);
    // Nothing to read yet today.
    expect(upcoming.pageToReachToday, 0);
  });
}
