import 'dart:async';
import 'dart:developer';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_core/halkyone_core.dart' show SerialQueue;
import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:halkyone_halkyon_core/feature/note/data/note_repository.dart';
import 'package:halkyone_halkyon_core/feature/note/model/note.dart';
import 'package:halkyone_halkyon_core/feature/note/model/note_content.dart';
import 'package:halkyone_halkyon_core/feature/tag/data/tag_repository.dart';
import 'package:halkyone_halkyon_core/feature/tag/model/tagging.dart';
import 'package:halkyone_halkyon_flutter/src/core/editor/save_status.dart';

/// Writes one note of a studyset, saving as the person goes (decided
/// 2026-10-02): after [_idleSave] without typing, when asked (the app going
/// to the background), and when it closes (the person leaving the note),
/// without the person waiting for it.
///
/// Each save builds on the revisions the editor started from, so what
/// another device wrote meanwhile stands beside it and merges with it (ADR
/// 0003). A note devices changed differently waits, unsaved, until the person
/// keeps one version of every field in conflict. A new note is created by
/// its first save; one left blank never is.
class NoteEditorBloc(
  final NoteRepository _notes,
  final TagRepository _tags,
  final String _studysetId, {

  /// The note to open; a new one without. Set by a new note's first save;
  /// kept here rather than only in the state, as the save when the bloc
  /// closes can't wait for a state to be emitted.
  var String? _noteId,
  final Duration _idleSave = const Duration(seconds: 5),
}) extends Bloc<NoteEditorEvent, NoteEditorState> {
  this
    : super(
        NoteEditorState(
          noteId: _noteId,
          content: NoteContent.empty(),
          saved: NoteContent.empty(),
        ),
      ) {
    on<NoteEditorEventStarted>(_onStarted);
    on<NoteEditorEventTitleChanged>(
      (event, emit) => _change(
        emit,
        state.content.withField(NoteField.title, event.title),
      ),
    );
    on<NoteEditorEventBodyChanged>(
      (event, emit) =>
          _change(emit, state.content.withField(NoteField.body, event.body)),
    );
    on<NoteEditorEventVersionChosen>(_onVersionChosen);
    on<NoteEditorEventTagsChanged>(_onTagsChanged);
    on<NoteEditorEventSaveRequested>((event, emit) => _save(emit));
  }

  /// What the next save builds on, kept here for the same reason.
  var _base = <String>{};

  /// Whether the note was saved since the editor opened.
  var _savedHere = false;

  /// Whether the note was in the list once: missing afterwards, it is gone.
  var _seen = false;

  /// Whether the note was deleted, here or elsewhere: nothing saves into it.
  var _gone = false;

  final _writes = SerialQueue();
  Timer? _idle;

  @override
  Future<void> close() async {
    _idle?.cancel();
    // Leaving the note saves it; the write outlives the screen.
    if (state.canSave) {
      try {
        await _write(state.content.normalized);
      } on Object catch (error) {
        log('Saving a note on leaving failed', name: 'Notes', error: error);
      }
    }
    await super.close();
  }

  Future<void> _onStarted(
    NoteEditorEventStarted event,
    Emitter<NoteEditorState> emit,
  ) async {
    await Future.wait([
      emit.forEach(
        _notes.watch(_studysetId),
        onData: _withStored,
        onError: (error, _) {
          log('Reading notes failed', name: 'Notes', error: error);
          return state.copyWith(loaded: true);
        },
      ),
      emit.forEach(
        _tags.watch(),
        onData: _withTagging,
        // Without tags the note can still be written.
        onError: (_, _) => state,
      ),
    ]);
  }

  /// The state with the studyset's stored [notes]. A note with nothing
  /// unsaved takes the stored one whole (its content only when it differs
  /// from the person's, so a title being typed keeps its last space); one
  /// with unsaved changes keeps them and the revisions they started from, so
  /// its save merges with what came.
  NoteEditorState _withStored(List<Note> notes) {
    final id = _noteId;
    if (id == null) {
      return state.copyWith(loaded: true);
    }
    final note = notes.where((note) => note.id == id).firstOrNull;
    if (note == null) {
      // A note opened by its id is missing at once; one created here only
      // once it was seen, as a list read before the write lacks it.
      if (_seen || !state.loaded) {
        _gone = true;
        _idle?.cancel();
        return state.copyWith(loaded: true, gone: true);
      }
      return state;
    }
    _seen = true;
    if (state.isDirty || state.status == EditorSaveStatus.saving) {
      return state.copyWith(loaded: true, saved: note.content);
    }
    _base = note.heads;
    final replaced = note.content != state.content.normalized;
    return state.copyWith(
      loaded: true,
      saved: note.content,
      content: replaced ? note.content : null,
      conflicts: note.conflicts,
      resolved: const {},
      revision: replaced ? state.revision + 1 : null,
    );
  }

  /// The state with the person's [tagging]: the note's stored tags, and as
  /// chosen unless the person chose others.
  NoteEditorState _withTagging(Tagging tagging) {
    final id = _noteId;
    if (id == null) {
      return state;
    }
    final stored = {for (final tag in tagging.ofNote(id)) tag.id};
    final unchanged = _sameSet(state.tagIds, state.savedTagIds);
    return state.copyWith(
      tagging: tagging,
      savedTagIds: stored,
      tagIds: unchanged ? stored : null,
    );
  }

  void _change(Emitter<NoteEditorState> emit, NoteContent content) {
    // Read-only until a version of every field in conflict is kept; nothing
    // goes into a deleted note.
    if (state.unresolved.isNotEmpty || _gone || content == state.content) {
      return;
    }
    final changed = state.copyWith(content: content);
    emit(
      changed.copyWith(
        status: switch (state.status) {
          EditorSaveStatus.saving => null,
          _ when changed.isDirty => EditorSaveStatus.editing,
          // Back to what is stored, as a space at a title's end is.
          _ when _savedHere => EditorSaveStatus.saved,
          _ => EditorSaveStatus.clean,
        },
      ),
    );
    _idle?.cancel();
    _idle = Timer(_idleSave, () {
      if (!isClosed) {
        add(const NoteEditorEventSaveRequested());
      }
    });
  }

  Future<void> _onVersionChosen(
    NoteEditorEventVersionChosen event,
    Emitter<NoteEditorState> emit,
  ) async {
    emit(
      state.copyWith(
        content: state.content.withField(event.field, event.version),
        resolved: {...state.resolved, event.field},
        // The editor shows the version kept.
        revision: state.revision + 1,
      ),
    );
    if (state.unresolved.isEmpty) {
      await _save(emit);
    }
  }

  Future<void> _onTagsChanged(
    NoteEditorEventTagsChanged event,
    Emitter<NoteEditorState> emit,
  ) async {
    emit(state.copyWith(tagIds: event.tagIds));
    if (_noteId case final id? when !_gone) {
      try {
        await _tags.setTagsOfNote(id, event.tagIds);
      } on Object catch (error) {
        log('Saving tags failed', name: 'Notes', error: error);
      }
    }
  }

  Future<void> _save(Emitter<NoteEditorState> emit) async {
    _idle?.cancel();
    if (!state.canSave || state.status == EditorSaveStatus.saving) {
      return;
    }
    final content = state.content.normalized;
    final settling = state.conflicts.isNotEmpty;
    emit(state.copyWith(status: EditorSaveStatus.saving));
    try {
      final written = await _write(content);
      _savedHere = _savedHere || written != null;
      emit(
        state.copyWith(
          noteId: _noteId,
          saved: written ?? state.saved,
          conflicts: settling ? const {} : null,
          resolved: settling ? const {} : null,
          // Changed again while saving: the pause after it saves that.
          status: state.content.normalized == content
              ? EditorSaveStatus.saved
              : EditorSaveStatus.editing,
        ),
      );
    } on Object catch (error) {
      log('Saving a note failed', name: 'Notes', error: error);
      emit(state.copyWith(status: EditorSaveStatus.failed));
    }
  }

  /// Writes [content] on top of [_base], one write after another; returns
  /// it once written, or null when nothing was (a blank new note, or a
  /// deleted one).
  Future<NoteContent?> _write(NoteContent content) => _writes.run(() async {
    if (_gone) {
      return null;
    }
    if (_noteId case final id?) {
      _base = {await _notes.saveEdit(id, content, basedOn: _base)};
      return content;
    }
    if (content.isBlank) {
      return null;
    }
    final created = await _notes.create(_studysetId, content);
    _noteId = created.noteId;
    _base = {created.revisionId};
    return content;
  });
}

bool _sameSet(Set<String> a, Set<String> b) =>
    a.length == b.length && a.containsAll(b);

/// The note as the editor holds it.
final class const NoteEditorState({
  /// The content as the person has it now.
  required final NoteContent content,

  /// The content as stored.
  required final NoteContent saved,

  /// The note's id; null for a new note until its first save.
  final String? noteId,

  /// Whether the studyset's notes were read.
  final bool loaded = false,

  /// How saving stands.
  final EditorSaveStatus status = EditorSaveStatus.clean,

  /// The fields devices changed differently, with every version, oldest
  /// first.
  final Map<NoteField, List<Object?>> conflicts = const {},

  /// The fields in conflict the person kept a version of.
  final Set<NoteField> resolved = const {},

  /// The ids of the tags the person gave it.
  final Set<String> tagIds = const {},

  /// The ids of the tags it has as stored.
  final Set<String> savedTagIds = const {},

  /// The person's tags.
  final Tagging tagging = Tagging.empty,

  /// Counts the times the content was replaced from outside the editor
  /// (another device, a version kept), which the editor then shows anew.
  final int revision = 0,

  /// Whether the note was deleted, here or on another device.
  final bool gone = false,
}) with Equatable {
  /// The fields in conflict still waiting for a version.
  Set<NoteField> get unresolved => conflicts.keys.toSet().difference(resolved);

  /// Whether it differs from what is stored, or settles a conflict.
  bool get isDirty =>
      content.normalized != saved ||
      (conflicts.isNotEmpty && unresolved.isEmpty);

  /// Whether saving it now would write: changed, nothing in conflict left,
  /// not deleted, and not a new note left blank.
  bool get canSave =>
      isDirty &&
      unresolved.isEmpty &&
      !gone &&
      (noteId != null || !content.isBlank);

  /// This state with some fields replaced.
  NoteEditorState copyWith({
    NoteContent? content,
    NoteContent? saved,
    String? noteId,
    bool? loaded,
    EditorSaveStatus? status,
    Map<NoteField, List<Object?>>? conflicts,
    Set<NoteField>? resolved,
    Set<String>? tagIds,
    Set<String>? savedTagIds,
    Tagging? tagging,
    int? revision,
    bool? gone,
  }) => NoteEditorState(
    content: content ?? this.content,
    saved: saved ?? this.saved,
    noteId: noteId ?? this.noteId,
    loaded: loaded ?? this.loaded,
    status: status ?? this.status,
    conflicts: conflicts ?? this.conflicts,
    resolved: resolved ?? this.resolved,
    tagIds: tagIds ?? this.tagIds,
    savedTagIds: savedTagIds ?? this.savedTagIds,
    tagging: tagging ?? this.tagging,
    revision: revision ?? this.revision,
    gone: gone ?? this.gone,
  );

  @override
  List<Object?> get props => [
    content,
    saved,
    noteId,
    loaded,
    status,
    conflicts,
    resolved,
    tagIds,
    savedTagIds,
    tagging,
    revision,
    gone,
  ];
}

/// What happens in the note's editor.
sealed class const NoteEditorEvent() with Equatable {
  @override
  List<Object?> get props => const [];
}

/// The editor opens: follow the studyset's notes and the tags.
final class const NoteEditorEventStarted() extends NoteEditorEvent;

/// The person changed the title to [title].
final class const NoteEditorEventTitleChanged(
  /// The title now.
  final String title,
) extends NoteEditorEvent {
  @override
  List<Object?> get props => [title];
}

/// The person changed the text to [body].
final class const NoteEditorEventBodyChanged(
  /// The text now.
  final RichContent body,
) extends NoteEditorEvent {
  @override
  List<Object?> get props => [body];
}

/// For a field devices changed differently, the person keeps [version].
final class const NoteEditorEventVersionChosen(
  /// The field in conflict.
  final NoteField field,

  /// The version to keep.
  final Object? version,
) extends NoteEditorEvent {
  @override
  List<Object?> get props => [field, version];
}

/// The person chose the tags [tagIds].
final class const NoteEditorEventTagsChanged(
  /// The ids of the tags chosen.
  final Set<String> tagIds,
) extends NoteEditorEvent {
  @override
  List<Object?> get props => [tagIds];
}

/// Save now, not after the pause: the app goes to the background, say.
final class const NoteEditorEventSaveRequested() extends NoteEditorEvent;
