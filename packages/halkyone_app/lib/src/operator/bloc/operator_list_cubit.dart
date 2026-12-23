import 'dart:async';
import 'dart:developer';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_app/src/operator/model/operated_account.dart';

/// What one of the operator's lists shows (Halkyon's ADR 0021, D62).
final class const OperatorListState<T>({
  /// Reading its first page.
  final bool loading = true,

  /// Why it couldn't be read; null while it could.
  final OperatorFailed? unreadable,

  /// The start of a handle typed to find them by; empty for every one.
  final String query = '',

  /// Those read so far, a page after another.
  final List<T> items = const [],

  /// Whether more may follow: the last page read was full.
  final bool more = false,

  /// Reading the next page.
  final bool loadingMore = false,

  /// The ID of the item acted on; null for none.
  final String? busy,

  /// Why the last action failed; null for none.
  final OperatorFailed? problem,
}) with Equatable {
  OperatorListState<T> copyWith({
    bool? loading,
    OperatorFailed? unreadable,
    bool readable = false,
    String? query,
    List<T>? items,
    bool? more,
    bool? loadingMore,
    String? busy,
    bool clearBusy = false,
    OperatorFailed? problem,
    bool clearProblem = false,
  }) => OperatorListState(
    loading: loading ?? this.loading,
    unreadable: readable ? null : unreadable ?? this.unreadable,
    query: query ?? this.query,
    items: items ?? this.items,
    more: more ?? this.more,
    loadingMore: loadingMore ?? this.loadingMore,
    busy: clearBusy ? null : busy ?? this.busy,
    problem: clearProblem ? null : problem ?? this.problem,
  );

  @override
  List<Object?> get props => [
    loading,
    unreadable,
    query,
    items,
    more,
    loadingMore,
    busy,
    problem,
  ];
}

/// One of the operator's lists (Halkyon's ADR 0021, D62): those
/// waiting, the accounts, the people granted assistants, as [_read] gives
/// them a page from an offset on, found by the start of a handle where it
/// takes one; each action one at a time, with what it made of the item in
/// its place. The next page reads on from as many as are listed: an item
/// an action takes off is gone from the instance's list too.
class OperatorListCubit<T>(
  final Future<List<T>> Function(String query, int offset) _read,

  /// What names an item, to act on it and to list it once.
  final String Function(T item) _idOf,
) extends Cubit<OperatorListState<T>> {
  this : super(OperatorListState<T>());

  /// Which read answered last, so an older answer arriving late is
  /// dropped.
  var _reads = 0;

  /// Reads the first page of those the query finds.
  Future<void> load() async {
    final read = ++_reads;
    try {
      final page = await _read(state.query, 0);
      if (!isClosed && read == _reads) {
        emit(
          state.copyWith(
            loading: false,
            readable: true,
            items: page,
            more: page.length >= operatorPageSize,
            loadingMore: false,
          ),
        );
      }
    } on Object catch (error) {
      log('Reading a list failed: ${error.runtimeType}', name: 'Auth');
      if (!isClosed && read == _reads) {
        emit(
          state.copyWith(
            loading: false,
            unreadable: _failure(error),
            items: const [],
            more: false,
            loadingMore: false,
          ),
        );
      }
    }
  }

  /// Finds those whose handle starts with [query], as it is typed.
  Future<void> find(String query) {
    emit(state.copyWith(query: query));
    return load();
  }

  /// Reads the next page, where more may follow and none is being read.
  Future<void> more() async {
    if (!state.more || state.loading || state.loadingMore) {
      return;
    }
    final read = _reads;
    emit(state.copyWith(loadingMore: true));
    try {
      final page = await _read(state.query, state.items.length);
      if (!isClosed && read == _reads) {
        final listed = {for (final item in state.items) _idOf(item)};
        emit(
          state.copyWith(
            items: [
              ...state.items,
              ...page.where((item) => !listed.contains(_idOf(item))),
            ],
            more: page.length >= operatorPageSize,
            loadingMore: false,
          ),
        );
      }
    } on Object catch (error) {
      log('Reading more failed: ${error.runtimeType}', name: 'Auth');
      if (!isClosed && read == _reads) {
        emit(state.copyWith(loadingMore: false, problem: _failure(error)));
      }
    }
  }

  /// Does [action] to the item [id] names, where nothing else is under
  /// way, then puts in its place what [after] makes of it, whether
  /// [action] failed (its failure given) or not: null takes it off the
  /// list. A failure is the state's `problem`.
  Future<void> act(
    String id,
    Future<void> Function() action, {
    required FutureOr<T?> Function(T item, OperatorFailed? failed) after,
  }) async {
    if (state.busy != null) {
      return;
    }
    emit(state.copyWith(busy: id, clearProblem: true));
    OperatorFailed? failed;
    try {
      await action();
    } on Object catch (error) {
      log('An operator action failed: ${error.runtimeType}', name: 'Auth');
      failed = _failure(error);
    }
    final items = <T>[];
    for (final item in state.items) {
      if (_idOf(item) != id) {
        items.add(item);
      } else if (await after(item, failed) case final made?) {
        items.add(made);
      }
    }
    if (!isClosed) {
      emit(state.copyWith(items: items, clearBusy: true, problem: failed));
    }
  }

  static OperatorFailed _failure(Object error) => error is OperatorFailed
      ? error
      : const OperatorFailed(OperatorProblem.failed);
}
