import 'dart:async';
import 'dart:developer';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/data/learning_path_repository.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/model/answer.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/model/exercise.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/model/learning_path_step.dart';
import 'package:halkyone_halkyon_flutter/src/feature/learning_path/data/path_progress_repository.dart';
import 'package:halkyone_halkyon_flutter/src/feature/learning_path/model/progress.dart';
import 'package:halkyone_halkyon_flutter/src/feature/settings/data/settings_repository.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/model/study_options.dart';

/// Leads the person through a learning path, one step at a time (decided
/// 2026-10-02): it opens at the first unfinished step; an info step is
/// passed by going on, an exercise only once answered right, as often as it
/// takes; every answer goes into the log. After the last step the path is
/// finished, and the studyset's next path is named.
///
/// In the Scroll view (the person's `StudyOptions.pathView`, decided 10 Nov
/// 2026) the steps show on one page up to the first question not answered
/// right, which it stands at and which is answered in place; a text step is
/// done once its end was on screen (`PathRunnerEventRead`).
class PathRunnerBloc(
  final LearningPathRepository _paths,
  final PathProgressRepository _progress,
  final SettingsRepository _settings,
  final String _studysetId,
  final String _pathId,
) extends Bloc<PathRunnerEvent, PathRunnerState> {
  this : super(const PathRunnerState()) {
    on<PathRunnerEventStarted>(_onStarted);
    on<PathRunnerEventProgressRequested>(_onProgressRequested);
    on<PathRunnerEventAnswered>(
      (event, emit) => emit(state.withAnswer(event.answer)),
    );
    on<PathRunnerEventCheckRequested>(_onCheckRequested);
    on<PathRunnerEventContinued>(_onContinued);
    on<PathRunnerEventBack>((event, emit) {
      if (state.finished) {
        emit(state.copyWith(finished: false));
      } else if (state.index > 0) {
        emit(state.at(state.index - 1));
      }
    });
    on<PathRunnerEventRestarted>(_onRestarted);
    on<PathRunnerEventRead>(_onRead);
  }

  /// The text steps recorded as read in the Scroll view, so that each is
  /// recorded once before its progress is read anew.
  final _read = <String>{};

  Future<void> _onStarted(
    PathRunnerEventStarted event,
    Emitter<PathRunnerState> emit,
  ) async {
    final paths = await _paths.pathsOf(_studysetId);
    final at = paths.indexWhere((path) => path.id == _pathId);
    final settings = await _settings.read();
    emit(
      state.copyWith(
        nextPathId: at >= 0 && at + 1 < paths.length ? paths[at + 1].id : null,
        scroll: settings.study.pathView == PathView.scroll,
      ),
    );
    await Future.wait([
      emit.forEach(
        _paths.watchSteps(_pathId),
        onData: (steps) {
          // Not while closing, when no event may be added any more.
          if (!isClosed) {
            add(const PathRunnerEventProgressRequested());
          }
          return state.copyWith(steps: steps);
        },
        onError: (error, _) {
          log('Reading steps failed', name: 'Paths', error: error);
          return state;
        },
      ),
      emit.onEach(
        _progress.changes,
        onData: (_) {
          if (!isClosed) {
            add(const PathRunnerEventProgressRequested());
          }
        },
      ),
    ]);
  }

  Future<void> _onProgressRequested(
    PathRunnerEventProgressRequested event,
    Emitter<PathRunnerState> emit,
  ) async {
    final progress = await _progress.of({
      for (final step in state.steps) step.id: step.kind,
    });
    if (state.loaded) {
      emit(state.copyWith(progress: progress));
      return;
    }
    final read = state.copyWith(loaded: true, progress: progress);
    if (state.scroll) {
      // Opening the page: at the first question not answered right.
      emit(read.at(read.gateFrom(0)));
      return;
    }
    // Opening: at the first step not done yet, or the first.
    final first = state.steps.indexWhere(
      (step) => !(progress[step.id]?.done ?? false),
    );
    emit(read.at(first < 0 ? 0 : first));
  }

  /// Records the text step [PathRunnerEventRead.stepId] as read, in the
  /// Scroll view, where it shows and isn't done yet.
  Future<void> _onRead(
    PathRunnerEventRead event,
    Emitter<PathRunnerState> emit,
  ) async {
    final at = state.steps.indexWhere((step) => step.id == event.stepId);
    if (!state.scroll ||
        at < 0 ||
        at > state.index ||
        state.steps[at].kind.isExercise ||
        (state.progress[event.stepId]?.done ?? false) ||
        !_read.add(event.stepId)) {
      return;
    }
    await _progress.record(event.stepId, AnswerOutcome.continued);
  }

  /// Shows the first step, the progress read anew first, so that no answer
  /// from before a reset shows on it.
  Future<void> _onRestarted(
    PathRunnerEventRestarted event,
    Emitter<PathRunnerState> emit,
  ) async {
    final progress = await _progress.of({
      for (final step in state.steps) step.id: step.kind,
    });
    _read.clear();
    final afresh = state.copyWith(progress: progress, finished: false);
    emit(
      state.scroll
          ? afresh.at(afresh.gateFrom(0), checked: const {})
          : afresh.at(0),
    );
  }

  Future<void> _onCheckRequested(
    PathRunnerEventCheckRequested event,
    Emitter<PathRunnerState> emit,
  ) async {
    final step = state.step;
    final exercise = step?.content.exercise;
    final answer = state.answer;
    if (step == null || exercise == null || answer == null) {
      return;
    }
    final result = grade(exercise, answer);
    if (state.scroll && result.right) {
      // The page runs on to the next question, this one's outcome kept
      // with it.
      emit(
        state.at(
          state.gateFrom(state.index + 1),
          checked: {...state.checked, step.id: result},
        ),
      );
    } else {
      emit(state.copyWith(grade: result));
    }
    await _progress.record(
      step.id,
      result.right ? AnswerOutcome.right : AnswerOutcome.wrong,
      answer,
    );
  }

  Future<void> _onContinued(
    PathRunnerEventContinued event,
    Emitter<PathRunnerState> emit,
  ) async {
    final step = state.step;
    if (state.scroll) {
      if (state.canFinish) {
        emit(state.copyWith(finished: true));
      }
      return;
    }
    if (step == null || !state.canContinue) {
      return;
    }
    if (!step.kind.isExercise && !state.alreadyDone) {
      await _progress.record(step.id, AnswerOutcome.continued);
    }
    emit(
      state.isLast ? state.copyWith(finished: true) : state.at(state.index + 1),
    );
  }
}

/// Where the person stands in the path.
final class const PathRunnerState({
  /// Whether the steps and the progress were read.
  final bool loaded = false,

  /// The path's steps, in order.
  final List<LearningPathStep> steps = const [],

  /// Each step's progress, by its id.
  final Map<String, StepProgress> progress = const {},

  /// The index of the step shown.
  final int index = 0,

  /// What the person answered to the step shown, so far; null before.
  final ExerciseAnswer? answer,

  /// How the last check of that answer came out; null until checked, and
  /// again once the answer changed.
  final Grade? grade,

  /// Whether the path was finished just now.
  final bool finished = false,

  /// The studyset's next path, after this one; null for the last.
  final String? nextPathId,

  /// Whether the steps show on one page (the Scroll view), [index] the
  /// question it runs on to, else the last step.
  final bool scroll = false,

  /// In the Scroll view, how the questions answered right on this page
  /// came out, by their steps' ids.
  final Map<String, Grade> checked = const {},
}) with Equatable {
  /// The first question from [from] on not answered right, else the last
  /// step: where the Scroll view's page runs to.
  int gateFrom(int from) {
    for (var at = from; at < steps.length; at++) {
      if (steps[at].kind.isExercise &&
          !(progress[steps[at].id]?.done ?? false)) {
        return at;
      }
    }
    return steps.isEmpty ? 0 : steps.length - 1;
  }

  /// The steps the Scroll view shows: up to [index].
  List<LearningPathStep> get shown =>
      steps.isEmpty ? const [] : steps.sublist(0, index + 1);

  /// Whether the Scroll view's page may finish: no question left on it
  /// unanswered.
  bool get canFinish =>
      scroll &&
      step != null &&
      isLast &&
      (canContinue || checked.containsKey(step!.id));

  /// The step shown; null for a path without steps.
  LearningPathStep? get step => index < steps.length ? steps[index] : null;

  /// Whether the step shown is the last.
  bool get isLast => index >= steps.length - 1;

  /// Whether the step shown was done before.
  bool get alreadyDone => progress[step?.id]?.done ?? false;

  /// Whether the answer so far can be checked: something chosen, every item
  /// or gap filled.
  bool get canCheck => switch ((step?.content.exercise, answer)) {
    (_, SingleChoiceAnswer()) => grade == null,
    (_, MultipleChoiceAnswer(:final selected)) =>
      selected.isNotEmpty && grade == null,
    (DragAndDrop(:final items), DragAndDropAnswer(:final placements)) =>
      placements.length == items.length && grade == null,
    (final FillInTheBlank exercise, FillInTheBlankAnswer(:final words)) =>
      words.length == exercise.gaps &&
          words.every((word) => word != null) &&
          grade == null,
    _ => false,
  };

  /// Whether the person may go on: an info step, or an exercise answered
  /// right, now or before.
  bool get canContinue => switch (step) {
    null => false,
    final step when !step.kind.isExercise => true,
    _ => alreadyDone || (grade?.right ?? false),
  };

  /// This state at the step [index], its answer the right one given before,
  /// if any; with [checked] in place of the questions answered so far.
  PathRunnerState at(int index, {Map<String, Grade>? checked}) {
    final step = index < steps.length ? steps[index] : null;
    return PathRunnerState(
      loaded: loaded,
      steps: steps,
      progress: progress,
      index: index,
      answer: progress[step?.id]?.answer,
      nextPathId: nextPathId,
      scroll: scroll,
      checked: checked ?? this.checked,
    );
  }

  /// This state with [answer] as the answer so far, unchecked.
  PathRunnerState withAnswer(ExerciseAnswer answer) => PathRunnerState(
    loaded: loaded,
    steps: steps,
    progress: progress,
    index: index,
    answer: answer,
    finished: finished,
    nextPathId: nextPathId,
    scroll: scroll,
    checked: checked,
  );

  /// This state with some fields replaced.
  PathRunnerState copyWith({
    bool? loaded,
    List<LearningPathStep>? steps,
    Map<String, StepProgress>? progress,
    Grade? grade,
    bool? finished,
    String? nextPathId,
    bool? scroll,
  }) => PathRunnerState(
    loaded: loaded ?? this.loaded,
    steps: steps ?? this.steps,
    progress: progress ?? this.progress,
    index: index,
    answer: answer,
    grade: grade ?? this.grade,
    finished: finished ?? this.finished,
    nextPathId: nextPathId ?? this.nextPathId,
    scroll: scroll ?? this.scroll,
    checked: checked,
  );

  @override
  List<Object?> get props => [
    loaded,
    steps,
    progress,
    index,
    answer,
    grade,
    finished,
    nextPathId,
    scroll,
    checked,
  ];
}

/// What happens in the player.
sealed class const PathRunnerEvent() with Equatable {
  @override
  List<Object?> get props => const [];
}

/// The player opens: follow the steps and the answers.
final class const PathRunnerEventStarted() extends PathRunnerEvent;

/// Read the steps' progress anew, as after an answer.
final class const PathRunnerEventProgressRequested() extends PathRunnerEvent;

/// The person's answer to the step shown is now [answer].
final class const PathRunnerEventAnswered(final ExerciseAnswer answer)
    extends PathRunnerEvent {
  @override
  List<Object?> get props => [answer];
}

/// Check the answer given.
final class const PathRunnerEventCheckRequested() extends PathRunnerEvent;

/// Go on to the next step, or finish after the last.
final class const PathRunnerEventContinued() extends PathRunnerEvent;

/// Go back a step.
final class const PathRunnerEventBack() extends PathRunnerEvent;

/// Start again at the first step, as after the path's progress was reset.
final class const PathRunnerEventRestarted() extends PathRunnerEvent;

/// The end of the text step [stepId] was on screen, in the Scroll view.
final class const PathRunnerEventRead(final String stepId)
    extends PathRunnerEvent {
  @override
  List<Object?> get props => [stepId];
}
