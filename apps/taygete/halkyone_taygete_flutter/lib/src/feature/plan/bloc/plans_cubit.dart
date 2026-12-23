import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_taygete_flutter/src/feature/plan/data/plan_repository.dart';
import 'package:halkyone_taygete_flutter/src/feature/plan/model/stored_plan.dart';

/// The person's plans as home lists them (ADR 0030, D42): by name, those
/// this device can't open last; read again whenever they change, here or on
/// another device. A deletion leaves the list at once and can be undone for
/// a moment ([DelayedDeletions]).
class PlansCubit(
  final PlanRepository _plans,
  final DelayedDeletions _deletions,
) extends Cubit<PlansState> {
  this : super(const PlansState());

  StreamSubscription<void>? _changes;
  StreamSubscription<Set<String>>? _pending;

  Future<void> open() async {
    _changes = _plans.changes.listen((_) => unawaited(_read()));
    _pending = _deletions.watchPending().listen((pending) {
      if (!isClosed) {
        emit(state._with(pending: pending));
      }
    });
    await _read();
  }

  void delete(String id) => _deletions.delete(id);

  void undo(String id) => _deletions.undo(id);

  Future<void> _read() async {
    final all = await _plans.all();
    final opened =
        [
          for (final plan in all)
            if (plan.content != null) plan,
        ]..sort(
          (a, b) => a.content!.name.toLowerCase().compareTo(
            b.content!.name.toLowerCase(),
          ),
        );
    if (!isClosed) {
      emit(
        state._with(
          all: [
            ...opened,
            for (final plan in all)
              if (plan.content == null) plan,
          ],
        ),
      );
    }
  }

  @override
  Future<void> close() async {
    await _changes?.cancel();
    await _pending?.cancel();
    await super.close();
  }
}

final class const PlansState({
  final bool loaded = false,
  final List<StoredPlan> _all = const [],
  final Set<String> _pending = const {},
}) with Equatable {
  /// The plans to list: all but those being deleted.
  List<StoredPlan> get visible => [
    for (final plan in _all)
      if (!_pending.contains(plan.id)) plan,
  ];

  PlansState _with({List<StoredPlan>? all, Set<String>? pending}) => PlansState(
    loaded: loaded || all != null,
    all: all ?? _all,
    pending: pending ?? _pending,
  );

  @override
  List<Object?> get props => [loaded, _all, _pending];
}
