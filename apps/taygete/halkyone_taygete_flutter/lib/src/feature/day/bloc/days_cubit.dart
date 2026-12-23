import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_taygete_flutter/src/feature/day/data/day_repository.dart';
import 'package:halkyone_taygete_flutter/src/feature/day/model/stored_day.dart';
import 'package:halkyone_taygete_flutter/src/feature/loop/data/polar_loop.dart';

/// The person's days as home lists them (ADR 0030, D37): newest first, read
/// again whenever they change, here or on another device; read anew from
/// the band where this phone holds one ([PolarLoop]) when the person pulls.
class DaysCubit(
  final DayRepository _days,

  /// The person's Loop on this phone; null where it holds none.
  final PolarLoop? _loop,
) extends Cubit<DaysState> {
  this : super(DaysState(holdsLoop: _loop?.status.loop != null));

  StreamSubscription<void>? _changes;
  StreamSubscription<LoopStatus>? _status;

  /// Reads the days, and follows them.
  Future<void> open() async {
    _changes = _days.changes.listen((_) => unawaited(_read()));
    _status = _loop?.changes.listen((status) {
      if (!isClosed) {
        emit(state._with(holdsLoop: status.loop != null));
      }
    });
    await _read();
  }

  /// Reads the band now, where this phone holds one; completes once what it
  /// brought is kept, or the read failed.
  Future<void> readBand() async {
    await _loop?.readDays();
  }

  Future<void> _read() async {
    final days = await _days.all();
    if (!isClosed) {
      emit(state._with(days: days));
    }
  }

  @override
  Future<void> close() async {
    await _changes?.cancel();
    await _status?.cancel();
    await super.close();
  }
}

/// The days home lists.
final class const DaysState({
  /// Whether they were read once.
  final bool loaded = false,
  final List<StoredDay> days = const [],

  /// Whether this phone holds a Loop, so that pulling reads it.
  final bool holdsLoop = false,
}) with Equatable {
  DaysState _with({List<StoredDay>? days, bool? holdsLoop}) => DaysState(
    loaded: loaded || days != null,
    days: days ?? this.days,
    holdsLoop: holdsLoop ?? this.holdsLoop,
  );

  @override
  List<Object?> get props => [loaded, days, holdsLoop];
}
