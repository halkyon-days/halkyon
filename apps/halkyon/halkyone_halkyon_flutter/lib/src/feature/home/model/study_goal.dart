import 'package:equatable/equatable.dart';

/// How often a study goal starts over.
enum GoalPeriod() {
  /// Every local day.
  day,

  /// Every week, from Monday.
  week,
}

/// A study goal: rating at least [target] cards a [period].
final class const StudyGoal({
  /// How often it starts over.
  required final GoalPeriod period,

  /// How many cards to rate in a period.
  required final int target,
}) with Equatable {
  /// The lowest target.
  static const minTarget = 1;

  /// The highest target.
  static const maxTarget = 1000;

  /// A new goal's target.
  static const defaultTarget = 20;

  @override
  List<Object?> get props => [period, target];
}
