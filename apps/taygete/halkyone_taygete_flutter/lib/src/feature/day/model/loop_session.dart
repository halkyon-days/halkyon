import 'package:equatable/equatable.dart';

/// A training session the Loop recorded by itself (ADR 0030, D39), one of
/// its exercises, as `LoopDays.kt` read it; what the band gave nothing for
/// is null.
final class const LoopSession({
  /// The band's reference of the session and the exercise's index.
  required final String id,

  /// The band's date it started on, as UTC midnight.
  required final DateTime date,
  required final DateTime start,
  required final Duration duration,

  /// Polar's sport ID.
  final int? sport,
  final int? calories,
  final double? metres,
  final double? ascent,

  /// How far apart its samples are; null where it has none.
  final Duration? interval,

  /// Its heart rate at [interval], null where the band read none.
  final List<int?> heart = const [],
}) with Equatable {
  DateTime get end => start.add(duration);

  @override
  List<Object?> get props => [
    id,
    date,
    start,
    duration,
    sport,
    calories,
    metres,
    ascent,
    interval,
    heart,
  ];
}
