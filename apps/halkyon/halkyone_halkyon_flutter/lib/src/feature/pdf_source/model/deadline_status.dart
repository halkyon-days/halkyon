import 'dart:math' as math;

import 'package:equatable/equatable.dart';
import 'package:halkyone_halkyon_core/feature/pdf_source/model/pdf_source.dart';

/// Where a reading deadline stands.
enum DeadlineState() {
  /// Its start is still to come.
  upcoming,

  /// Running, its target not reached yet.
  onTrack,

  /// Its last day is today, the target not reached yet.
  dueToday,

  /// Its last day has passed without the target reached.
  overdue,

  /// Its target page is reached.
  met,
}

/// How a reading deadline stands on a day: pages left, days left, and the
/// pace that meets it. Days are the person's local calendar days; the due
/// day is a day to read on.
final class const DeadlineStatus({
  /// Where it stands.
  required final DeadlineState state,

  /// The pages still to read to reach the target.
  required final int pagesLeft,

  /// The days left to read on, today and the due day included; 0 once it
  /// is past.
  required final int daysLeft,

  /// The days until it starts; 0 once started.
  required final int daysUntilStart,

  /// The pages to read a day to meet it, rounded up; all left when no day
  /// is.
  required final int pagesPerDay,

  /// The page to reach today at that pace, at most the target; 0 before it
  /// starts.
  required final int pageToReachToday,

  /// How much of the target is read, from 0 to 1.
  required final double fraction,
}) with Equatable {
  /// How [deadline] stands [today], with [furthestPage] reached.
  factory of(
    ReadingDeadline deadline, {
    required int furthestPage,
    required CalendarDay today,
  }) {
    final target = deadline.targetPage;
    final pagesLeft = math.max(0, target - furthestPage);
    final start = deadline.start;
    final daysUntilStart = start == null
        ? 0
        : math.max(0, daysBetween(today, start));
    final from = daysUntilStart > 0 ? start! : today;
    final daysLeft = math.max(0, daysBetween(from, deadline.due) + 1);
    final pagesPerDay = daysLeft == 0
        ? pagesLeft
        : (pagesLeft / daysLeft).ceil();
    final state = switch (daysBetween(today, deadline.due)) {
      _ when pagesLeft == 0 => DeadlineState.met,
      _ when daysUntilStart > 0 => DeadlineState.upcoming,
      < 0 => DeadlineState.overdue,
      0 => DeadlineState.dueToday,
      _ => DeadlineState.onTrack,
    };
    return DeadlineStatus(
      state: state,
      pagesLeft: pagesLeft,
      daysLeft: daysLeft,
      daysUntilStart: daysUntilStart,
      pagesPerDay: pagesPerDay,
      pageToReachToday: daysUntilStart > 0
          ? 0
          : math.min(target, furthestPage + pagesPerDay),
      fraction: target == 0 ? 1 : math.min(1, furthestPage / target),
    );
  }

  @override
  List<Object?> get props => [
    state,
    pagesLeft,
    daysLeft,
    daysUntilStart,
    pagesPerDay,
    pageToReachToday,
    fraction,
  ];
}
