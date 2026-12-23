import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_taygete_flutter/src/feature/day/data/day_repository.dart';
import 'package:halkyone_taygete_flutter/src/feature/day/model/day.dart';

/// One day's page (ADR 0030, D37): the day, the night that ended it and its
/// heart rate, read again whenever the days change.
class DayCubit(
  final DayRepository _days,

  /// Which day, as UTC midnight of the band's date.
  final DateTime date,
) extends Cubit<DayState> {
  this : super(const DayState());

  StreamSubscription<void>? _changes;

  /// Reads the day, and follows it.
  Future<void> open() async {
    _changes = _days.changes.listen((_) => unawaited(_read()));
    await _read();
  }

  Future<void> _read() async {
    final day = await _days.day(date);
    final night = await _days.night(date);
    final heart = await _days.heart(date);
    if (!isClosed) {
      emit(DayState(loaded: true, day: day, night: night, heart: heart));
    }
  }

  @override
  Future<void> close() async {
    await _changes?.cancel();
    await super.close();
  }
}

/// What a day's page shows.
final class const DayState({
  final bool loaded = false,
  final DayContent? day,
  final NightContent? night,
  final List<HeartRun> heart = const [],
}) with Equatable {
  @override
  List<Object?> get props => [loaded, day, night, heart];
}
