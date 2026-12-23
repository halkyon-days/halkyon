import 'dart:async';
import 'dart:developer';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_halkyon_core/core/sync/fractional_position.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/data/learning_path_repository.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/model/learning_path.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/model/learning_path_step.dart';
import 'package:halkyone_halkyon_flutter/src/feature/learning_path/data/learning_path_deletions.dart';
import 'package:halkyone_halkyon_flutter/src/feature/learning_path/data/path_import.dart';
import 'package:halkyone_halkyon_flutter/src/feature/learning_path/data/path_progress_repository.dart';

/// A studyset's learning paths in order, through every change, leaving out
/// those whose deletion can still be undone, how far each has come (its
/// steps done, and the next one), and which of them are completed: every
/// step done, and at least one step. Creates paths,
/// imports them from the import format, and starts a path's progress afresh
/// with an undo.
class PathListBloc(
  final LearningPathRepository _paths,
  final PathProgressRepository _progress,
  final LearningPathDeletions _deletions,
  final String _studysetId,
) extends Bloc<PathListEvent, PathListState> {
  this : super(const PathListState()) {
    on<PathListEventStarted>(_onStarted);
    on<PathListEventCompletionRequested>(_onCompletionRequested);
    on<PathListEventCreateRequested>((event, emit) async {
      final id = await _paths.createPath(_studysetId, event.content);
      emit(state.copyWith(created: id));
    });
    on<PathListEventImportRequested>((event, emit) async {
      // Reading the files: no path stored yet.
      final PathImportProgress reading = (
        title: '',
        path: 0,
        paths: event.files.length,
        done: 0,
      );
      emit(state.copyWith(importProgress: reading));
      // Every file is read before anything is stored, so one that can't be
      // read leaves the studyset as it was.
      final parsed = <ParsedPath>[];
      for (final file in event.files) {
        try {
          parsed.add(parsePathImport(file.source));
        } on PathImportException catch (error) {
          emit(
            state.copyWith(
              importProgress: null,
              importResult: (
                title: '',
                paths: 0,
                steps: 0,
                skippedBlocks: 0,
                file: event.files.length > 1 ? file.name : null,
                failure: error,
              ),
            ),
          );
          return;
        }
      }
      final importer = PathImporter(_paths);
      // A path and each of its steps are a share of the whole.
      final shares = parsed.fold(0, (sum, path) => sum + 1 + path.steps.length);
      var stored = 0;
      var steps = 0;
      var skippedBlocks = 0;
      for (final (index, path) in parsed.indexed) {
        void report() => emit(
          state.copyWith(
            importProgress: (
              title: path.content.title,
              path: index + 1,
              paths: parsed.length,
              done: stored / shares,
            ),
          ),
        );
        report();
        final imported = await importer.store(
          _studysetId,
          path,
          onStored: (parts) {
            stored += parts;
            report();
          },
        );
        steps += imported.steps;
        skippedBlocks += imported.skippedBlocks;
      }
      emit(
        state.copyWith(
          importProgress: null,
          importResult: (
            title: parsed.firstOrNull?.content.title ?? '',
            paths: parsed.length,
            steps: steps,
            skippedBlocks: skippedBlocks,
            file: null,
            failure: null,
          ),
        ),
      );
    });
    on<PathListEventMoveRequested>((event, emit) {
      // The list takes the new order at once; the stored one follows.
      emit(
        state.copyWith(
          paths: movedTo(
            state.paths,
            (path) => path.id == event.id,
            event.toIndex,
          ),
        ),
      );
      return _paths.movePath(
        _studysetId,
        event.id,
        toIndex: event.toIndex,
        hidden: _pending,
      );
    });
    on<PathListEventResetRequested>((event, emit) async {
      final stepIds = {
        for (final step in await _paths.stepsOf(event.id)) step.id,
      };
      final at = await _progress.reset(stepIds);
      _lastReset = (stepIds: stepIds, at: at);
    });
    on<PathListEventResetUndone>((event, emit) async {
      if (_lastReset case (:final stepIds, :final at)) {
        _lastReset = null;
        await _progress.undoReset(stepIds, at);
      }
    });
  }

  /// The paths as last read; null until they were.
  List<LearningPath>? _all;
  var _pending = <String>{};
  ({Set<String> stepIds, DateTime at})? _lastReset;

  /// How often the completion was asked for, so that a slow, older working
  /// out never overwrites a newer one.
  var _completionRequests = 0;

  Future<void> _onStarted(
    PathListEventStarted event,
    Emitter<PathListState> emit,
  ) => Future.wait([
    emit.forEach(
      _paths.watchPaths(_studysetId),
      onData: (paths) {
        _all = paths;
        // Not while closing, when no event may be added any more.
        if (!isClosed) {
          add(const PathListEventCompletionRequested());
        }
        return state.copyWith(loaded: true, paths: _shown);
      },
      onError: (error, _) {
        log('Reading paths failed', name: 'Paths', error: error);
        return state.copyWith(loaded: true, failed: true);
      },
    ),
    // Answers and changed steps change what is completed.
    emit.onEach(
      _progress.changes,
      onData: (_) {
        if (!isClosed) {
          add(const PathListEventCompletionRequested());
        }
      },
    ),
    emit.onEach(
      _deletions.watchPending(),
      onData: (pending) {
        _pending = pending;
        if (_all != null) {
          emit(state.copyWith(paths: _shown));
        }
      },
    ),
  ]);

  List<LearningPath> get _shown => [
    for (final path in _all ?? const <LearningPath>[])
      if (!_pending.contains(path.id)) path,
  ];

  Future<void> _onCompletionRequested(
    PathListEventCompletionRequested event,
    Emitter<PathListState> emit,
  ) async {
    final request = ++_completionRequests;
    final completed = <String>{};
    final started = <String>{};
    final stepsDone = <String, PathStepsDone>{};
    try {
      for (final path in _all ?? const <LearningPath>[]) {
        final steps = await _paths.stepsOf(path.id);
        final progress = await _progress.of({
          for (final step in steps) step.id: step.kind,
        });
        bool done(LearningPathStep step) => progress[step.id]?.done ?? false;
        if (steps.isNotEmpty && steps.every(done)) {
          completed.add(path.id);
        }
        if (steps.any(done)) {
          started.add(path.id);
        }
        final next = steps.indexWhere((step) => !done(step));
        stepsDone[path.id] = (
          done: steps.where(done).length,
          total: steps.length,
          next: next < 0 ? null : (step: steps[next], number: next + 1),
        );
      }
    } on Object catch (error) {
      log('Working out completion failed', name: 'Paths', error: error);
      return;
    }
    if (request == _completionRequests) {
      emit(
        state.copyWith(
          completed: completed,
          started: started,
          stepsDone: stepsDone,
          completionKnown: true,
        ),
      );
    }
  }
}

/// How an import went: the first path's title, how many paths and steps
/// came in and how many blocks were left out; or, with a `failure`, why
/// nothing came in, and of several files, the `file` it is in.
typedef ImportResult = ({
  String title,
  int paths,
  int steps,
  int skippedBlocks,
  String? file,
  PathImportException? failure,
});

/// A file in the paths' import format: its name and its text.
typedef PathFile = ({String name, String source});

/// How far an import has come: the path being stored (its `title`, the
/// `path`th of `paths`, from 1; 0 and no title while the files are read) and
/// the share of everything stored, from 0 to 1 (`done`).
typedef PathImportProgress = ({String title, int path, int paths, double done});

/// How far a path has come: how many of its steps are done, of how many,
/// and the first step not done (its place in the path, from 1); null once
/// every step is.
typedef PathStepsDone = ({
  int done,
  int total,
  ({LearningPathStep step, int number})? next,
});

/// A studyset's paths, as the list shows them.
final class const PathListState({
  /// Whether the paths were read.
  final bool loaded = false,

  /// The paths, in order.
  final List<LearningPath> paths = const [],

  /// The ids of the paths completed.
  final Set<String> completed = const {},

  /// The ids of the paths with a step done, completed or not.
  final Set<String> started = const {},

  /// How far each path has come, by its id, once [completionKnown].
  final Map<String, PathStepsDone> stepsDone = const {},

  /// Whether [completed] was worked out at least once.
  final bool completionKnown = false,

  /// The path just created here, to open; null before any.
  final String? created,

  /// How the last import here went: what came in, or why nothing did;
  /// null before any.
  final ImportResult? importResult,

  /// How far the import running here has come; null while none runs.
  final PathImportProgress? importProgress,

  /// Whether the last read failed; the next change reads again.
  final bool failed = false,
}) with Equatable {
  /// Whether paths are being imported.
  bool get importing => importProgress != null;

  /// Whether some path is not completed yet.
  bool get hasOpenPaths => paths.any((path) => !completed.contains(path.id));

  /// The first path not completed yet, in order, once completion is known;
  /// null without one.
  LearningPath? get nextOpenPath => !completionKnown
      ? null
      : paths.where((path) => !completed.contains(path.id)).firstOrNull;

  /// This state with some fields replaced.
  PathListState copyWith({
    bool? loaded,
    List<LearningPath>? paths,
    Set<String>? completed,
    Set<String>? started,
    Map<String, PathStepsDone>? stepsDone,
    bool? completionKnown,
    String? created,
    ImportResult? importResult,
    Object? importProgress = _keep,
    bool? failed,
  }) => PathListState(
    loaded: loaded ?? this.loaded,
    paths: paths ?? this.paths,
    completed: completed ?? this.completed,
    started: started ?? this.started,
    stepsDone: stepsDone ?? this.stepsDone,
    completionKnown: completionKnown ?? this.completionKnown,
    created: created ?? this.created,
    importResult: importResult ?? this.importResult,
    importProgress: identical(importProgress, _keep)
        ? this.importProgress
        : importProgress as PathImportProgress?,
    failed: failed ?? this.failed,
  );

  @override
  List<Object?> get props => [
    loaded,
    paths,
    completed,
    started,
    stepsDone,
    completionKnown,
    created,
    importResult,
    importProgress,
    failed,
  ];
}

/// What [PathListState.copyWith] takes to keep a field as it is.
const _keep = Object();

/// What happens in the list.
sealed class const PathListEvent() with Equatable {
  @override
  List<Object?> get props => const [];
}

/// The list opens: follow the paths, the answers and the deletions.
final class const PathListEventStarted() extends PathListEvent;

/// Work out anew which paths are completed, as after an answer.
final class const PathListEventCompletionRequested() extends PathListEvent;

/// Create a path with [content] at the end.
final class const PathListEventCreateRequested(
  /// What the new path says about itself.
  final LearningPathContent content,
) extends PathListEvent {
  @override
  List<Object?> get props => [content];
}

/// Import the paths in [files], in the import format, in this order.
final class const PathListEventImportRequested(
  /// The files.
  final List<PathFile> files,
) extends PathListEvent {
  @override
  List<Object?> get props => [files];
}

/// Move the path [id] to [toIndex].
final class const PathListEventMoveRequested(
  /// The path's id.
  final String id,

  /// Where it goes.
  final int toIndex,
) extends PathListEvent {
  @override
  List<Object?> get props => [id, toIndex];
}

/// Start the path [id]'s progress afresh.
final class const PathListEventResetRequested(
  /// The path's id.
  final String id,
) extends PathListEvent {
  @override
  List<Object?> get props => [id];
}

/// Take the last fresh start back.
final class const PathListEventResetUndone() extends PathListEvent;
