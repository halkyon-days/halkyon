import 'dart:async';
import 'dart:developer';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_core/halkyone_core.dart' show SerialQueue;
import 'package:halkyone_halkyon_core/feature/learning_path/data/learning_path_repository.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/model/exercise.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/model/learning_path_step.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/model/step_content.dart';
import 'package:halkyone_halkyon_flutter/src/core/editor/save_status.dart';

/// Writes one step of a learning path, saving as the person goes, as a
/// note's editor does (`NoteEditorBloc`): after [_idleSave] without typing,
/// when asked (the app going to the background), and when it closes, without
/// the person waiting for it.
///
/// Each save builds on the revisions the editor started from, so what
/// another device wrote meanwhile merges with it (ADR 0003); a step devices
/// changed differently is read-only until the person keeps one version of
/// every field in conflict.
class StepEditorBloc(
  final LearningPathRepository _paths,
  final String _pathId,
  final String _stepId, {
  final Duration _idleSave = const Duration(seconds: 5),
}) extends Bloc<StepEditorEvent, StepEditorState> {
  this
    : super(
        StepEditorState(
          kind: StepKind.info,
          content: StepContent.empty(StepKind.info),
          saved: StepContent.empty(StepKind.info),
        ),
      ) {
    on<StepEditorEventStarted>(_onStarted);
    on<StepEditorEventChanged>(_onChanged);
    on<StepEditorEventVersionChosen>(_onVersionChosen);
    on<StepEditorEventSaveRequested>((event, emit) => _save(emit));
  }

  /// What the next save builds on; kept here as the save when the bloc
  /// closes can't wait for a state to be emitted.
  var _base = <String>{};
  var _seen = false;
  var _gone = false;
  var _savedHere = false;
  final _writes = SerialQueue();
  Timer? _idle;

  @override
  Future<void> close() async {
    _idle?.cancel();
    // Leaving the step saves it; the write outlives the screen.
    if (state.canSave) {
      try {
        await _write(state.content.normalized);
      } on Object catch (error) {
        log('Saving a step on leaving failed', name: 'Paths', error: error);
      }
    }
    await super.close();
  }

  Future<void> _onStarted(
    StepEditorEventStarted event,
    Emitter<StepEditorState> emit,
  ) => emit.forEach(
    _paths.watchSteps(_pathId),
    onData: _withStored,
    onError: (error, _) {
      log('Reading steps failed', name: 'Paths', error: error);
      return state;
    },
  );

  /// The state with the path's stored [steps]: a step with nothing unsaved
  /// takes the stored one whole (its content only when it differs from the
  /// person's); one with unsaved changes keeps them and the revisions they
  /// started from, so its save merges with what came.
  StepEditorState _withStored(List<LearningPathStep> steps) {
    final step = steps.where((step) => step.id == _stepId).firstOrNull;
    if (step == null) {
      if (_seen || !state.loaded) {
        _gone = true;
        _idle?.cancel();
        return state.copyWith(loaded: true, gone: true);
      }
      return state;
    }
    if (!_seen) {
      _seen = true;
      _base = step.heads;
      return state.copyWith(
        loaded: true,
        kind: step.kind,
        content: step.content,
        saved: step.content,
        conflicts: step.conflicts,
      );
    }
    if (state.isDirty || state.status == EditorSaveStatus.saving) {
      return state.copyWith(saved: step.content);
    }
    _base = step.heads;
    final replaced = step.content != state.content.normalized;
    return state.copyWith(
      saved: step.content,
      content: replaced ? step.content : null,
      conflicts: step.conflicts,
      resolved: const {},
      revision: replaced ? state.revision + 1 : null,
    );
  }

  void _onChanged(StepEditorEventChanged event, Emitter<StepEditorState> emit) {
    if (state.unresolved.isNotEmpty || _gone || !state.loaded) {
      return;
    }
    final content = state.content.withField(event.field, event.value);
    if (content == state.content) {
      return;
    }
    final changed = state.copyWith(content: content);
    emit(
      changed.copyWith(
        status: switch (state.status) {
          EditorSaveStatus.saving => null,
          _ when changed.isDirty => EditorSaveStatus.editing,
          _ when _savedHere => EditorSaveStatus.saved,
          _ => EditorSaveStatus.clean,
        },
      ),
    );
    _idle?.cancel();
    _idle = Timer(_idleSave, () {
      if (!isClosed) {
        add(const StepEditorEventSaveRequested());
      }
    });
  }

  Future<void> _onVersionChosen(
    StepEditorEventVersionChosen event,
    Emitter<StepEditorState> emit,
  ) async {
    emit(
      state.copyWith(
        content: state.content.withField(event.field, event.version),
        resolved: {...state.resolved, event.field},
        revision: state.revision + 1,
      ),
    );
    if (state.unresolved.isEmpty) {
      await _save(emit);
    }
  }

  Future<void> _save(Emitter<StepEditorState> emit) async {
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
          saved: written ?? state.saved,
          conflicts: settling ? const {} : null,
          resolved: settling ? const {} : null,
          status: state.content.normalized == content
              ? EditorSaveStatus.saved
              : EditorSaveStatus.editing,
        ),
      );
    } on Object catch (error) {
      log('Saving a step failed', name: 'Paths', error: error);
      emit(state.copyWith(status: EditorSaveStatus.failed));
    }
  }

  /// Writes [content] on top of [_base], one write after another; returns
  /// it once written, or null for a deleted step.
  Future<StepContent?> _write(StepContent content) => _writes.run(() async {
    if (_gone) {
      return null;
    }
    _base = {await _paths.saveStep(_stepId, content, basedOn: _base)};
    return content;
  });
}

/// The step as its editor holds it.
final class const StepEditorState({
  /// What kind of step it is.
  required final StepKind kind,

  /// The content as the person has it now.
  required final StepContent content,

  /// The content as stored.
  required final StepContent saved,

  /// Whether the step was read.
  final bool loaded = false,

  /// How saving stands.
  final EditorSaveStatus status = EditorSaveStatus.clean,

  /// The fields devices changed differently, with every version.
  final Map<StepField, List<Object?>> conflicts = const {},

  /// The fields in conflict the person kept a version of.
  final Set<StepField> resolved = const {},

  /// Counts the times the content was replaced from outside the editors,
  /// which then show it anew.
  final int revision = 0,

  /// Whether the step was deleted, here or on another device.
  final bool gone = false,
}) with Equatable {
  /// The fields in conflict still waiting for a version.
  Set<StepField> get unresolved => conflicts.keys.toSet().difference(resolved);

  /// Whether it differs from what is stored, or settles a conflict.
  bool get isDirty =>
      content.normalized != saved ||
      (conflicts.isNotEmpty && unresolved.isEmpty);

  /// Whether saving it now would write.
  bool get canSave => isDirty && unresolved.isEmpty && !gone && loaded;

  /// This state with some fields replaced.
  StepEditorState copyWith({
    StepKind? kind,
    StepContent? content,
    StepContent? saved,
    bool? loaded,
    EditorSaveStatus? status,
    Map<StepField, List<Object?>>? conflicts,
    Set<StepField>? resolved,
    int? revision,
    bool? gone,
  }) => StepEditorState(
    kind: kind ?? this.kind,
    content: content ?? this.content,
    saved: saved ?? this.saved,
    loaded: loaded ?? this.loaded,
    status: status ?? this.status,
    conflicts: conflicts ?? this.conflicts,
    resolved: resolved ?? this.resolved,
    revision: revision ?? this.revision,
    gone: gone ?? this.gone,
  );

  @override
  List<Object?> get props => [
    kind,
    content,
    saved,
    loaded,
    status,
    conflicts,
    resolved,
    revision,
    gone,
  ];
}

/// What happens in the step's editor.
sealed class const StepEditorEvent() with Equatable {
  @override
  List<Object?> get props => const [];
}

/// The editor opens: follow the path's steps.
final class const StepEditorEventStarted() extends StepEditorEvent;

/// The person changed [field] to [value]: a title, text, an exercise,
/// feedback or the sources.
final class const StepEditorEventChanged(
  /// The field changed.
  final StepField field,

  /// Its value now, of the field's kind.
  final Object? value,
) extends StepEditorEvent {
  @override
  List<Object?> get props => [field, value];
}

/// For a field devices changed differently, the person keeps [version].
final class const StepEditorEventVersionChosen(
  /// The field in conflict.
  final StepField field,

  /// The version to keep.
  final Object? version,
) extends StepEditorEvent {
  @override
  List<Object?> get props => [field, version];
}

/// Save now, not after the pause: the app goes to the background, say.
final class const StepEditorEventSaveRequested() extends StepEditorEvent;
