import 'dart:developer';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_halkyon_core/feature/explore/data/release_copier.dart';
import 'package:halkyone_halkyon_flutter/src/feature/explore/data/explore_gateway.dart';
import 'package:halkyone_halkyon_flutter/src/feature/explore/data/explore_repository.dart';
import 'package:halkyone_halkyon_flutter/src/feature/explore/model/explore_studyset.dart';

/// Explore: published studysets found by fit, a page at a time, never by
/// popularity; and adding them to the person's library as copies.
class ExploreBloc(final ExploreRepository _explore)
    extends Bloc<ExploreEvent, ExploreState> {
  this : super(const ExploreState()) {
    on<ExploreEventFiltered>(_onFiltered);
    on<ExploreEventMoreRequested>(_onMore);
    on<ExploreEventAddRequested>(_onAdd);
  }

  /// Counts the listings asked for, so an answer to one overtaken by a
  /// newer one is dropped.
  var _query = 0;

  Future<void> _onFiltered(
    ExploreEventFiltered event,
    Emitter<ExploreState> emit,
  ) async {
    final query = ++_query;
    emit(
      state.copyWith(
        status: ExploreStatus.loading,
        filter: event.filter,
        studysets: const [],
        hasMore: false,
      ),
    );
    try {
      final (copies, held, (:page, :hasMore), licenses) = await (
        _explore.copies(),
        _explore.held(),
        _explore.list(event.filter),
        // Asked once, until an answer names some.
        state.licenses.isEmpty ? _licenses() : Future.value(state.licenses),
      ).wait;
      if (query != _query) {
        return;
      }
      emit(
        state.copyWith(
          status: ExploreStatus.ready,
          studysets: page,
          hasMore: hasMore,
          copies: copies,
          held: held,
          licenses: licenses,
        ),
      );
    } on Object catch (error) {
      log('Reading Explore failed', name: 'Explore', error: error);
      if (query == _query) {
        emit(state.copyWith(status: ExploreStatus.unreachable));
      }
    }
  }

  /// The licences in use on Explore; none from an instance that can't
  /// say, which leaves choosing one out (an instance from before 17 Nov
  /// 2026).
  Future<List<String>> _licenses() async {
    try {
      return await _explore.licenses();
    } on Object catch (error) {
      log('Reading the licences in use failed', name: 'Explore', error: error);
      return const [];
    }
  }

  Future<void> _onMore(
    ExploreEventMoreRequested event,
    Emitter<ExploreState> emit,
  ) async {
    if (state.status != ExploreStatus.ready ||
        !state.hasMore ||
        state.loadingMore) {
      return;
    }
    final query = _query;
    emit(state.copyWith(loadingMore: true));
    try {
      final (:page, :hasMore) = await _explore.list(
        state.filter,
        offset: state.studysets.length,
      );
      if (query != _query) {
        return;
      }
      emit(
        state.copyWith(
          studysets: [...state.studysets, ...page],
          hasMore: hasMore,
          loadingMore: false,
        ),
      );
    } on Object catch (error) {
      log('Reading more of Explore failed', name: 'Explore', error: error);
      if (query == _query) {
        emit(
          state.copyWith(
            loadingMore: false,
            outcome: const ExploreNotReached(),
          ),
        );
      }
    }
  }

  Future<void> _onAdd(
    ExploreEventAddRequested event,
    Emitter<ExploreState> emit,
  ) async {
    final studyset = event.studyset;
    if (state.adding.containsKey(studyset.publicId)) {
      return;
    }
    emit(state.copyWith(adding: {...state.adding, studyset.publicId: null}));
    try {
      final id = await _explore.addToLibrary(
        studyset,
        version: event.version,
        onProgress: (done) => emit(
          state.copyWith(adding: {...state.adding, studyset.publicId: done}),
        ),
      );
      emit(
        state.copyWith(
          adding: {...state.adding}..remove(studyset.publicId),
          copies: {...state.copies, studyset.publicId: id},
          outcome: ExploreAdded(id),
        ),
      );
    } on ReleaseUnreadable {
      emit(
        state.copyWith(
          adding: {...state.adding}..remove(studyset.publicId),
          outcome: const ExploreNeedsNewerApp(),
        ),
      );
    } on Object catch (error) {
      log('Adding to the library failed', name: 'Explore', error: error);
      emit(
        state.copyWith(
          adding: {...state.adding}..remove(studyset.publicId),
          outcome: switch (error) {
            InstanceUnreachable() => const ExploreNotReached(),
            InstanceFailed() => const ExploreNotGivenOut(),
            _ => const ExploreNotWritten(),
          },
        ),
      );
    }
  }
}

/// Where Explore's listing stands.
enum ExploreStatus() {
  loading,
  ready,
  unreachable,
}

/// What a request came to, said once.
sealed class const ExploreOutcome() with Equatable {
  @override
  List<Object?> get props => const [];
}

/// A copy was made: the top studyset [studysetId].
final class const ExploreAdded(final String studysetId) extends ExploreOutcome {
  @override
  List<Object?> get props => [studysetId];
}

/// The release needs a newer version of the app; nothing was added.
final class const ExploreNeedsNewerApp() extends ExploreOutcome;

/// The instance couldn't be reached, or didn't answer in time; nothing
/// changed.
final class const ExploreNotReached() extends ExploreOutcome;

/// The instance answered with an error: it couldn't give out the studyset,
/// so nothing was added.
final class const ExploreNotGivenOut() extends ExploreOutcome;

/// Writing the copy on this device failed.
final class const ExploreNotWritten() extends ExploreOutcome;

/// Explore as its screen shows it: the [filter] and what answers it, a
/// page at a time, which of them the person has a copy of ([copies], by
/// public id, the copy's top studyset), which studysets are in their
/// library ([held]: one of theirs Explore lists opens rather than being
/// added again), which are being added and how far
/// ([adding], null before the first step), and what the last request came
/// to ([outcome], cleared by the next state).
final class const ExploreState({
  final ExploreStatus status = ExploreStatus.loading,
  final ExploreFilter filter = const ExploreFilter(),

  /// The licences in use on Explore, to narrow to one of.
  final List<String> licenses = const [],
  final List<ExploreStudyset> studysets = const [],
  final bool hasMore = false,
  final bool loadingMore = false,
  final Map<String, String> copies = const {},
  final Set<String> held = const {},
  final Map<String, double?> adding = const {},
  final ExploreOutcome? outcome,
}) with Equatable {
  /// The person's own studyset [studyset] was published from, while it is
  /// in their library; null for anyone else's.
  String? yoursOf(ExploreStudyset studyset) => switch (studyset.yours) {
    final id? when held.contains(id) => id,
    _ => null,
  };

  /// This state with what is given changed, and no outcome unless given.
  ExploreState copyWith({
    ExploreStatus? status,
    ExploreFilter? filter,
    List<String>? licenses,
    List<ExploreStudyset>? studysets,
    bool? hasMore,
    bool? loadingMore,
    Map<String, String>? copies,
    Set<String>? held,
    Map<String, double?>? adding,
    ExploreOutcome? outcome,
  }) => ExploreState(
    status: status ?? this.status,
    filter: filter ?? this.filter,
    licenses: licenses ?? this.licenses,
    studysets: studysets ?? this.studysets,
    hasMore: hasMore ?? this.hasMore,
    loadingMore: loadingMore ?? this.loadingMore,
    copies: copies ?? this.copies,
    held: held ?? this.held,
    adding: adding ?? this.adding,
    outcome: outcome,
  );

  @override
  List<Object?> get props => [
    status,
    filter,
    licenses,
    studysets,
    hasMore,
    loadingMore,
    copies,
    held,
    adding,
    outcome,
  ];
}

/// What happens in Explore.
sealed class const ExploreEvent() with Equatable {
  @override
  List<Object?> get props => const [];
}

/// Explore shows, or is asked anew for [filter]: list what answers it.
final class const ExploreEventFiltered(final ExploreFilter filter)
    extends ExploreEvent {
  @override
  List<Object?> get props => [filter];
}

/// The person asks for the next page.
final class const ExploreEventMoreRequested() extends ExploreEvent;

/// The person adds [studyset] to their library.
final class const ExploreEventAddRequested(
  final ExploreStudyset studyset, {

  /// The release to add; null for the latest.
  final int? version,
}) extends ExploreEvent {
  @override
  List<Object?> get props => [studyset, version];
}
