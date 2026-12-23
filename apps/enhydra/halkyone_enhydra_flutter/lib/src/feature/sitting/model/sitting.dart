import 'package:equatable/equatable.dart';

/// A sitting the person kept (ADR 0038, D7): the practice sat, or none for
/// the silent timer, when it began (UTC) with the wall clock's offset from
/// UTC there and then, so its day stays the one it was sat on wherever the
/// device goes later, how long it was planned and how long was sat.
final class const Sitting({
  final String? practiceId,
  required final DateTime startedAt,
  required final int offsetMinutes,
  required final int plannedSeconds,
  required final int satSeconds,
}) with Equatable {
  /// The day it began on, by the wall clock it was sat by: a date at
  /// midnight UTC, as every day the figures count.
  DateTime get day {
    final wall = startedAt.toUtc().add(Duration(minutes: offsetMinutes));
    return DateTime.utc(wall.year, wall.month, wall.day);
  }

  /// When it began, by the wall clock it was sat by, as a local time to
  /// show.
  DateTime get startedOnWallClock =>
      startedAt.toUtc().add(Duration(minutes: offsetMinutes));

  /// Whether it was sat to its end.
  bool get completed => satSeconds >= plannedSeconds;

  @override
  List<Object?> get props => [
    practiceId,
    startedAt,
    offsetMinutes,
    plannedSeconds,
    satSeconds,
  ];
}

/// A sitting as kept: its row's ID and what it holds.
typedef StoredSitting = ({String id, Sitting sitting});

/// The day [time] falls on by its own wall clock, as [Sitting.day] gives
/// days: today, for `clock.now()`.
DateTime dayOf(DateTime time) => DateTime.utc(time.year, time.month, time.day);
