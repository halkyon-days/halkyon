import 'dart:async';
import 'dart:developer';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_halkyon_core/core/sync/fractional_position.dart';
import 'package:halkyone_halkyon_core/feature/note/data/note_deletions.dart';
import 'package:halkyone_halkyon_core/feature/note/data/note_repository.dart';
import 'package:halkyone_halkyon_core/feature/note/model/note.dart';

/// A studyset's notes in order, through every change, leaving out those
/// whose deletion can still be undone; moves them.
class NoteListBloc(
  final NoteRepository _notes,
  final NoteDeletions _deletions,
  final String _studysetId,
) extends Bloc<NoteListEvent, NoteListState> {
  this : super(const NoteListState()) {
    on<NoteListEventStarted>(_onStarted);
    on<NoteListEventMoveRequested>((event, emit) {
      // The list takes the new order at once; the stored one follows.
      emit(
        state.copyWith(
          notes: movedTo(
            state.notes,
            (note) => note.id == event.id,
            event.toIndex,
          ),
        ),
      );
      return _notes.move(
        _studysetId,
        event.id,
        toIndex: event.toIndex,
        hidden: _pending,
      );
    });
  }

  /// The notes as last read, and whether they were read at all.
  List<Note>? _all;
  var _pending = <String>{};

  Future<void> _onStarted(
    NoteListEventStarted event,
    Emitter<NoteListState> emit,
  ) async {
    await Future.wait([
      emit.forEach(
        _notes.watch(_studysetId),
        onData: (notes) {
          _all = notes;
          return _listed();
        },
        onError: (error, _) {
          log('Reading notes failed', name: 'Notes', error: error);
          return state.copyWith(loaded: true, failed: true);
        },
      ),
      emit.forEach(
        _deletions.watchPending(),
        onData: (pending) {
          _pending = pending;
          return _all == null ? state : _listed();
        },
      ),
    ]);
  }

  NoteListState _listed() => NoteListState(
    loaded: true,
    notes: [
      for (final note in _all ?? const <Note>[])
        if (!_pending.contains(note.id)) note,
    ],
  );
}

/// A studyset's notes, as the list shows them.
final class const NoteListState({
  /// Whether the notes were read.
  final bool loaded = false,

  /// The notes, in order.
  final List<Note> notes = const [],

  /// Whether the last read failed; the next change reads again.
  final bool failed = false,
}) with Equatable {
  /// This state with some fields replaced.
  NoteListState copyWith({bool? loaded, List<Note>? notes, bool? failed}) =>
      NoteListState(
        loaded: loaded ?? this.loaded,
        notes: notes ?? this.notes,
        failed: failed ?? this.failed,
      );

  @override
  List<Object?> get props => [loaded, notes, failed];
}

/// What happens in the list.
sealed class const NoteListEvent() with Equatable {
  @override
  List<Object?> get props => const [];
}

/// The list opens: follow the studyset's notes and the deletions.
final class const NoteListEventStarted() extends NoteListEvent;

/// Move the note [id] to [toIndex].
final class const NoteListEventMoveRequested(
  /// The note's id.
  final String id,

  /// Where it goes, counted in the list without it.
  final int toIndex,
) extends NoteListEvent {
  @override
  List<Object?> get props => [id, toIndex];
}
