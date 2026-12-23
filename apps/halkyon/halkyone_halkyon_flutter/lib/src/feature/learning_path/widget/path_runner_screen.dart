import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/model/learning_path_step.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/core/dependencies/person_dependencies.dart';
import 'package:halkyone_halkyon_flutter/src/core/editor/halkyon_content.dart';
import 'package:halkyone_halkyon_flutter/src/core/router/route_paths.dart';
import 'package:halkyone_halkyon_flutter/src/feature/draft/widget/content_changes_view.dart';
import 'package:halkyone_halkyon_flutter/src/feature/draft/widget/suggestion_mode.dart';
import 'package:halkyone_halkyon_flutter/src/feature/draft/widget/suggestion_walks.dart';
import 'package:halkyone_halkyon_flutter/src/feature/learning_path/bloc/path_runner_bloc.dart';
import 'package:halkyone_halkyon_flutter/src/feature/learning_path/widget/confetti_burst.dart';
import 'package:halkyone_halkyon_flutter/src/feature/learning_path/widget/exercise_views.dart';
import 'package:halkyone_halkyon_flutter/src/feature/learning_path/widget/path_info.dart';
import 'package:halkyone_halkyon_flutter/src/feature/learning_path/widget/path_scroll_view.dart';
import 'package:halkyone_halkyon_flutter/src/feature/learning_path/widget/step_parts.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// A learning path of the studyset [studysetId], one step at a time, in the
/// whole window over the tabs: a bar of the steps on top with the path's
/// options, the step in the middle, and Back and the way on below
/// (`PathRunnerBloc`); in the Scroll view, on one page (`PathScrollView`).
class const PathRunnerScreen({
  required final String studysetId,
  required final String pathId,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final suggestion = SuggestionMode.maybeOf(context) != null;
    return BlocBuilder<PathRunnerBloc, PathRunnerState>(
      builder: (context, state) =>
          state.scroll &&
              state.loaded &&
              !state.finished &&
              state.steps.isNotEmpty
          ? PathScrollView(
              state: state,
              menu: suggestion
                  ? const SizedBox.shrink()
                  : _PathMenu(studysetId: studysetId, pathId: pathId),
            )
          : TopGradient(
              background: Theme.of(context).colorScheme.surface,
              child: Scaffold(
                backgroundColor: Colors.transparent,
                appBar: AppBar(
                  backgroundColor: Colors.transparent,
                  systemOverlayStyle: TopGradient.overlayStyle(context),
                  // In a suggestion, Back is its bar's (D17).
                  automaticallyImplyLeading: !suggestion,
                  leading: suggestion
                      ? null
                      : IconButton(
                          icon: const Icon(LucideIcons.x),
                          tooltip: l10n.runnerClose,
                          onPressed: () => Navigator.of(context).maybePop(),
                        ),
                  title: state.steps.isEmpty || state.finished
                      ? null
                      : _StepsBar(state: state),
                  actions: [
                    // A suggestion's path is tried, not written (D17).
                    if (state.step case final step?
                        when !state.finished && !suggestion)
                      IconButton(
                        icon: const Icon(LucideIcons.pencil),
                        tooltip: l10n.runnerEditStep,
                        onPressed: () => context.push(
                          RoutePaths.pathStep(studysetId, pathId, step.id),
                        ),
                      ),
                    if (state.loaded && !suggestion)
                      _PathMenu(studysetId: studysetId, pathId: pathId),
                  ],
                ),
                body: switch (state) {
                  PathRunnerState(loaded: false) => const Center(
                    child: AppLoadingIndicator(),
                  ),
                  PathRunnerState(finished: true) => _Finished(
                    state: state,
                    studysetId: studysetId,
                  ),
                  PathRunnerState(step: null) => Center(
                    child: Text(l10n.runnerEmpty),
                  ),
                  PathRunnerState(:final step?) => _Step(
                    step: step,
                    state: state,
                  ),
                },
                bottomNavigationBar: state.step == null || state.finished
                    ? null
                    : _Footer(state: state),
              ),
            ),
    );
  }
}

/// The path's options, behind the … button: start it afresh, delete it, or
/// see what there is to know about it.
class const _PathMenu({
  required final String studysetId,
  required final String pathId,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final error = Theme.of(context).colorScheme.error;
    return MenuAnchor(
      menuChildren: [
        MenuItemButton(
          leadingIcon: const Icon(LucideIcons.rotateCcw),
          onPressed: () => unawaited(_reset(context)),
          child: Text(l10n.pathResetProgress),
        ),
        MenuItemButton(
          leadingIcon: Icon(LucideIcons.trash2, color: error),
          onPressed: () => unawaited(_delete(context)),
          child: Text(l10n.pathDelete, style: TextStyle(color: error)),
        ),
        MenuItemButton(
          leadingIcon: const Icon(LucideIcons.info),
          onPressed: () => unawaited(
            showPathInfo(context, pathId: pathId, studysetId: studysetId),
          ),
          child: Text(l10n.moreInfo),
        ),
      ],
      builder: (context, menu, _) => IconButton(
        icon: const Icon(LucideIcons.ellipsis),
        tooltip: l10n.pathOptions,
        onPressed: () => menu.isOpen ? menu.close() : menu.open(),
      ),
    );
  }

  /// Asks, then starts every step afresh and shows the first, offering to
  /// undo that for a moment. The Undo goes to the progress itself, so it
  /// still works once the path is closed.
  Future<void> _reset(BuildContext context) async {
    final l10n = AppLocalizations.of(context);
    final progress = PersonDependencies.of(context).pathProgress;
    final bloc = context.read<PathRunnerBloc>();
    if (!await confirmDestructiveAction(
          context,
          title: l10n.pathResetTitle,
          message: l10n.pathResetMessage,
          confirmLabel: l10n.pathResetConfirm,
        ) ||
        !context.mounted) {
      return;
    }
    final stepIds = {for (final step in bloc.state.steps) step.id};
    final at = await progress.reset(stepIds);
    bloc.add(const PathRunnerEventRestarted());
    if (context.mounted) {
      showUndoSnackBar(
        context,
        message: l10n.pathProgressReset,
        onUndo: () => unawaited(progress.undoReset(stepIds, at)),
      );
    }
  }

  /// Asks, then hands the deletion to the person's path deletions, offers to
  /// undo it for a moment, and closes the path.
  Future<void> _delete(BuildContext context) async {
    final l10n = AppLocalizations.of(context);
    final deletions = PersonDependencies.of(context).pathDeletions;
    if (!await confirmDestructiveAction(
          context,
          title: l10n.pathDeleteTitle,
          message: l10n.pathDeleteMessage,
          confirmLabel: l10n.pathDeleteConfirm,
        ) ||
        !context.mounted) {
      return;
    }
    deletions.delete(pathId);
    showUndoSnackBar(
      context,
      message: l10n.pathDeleted,
      onUndo: () => deletions.undo(pathId),
    );
    Navigator.of(context).maybePop();
  }
}

/// One pill per step: done, shown, or still ahead.
class const _StepsBar({required final PathRunnerState state})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Row(
      children: [
        for (final (index, step) in state.steps.indexed)
          Expanded(
            child: Container(
              height: 6,
              margin: const EdgeInsets.symmetric(horizontal: 2),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(3),
                color: switch (index) {
                  _ when index == state.index => colors.primary,
                  _ when state.progress[step.id]?.done ?? false =>
                    colors.primary.withValues(alpha: 0.45),
                  _ => colors.surfaceContainerHighest,
                },
              ),
            ),
          ),
      ],
    );
  }
}

/// The step shown: its title, text and exercise, then how a check came out.
class const _Step({
  required final LearningPathStep step,
  required final PathRunnerState state,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final content = step.content;
    final exercise = content.exercise;
    // A step imported before the importer left it out may still open with
    // its title as a heading (decided 2026-10-16).
    final body = content.body.withoutHeading(content.title);
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: readableContentMaxWidth),
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            SuggestedStepMark(stepId: step.id),
            Card(
              color: suggestionRemovesStep(context, step.id)
                  ? Theme.of(context).colorScheme.surfaceContainerLowest
                  : null,
              margin: EdgeInsets.zero,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // In a suggestion that changes it, what it changes
                    // marked (D17).
                    if (suggestedStepChangesOf(context, step.id) case (
                      :final now,
                      :final proposed,
                    ))
                      ChangedContent(now: now, proposed: proposed)
                    else ...[
                      if (content.title.isNotEmpty)
                        Text(content.title, style: theme.textTheme.titleLarge),
                      if (!body.isBlank) ...[
                        const SizedBox(height: 8),
                        HalkyonContentView(content: body),
                      ],
                    ],
                    if (content.sources.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 12),
                        child: StepSourcesButton(content: content),
                      ),
                    if (state.alreadyDone && state.grade == null) ...[
                      const SizedBox(height: 12),
                      Text(
                        l10n.runnerAlreadyRight,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.extras.success,
                        ),
                      ),
                    ],
                    if (exercise != null) ...[
                      const SizedBox(height: 16),
                      ExerciseView(
                        key: ValueKey(step.id),
                        stepId: step.id,
                        exercise: exercise,
                        answer: state.answer,
                        grade: state.grade,
                        onAnswered: (answer) => context
                            .read<PathRunnerBloc>()
                            .add(PathRunnerEventAnswered(answer)),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            if (state.grade case final grade?) ...[
              const SizedBox(height: 12),
              StepFeedback(
                right: grade.right,
                feedback: grade.right
                    ? content.rightFeedback
                    : content.wrongFeedback,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Back, and the way on: check the answer, go on, or finish. The way on is
/// one wide button in the middle, the same on every step: Back takes a
/// round button's room on its one side, and as much stays free on the
/// other. A line above sets it apart from the step.
class const _Footer({required final PathRunnerState state})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    void send(PathRunnerEvent event) =>
        context.read<PathRunnerBloc>().add(event);
    final checking = !state.canContinue;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surface,
        border: Border(top: BorderSide(color: colors.outlineVariant)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
          child: Center(
            heightFactor: 1,
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: readableContentMaxWidth,
              ),
              child: Row(
                children: [
                  SizedBox.square(
                    dimension: 48,
                    child: state.index > 0
                        ? IconButton.filledTonal(
                            icon: const Icon(LucideIcons.chevronLeft),
                            tooltip: l10n.runnerBack,
                            onPressed: () => send(const PathRunnerEventBack()),
                          )
                        : null,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                      ),
                      onPressed: switch (checking) {
                        true when state.canCheck => () => send(
                          const PathRunnerEventCheckRequested(),
                        ),
                        true => null,
                        false => () => send(const PathRunnerEventContinued()),
                      },
                      child: Text(switch (checking) {
                        true => l10n.runnerCheck,
                        false when state.isLast => l10n.runnerFinish,
                        false => l10n.runnerContinue,
                      }),
                    ),
                  ),
                  const SizedBox(width: 12 + 48),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The path finished: how many steps, and where to go next, under a burst
/// of confetti.
class const _Finished({
  required final PathRunnerState state,
  required final String studysetId,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Stack(
    children: [
      _finished(context),
      const Positioned.fill(child: ConfettiBurst()),
    ],
  );

  Widget _finished(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              LucideIcons.partyPopper,
              size: 56,
              color: theme.colorScheme.primary,
            ),
            const SizedBox(height: 16),
            Text(l10n.runnerFinished, style: theme.textTheme.headlineSmall),
            const SizedBox(height: 4),
            Text(l10n.runnerFinishedSteps(state.steps.length)),
            const SizedBox(height: 24),
            // Within a suggestion, its one path alone (D17).
            if (state.nextPathId case final next?
                when SuggestionMode.maybeOf(context) == null)
              FilledButton(
                onPressed: () =>
                    context.pushReplacement(RoutePaths.path(studysetId, next)),
                child: Text(l10n.runnerNextPath),
              ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: () => Navigator.of(context).maybePop(),
              child: Text(l10n.runnerBackToStudyset),
            ),
          ],
        ),
      ),
    );
  }
}
