import 'package:equatable/equatable.dart';
import 'package:halkyone_taygete_flutter/src/feature/day/model/day.dart';

/// A date of the person's as their devices keep it (ADR 0030, D37): the
/// day the Loop counted and the night that ended it, each null where there
/// is none that opens here.
final class const StoredDay({
  /// The day row's ID, made from the person and the date.
  required final String id,
  required final DateTime date,
  final DayContent? day,
  final NightContent? night,
}) with Equatable {
  @override
  List<Object?> get props => [id, date, day, night];
}
