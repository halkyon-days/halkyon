import 'dart:developer';

import 'package:clock/clock.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_app/src/assistant/model/assistant_offer.dart';

/// What a list of use shows: one UTC month's.
final class const AssistantUseState({
  /// The month shown, its first day in UTC.
  required final DateTime month,

  /// The months the instance keeps, the oldest first, as a timeline runs:
  /// the two before this one, and this one (Halkyon's ADR 0021, D41,
  /// D57).
  required final List<DateTime> months,

  /// Reading it.
  final bool loading = true,

  /// Whether it couldn't be read.
  final bool failed = false,

  /// What was used, by person and assistant.
  final List<AssistantUse> use = const [],
}) with Equatable {
  @override
  List<Object?> get props => [month, months, loading, failed, use];
}

/// One UTC month's use of assistants, as [_read] gives it: the person's
/// own, or everyone's for the operator (Halkyon's ADR 0021, D3).
class AssistantUseCubit(
  final Future<List<AssistantUse>> Function(DateTime month) _read,
) extends Cubit<AssistantUseState> {
  this : super(_first(clock.now()));

  static AssistantUseState _first(DateTime now) {
    final month = utcMonthOf(now);
    return AssistantUseState(
      month: month,
      months: [
        for (var back = 2; back >= 0; back--)
          DateTime.utc(month.year, month.month - back),
      ],
    );
  }

  /// Reads [month]'s use, or the month shown's.
  Future<void> show([DateTime? month]) async {
    final shown = month ?? state.month;
    emit(
      AssistantUseState(
        month: shown,
        months: state.months,
        use: shown == state.month ? state.use : const [],
      ),
    );
    try {
      final use = await _read(shown);
      if (!isClosed && state.month == shown) {
        emit(
          AssistantUseState(
            month: shown,
            months: state.months,
            loading: false,
            use: use,
          ),
        );
      }
    } on Object catch (error) {
      log('Reading the use failed: ${error.runtimeType}', name: 'AI');
      if (!isClosed && state.month == shown) {
        emit(
          AssistantUseState(
            month: shown,
            months: state.months,
            loading: false,
            failed: true,
          ),
        );
      }
    }
  }
}
