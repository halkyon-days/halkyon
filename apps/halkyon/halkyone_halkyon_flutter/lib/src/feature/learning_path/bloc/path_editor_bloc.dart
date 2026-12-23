import 'dart:async';
import 'dart:developer';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:halkyone_halkyon_core/core/sync/fractional_position.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/data/learning_path_repository.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/model/exercise.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/model/learning_path.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/model/learning_path_step.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/model/step_content.dart';
import 'package:halkyone_halkyon_core/feature/tag/data/tag_repository.dart';
import 'package:halkyone_halkyon_core/feature/tag/model/tagging.dart';
import 'package:halkyone_halkyon_flutter/src/feature/learning_path/data/learning_path_deletions.dart';

/// Writes a learning path: its own content (title, secondary title,
/// description), saved after [_idleSave] without typing and when the bloc
/// closes, the last writer winning, as a studyset's; its tags; and its
/// steps, added, moved and (through [StepDeletions]) deleted. A blank title
/// is never saved.
class PathEditorBloc(
  final LearningPathRepository _paths,
  final TagRepository _tags,
  final StepDeletions _stepDeletions,
  final String _studysetId,
  final String _pathId, {
  final Duration _idleSave = const Duration(seconds: 1),
}) extends Bloc<PathEditorEvent, PathEditorState> {
  this : super(PathEditorState(content: LearningPathContent.titled(''))) {
    on<PathEditorEventStarted>(_onStarted);
    on<PathEditorEventTitleChanged>(
      (event, emit) => _change(emit, (c) => _with(c, title: event.title)),
    );
    on<PathEditorEventSecondaryTitleChanged>(
      (event, emit) =>
          _change(emit, (c) => _with(c, secondaryTitle: event.secondaryTitle)),
    );
    on<PathEditorEventDescriptionChanged>(
      (event, emit) =>
          _change(emit, (c) => _with(c, description: event.description)),
    );
    on<PathEditorEventSaveRequested>((event, emit) => _save(emit));
    on<PathEditorEventTagsChanged>((event, emit) async {
      emit(state.copyWith(tagIds: event.tagIds));
      await _tags.setTagsOfPath(_pathId, event.tagIds);
    });
    on<PathEditorEventStepAdded>((event, emit) async {
      final created = await _paths.createStep(
        _pathId,
        event.kind,
        StepContent.empty(event.kind),
      );
      emit(state.copyWith(added: created.stepId));
    });
    on<PathEditorEventStepMoved>((event, emit) {
      // The list takes the new order at once; the stored one follows.
      emit(
        state.copyWith(
          steps: movedTo(
            state.steps,
            (step) => step.id == event.stepId,
            event.toIndex,
          ),
        ),
      );
      return _paths.moveStep(
        _pathId,
        event.stepId,
        toIndex: event.toIndex,
        hidden: _pending,
      );
    });
  }

  List<LearningPathStep>? _steps;
  var _pending = <String>{};
  Timer? _idle;

  @override
  Future<void> close() async {
    _idle?.cancel();
    // Leaving the path saves it; the write outlives the screen.
    if (state.canSave) {
      try {
        await _paths.updatePath(_pathId, state.content);
      } on Object catch (error) {
        log('Saving a path on leaving failed', name: 'Paths', error: error);
      }
    }
    await super.close();
  }

  Future<void> _onStarted(
    PathEditorEventStarted event,
    Emitter<PathEditorState> emit,
  ) => Future.wait([
    emit.forEach(
      _paths.watchPaths(_studysetId),
      onData: (paths) {
        final path = paths.where((path) => path.id == _pathId).firstOrNull;
        if (path == null) {
          _idle?.cancel();
          return state.copyWith(loaded: true, gone: true);
        }
        // Content the person hasn't changed takes the stored one.
        return state.copyWith(
          loaded: true,
          saved: path.content,
          content: state.isDirty ? null : path.content,
        );
      },
      onError: (error, _) {
        log('Reading the path failed', name: 'Paths', error: error);
        return state;
      },
    ),
    emit.forEach(
      _paths.watchSteps(_pathId),
      onData: (steps) {
        _steps = steps;
        return state.copyWith(steps: _shownSteps);
      },
      onError: (_, _) => state,
    ),
    emit.forEach(
      _stepDeletions.watchPending(),
      onData: (pending) {
        _pending = pending;
        return state.copyWith(steps: _shownSteps);
      },
    ),
    emit.forEach(
      _tags.watch(),
      onData: (tagging) {
        final stored = {for (final tag in tagging.ofPath(_pathId)) tag.id};
        final unchanged =
            state.tagIds.length == state.savedTagIds.length &&
            state.tagIds.containsAll(state.savedTagIds);
        return state.copyWith(
          tagging: tagging,
          savedTagIds: stored,
          tagIds: unchanged ? stored : null,
        );
      },
      onError: (_, _) => state,
    ),
  ]);

  List<LearningPathStep> get _shownSteps => [
    for (final step in _steps ?? const <LearningPathStep>[])
      if (!_pending.contains(step.id)) step,
  ];

  void _change(
    Emitter<PathEditorState> emit,
    LearningPathContent Function(LearningPathContent content) change,
  ) {
    if (state.gone) {
      return;
    }
    emit(state.copyWith(content: change(state.content)));
    _idle?.cancel();
    _idle = Timer(_idleSave, () {
      if (!isClosed) {
        add(const PathEditorEventSaveRequested());
      }
    });
  }

  Future<void> _save(Emitter<PathEditorState> emit) async {
    _idle?.cancel();
    if (!state.canSave) {
      return;
    }
    final content = state.content.normalized;
    try {
      await _paths.updatePath(_pathId, content);
      emit(state.copyWith(saved: content));
    } on Object catch (error) {
      log('Saving a path failed', name: 'Paths', error: error);
    }
  }
}

LearningPathContent _with(
  LearningPathContent content, {
  String? title,
  String? secondaryTitle,
  RichContent? description,
}) => LearningPathContent(
  title: title ?? content.title,
  secondaryTitle: secondaryTitle ?? content.secondaryTitle,
  description: description ?? content.description,
  published: content.published,
);

/// The path as its screen holds it.
final class const PathEditorState({
  /// Its content as the person has it now.
  required final LearningPathContent content,

  /// Its content as stored; null until read.
  final LearningPathContent? saved,

  /// Whether the path was read.
  final bool loaded = false,

  /// Whether it was deleted, here or elsewhere.
  final bool gone = false,

  /// Its steps, in order, but those whose deletion waits.
  final List<LearningPathStep> steps = const [],

  /// The person's tags.
  final Tagging tagging = Tagging.empty,

  /// The ids of the tags the person gave it.
  final Set<String> tagIds = const {},

  /// The ids of the tags it has as stored.
  final Set<String> savedTagIds = const {},

  /// The step just added here, to open; null before any.
  final String? added,
}) with Equatable {
  /// Whether its content differs from what is stored.
  bool get isDirty => saved != null && content.normalized != saved;

  /// Whether saving now would write: changed, still there, and titled.
  bool get canSave => isDirty && !gone && content.normalized.title.isNotEmpty;

  /// This state with some fields replaced.
  PathEditorState copyWith({
    LearningPathContent? content,
    LearningPathContent? saved,
    bool? loaded,
    bool? gone,
    List<LearningPathStep>? steps,
    Tagging? tagging,
    Set<String>? tagIds,
    Set<String>? savedTagIds,
    String? added,
  }) => PathEditorState(
    content: content ?? this.content,
    saved: saved ?? this.saved,
    loaded: loaded ?? this.loaded,
    gone: gone ?? this.gone,
    steps: steps ?? this.steps,
    tagging: tagging ?? this.tagging,
    tagIds: tagIds ?? this.tagIds,
    savedTagIds: savedTagIds ?? this.savedTagIds,
    added: added ?? this.added,
  );

  @override
  List<Object?> get props => [
    content,
    saved,
    loaded,
    gone,
    steps,
    tagging,
    tagIds,
    savedTagIds,
    added,
  ];
}

/// What happens on the path's screen.
sealed class const PathEditorEvent() with Equatable {
  @override
  List<Object?> get props => const [];
}

/// The screen opens: follow the path, its steps and the tags.
final class const PathEditorEventStarted() extends PathEditorEvent;

/// The person changed the title.
final class const PathEditorEventTitleChanged(final String title)
    extends PathEditorEvent {
  @override
  List<Object?> get props => [title];
}

/// The person changed the secondary title.
final class const PathEditorEventSecondaryTitleChanged(
  final String secondaryTitle,
) extends PathEditorEvent {
  @override
  List<Object?> get props => [secondaryTitle];
}

/// The person changed the description.
final class const PathEditorEventDescriptionChanged(
  final RichContent description,
) extends PathEditorEvent {
  @override
  List<Object?> get props => [description];
}

/// Save now, not after the pause.
final class const PathEditorEventSaveRequested() extends PathEditorEvent;

/// The person chose the tags [tagIds].
final class const PathEditorEventTagsChanged(final Set<String> tagIds)
    extends PathEditorEvent {
  @override
  List<Object?> get props => [tagIds];
}

/// Add a step of [kind] at the end.
final class const PathEditorEventStepAdded(final StepKind kind)
    extends PathEditorEvent {
  @override
  List<Object?> get props => [kind];
}

/// Move the step [stepId] to [toIndex].
final class const PathEditorEventStepMoved(
  final String stepId,
  final int toIndex,
) extends PathEditorEvent {
  @override
  List<Object?> get props => [stepId, toIndex];
}
