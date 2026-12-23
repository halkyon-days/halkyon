import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_taygete_flutter/src/feature/route/data/route_repository.dart';
import 'package:halkyone_taygete_flutter/src/feature/route/model/route.dart';

/// The person's routes as home lists them (ADR 0030, D44): by name, those
/// this device can't open last; read again whenever they change, here or on
/// another device. A deletion leaves the list at once and can be undone for
/// a moment ([DelayedDeletions]).
class RoutesCubit(
  final RouteRepository _routes,
  final DelayedDeletions _deletions,
) extends Cubit<RoutesState> {
  this : super(const RoutesState());

  StreamSubscription<void>? _changes;
  StreamSubscription<Set<String>>? _pending;

  Future<void> open() async {
    _changes = _routes.changes.listen((_) => unawaited(_read()));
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
    final all = await _routes.all();
    final opened =
        [
          for (final route in all)
            if (route.content != null) route,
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
            for (final route in all)
              if (route.content == null) route,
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

final class const RoutesState({
  final bool loaded = false,
  final List<StoredRoute> _all = const [],
  final Set<String> _pending = const {},
}) with Equatable {
  /// The routes to list: all but those being deleted.
  List<StoredRoute> get visible => [
    for (final route in _all)
      if (!_pending.contains(route.id)) route,
  ];

  RoutesState _with({List<StoredRoute>? all, Set<String>? pending}) =>
      RoutesState(
        loaded: loaded || all != null,
        all: all ?? _all,
        pending: pending ?? _pending,
      );

  @override
  List<Object?> get props => [loaded, _all, _pending];
}
