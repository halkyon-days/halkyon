import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/model/learning_path_step.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/core/editor/halkyon_content.dart';
import 'package:halkyone_halkyon_flutter/src/feature/draft/widget/content_changes_view.dart';
import 'package:halkyone_halkyon_flutter/src/feature/draft/widget/suggestion_mode.dart';
import 'package:halkyone_halkyon_flutter/src/feature/draft/widget/suggestion_walks.dart';
import 'package:halkyone_halkyon_flutter/src/feature/learning_path/bloc/path_runner_bloc.dart';
import 'package:halkyone_halkyon_flutter/src/feature/learning_path/widget/exercise_views.dart';
import 'package:halkyone_halkyon_flutter/src/feature/learning_path/widget/step_kind_labels.dart';
import 'package:halkyone_halkyon_flutter/src/feature/learning_path/widget/step_parts.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// The key of the Scroll view's page.
const pathPageKey = ValueKey('path-page');

/// The key of the Scroll view's outline, beside the page or in its drawer.
const pathOutlineKey = ValueKey('path-outline');

/// How wide the outline is.
const _outlineWidth = 280.0;

/// A learning path on one page, as Tomorrow University's Scroll view
/// (decided 10 Nov 2026, the person's `StudyOptions.pathView`): the steps
/// one below the other up to the first question not answered right, which
/// is answered in place, a line below it saying so; once answered right the
/// page runs on. A text step is done once its end was on screen. The
/// outline of the steps beside it from expanded windows on, else in a
/// drawer from the bar; a step tapped in it is scrolled to. [menu] is the
/// path's options, as the one-step view has them.
///
/// The page is one column, not a list built as it scrolls: a path holds
/// tens of steps, and a step tapped in the outline must be there to scroll
/// to.
class const PathScrollView({
  required final PathRunnerState state,
  required final Widget menu,
  super.key,
}) extends StatefulWidget {
  @override
  State<PathScrollView> createState() => _PathScrollViewState();
}

class _PathScrollViewState() extends State<PathScrollView> {
  final _scaffold = GlobalKey<ScaffoldState>();
  final _viewport = GlobalKey();

  /// Each step's start and end on the page, by its id.
  final _starts = <String, GlobalKey>{};
  final _ends = <String, GlobalKey>{};

  /// The step in view, which the outline marks.
  String? _inView;

  GlobalKey _startOf(String id) => _starts[id] ??= GlobalKey();

  GlobalKey _endOf(String id) => _ends[id] ??= GlobalKey();

  @override
  void didUpdateWidget(PathScrollView oldWidget) {
    super.didUpdateWidget(oldWidget);
    _lookAfterLayout();
  }

  @override
  void initState() {
    super.initState();
    _lookAfterLayout();
  }

  void _lookAfterLayout() =>
      WidgetsBinding.instance.addPostFrameCallback((_) => _look());

  /// Where a box is on the screen, from top to bottom; null where it isn't
  /// laid out.
  (double, double)? _span(GlobalKey key) {
    final box = key.currentContext?.findRenderObject();
    if (box is! RenderBox || !box.attached || !box.hasSize) {
      return null;
    }
    final top = box.localToGlobal(Offset.zero).dy;
    return (top, top + box.size.height);
  }

  /// Records the text steps whose end is on screen as read, and finds the
  /// step in view: the last starting above a third of the page.
  void _look() {
    if (!mounted) {
      return;
    }
    final page = _span(_viewport);
    if (page == null) {
      return;
    }
    final (top, bottom) = page;
    final bloc = context.read<PathRunnerBloc>();
    String? inView;
    for (final step in widget.state.shown) {
      if (_span(_startOf(step.id)) case (final start, _)
          when start <= top + (bottom - top) / 3) {
        inView = step.id;
      }
      if (!step.kind.isExercise &&
          !(widget.state.progress[step.id]?.done ?? false)) {
        if (_span(_endOf(step.id)) case (final end, _) when end <= bottom) {
          bloc.add(PathRunnerEventRead(step.id));
        }
      }
    }
    inView ??= widget.state.shown.firstOrNull?.id;
    if (inView != _inView) {
      setState(() => _inView = inView);
    }
  }

  /// Scrolls the page to the start of the step [id], closing the drawer
  /// first where it is open.
  void _goTo(String id) {
    if (_scaffold.currentState?.isDrawerOpen ?? false) {
      _scaffold.currentState!.closeDrawer();
    }
    final target = _starts[id]?.currentContext;
    if (target != null) {
      Scrollable.ensureVisible(
        target,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOutCubic,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final state = widget.state;
    final wide = context.windowSize.isAtLeastExpanded;
    final suggestion = SuggestionMode.maybeOf(context) != null;
    final outline = _Outline(
      key: pathOutlineKey,
      state: state,
      inView: _inView,
      onTap: _goTo,
    );
    return TopGradient(
      background: Theme.of(context).colorScheme.surface,
      child: Scaffold(
        key: _scaffold,
        backgroundColor: Colors.transparent,
        drawer: wide ? null : Drawer(child: SafeArea(child: outline)),
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          systemOverlayStyle: TopGradient.overlayStyle(context),
          // In a suggestion, Back is its bar's (Halkyon's ADR 0065, D17).
          automaticallyImplyLeading: !suggestion,
          leading: suggestion
              ? null
              : IconButton(
                  icon: const Icon(LucideIcons.x),
                  tooltip: l10n.runnerClose,
                  onPressed: () => Navigator.of(context).maybePop(),
                ),
          title: _Progress(state: state),
          actions: [
            if (!wide)
              IconButton(
                icon: const Icon(LucideIcons.listTree),
                tooltip: l10n.runnerOutline,
                onPressed: () => _scaffold.currentState?.openDrawer(),
              ),
            widget.menu,
          ],
        ),
        body: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (wide) ...[
              SizedBox(
                width: _outlineWidth,
                // Tab goes through the outline, then the path.
                child: FocusTraversalGroup(child: outline),
              ),
              const VerticalDivider(width: 1),
            ],
            Expanded(
              child: NotificationListener<ScrollNotification>(
                onNotification: (_) {
                  _look();
                  return false;
                },
                child: SingleChildScrollView(
                  key: _viewport,
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 48),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        maxWidth: readableContentMaxWidth,
                      ),
                      child: Column(
                        key: pathPageKey,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          for (final (index, step) in state.shown.indexed) ...[
                            if (index > 0) const Divider(height: 48),
                            _PageStep(
                              key: _startOf(step.id),
                              step: step,
                              state: state,
                              open:
                                  index == state.index &&
                                  step.kind.isExercise &&
                                  !state.canFinish,
                            ),
                            SizedBox(key: _endOf(step.id), height: 1),
                          ],
                          const SizedBox(height: 24),
                          if (state.canFinish)
                            Center(
                              child: FilledButton(
                                onPressed: () => context
                                    .read<PathRunnerBloc>()
                                    .add(const PathRunnerEventContinued()),
                                child: Text(l10n.runnerFinish),
                              ),
                            )
                          else
                            _Locked(text: l10n.runnerScrollLocked),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// How many of the path's steps are done, as a bar and in numbers.
class const _Progress({required final PathRunnerState state})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final total = state.steps.length;
    final done = state.steps
        .where((step) => state.progress[step.id]?.done ?? false)
        .length;
    return Row(
      children: [
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(3),
            child: LinearProgressIndicator(
              value: total == 0 ? 0 : done / total,
              minHeight: 6,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Text(
          '$done / $total',
          style: theme.textTheme.labelMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

/// One step on the page: its title, text and sources, and its question,
/// [open] to answer where the page stops at it, else as answered.
class const _PageStep({
  required final LearningPathStep step,
  required final PathRunnerState state,
  required final bool open,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final content = step.content;
    final exercise = content.exercise;
    final body = content.body.withoutHeading(content.title);
    final checked = state.checked[step.id];
    final grade = open ? state.grade : checked;
    void send(PathRunnerEvent event) =>
        context.read<PathRunnerBloc>().add(event);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SuggestedStepMark(stepId: step.id),
        // In a suggestion that changes it, what it changes marked (D17).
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
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: StepSourcesButton(content: content),
            ),
          ),
        if (exercise != null) ...[
          const SizedBox(height: 16),
          // Answered right before: as it was, no longer to change.
          IgnorePointer(
            ignoring: !open,
            child: ExerciseView(
              key: ValueKey(step.id),
              stepId: step.id,
              exercise: exercise,
              answer: open ? state.answer : state.progress[step.id]?.answer,
              grade: grade,
              onAnswered: (answer) => send(PathRunnerEventAnswered(answer)),
            ),
          ),
          if (open) ...[
            const SizedBox(height: 12),
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: FilledButton(
                onPressed: state.canCheck
                    ? () => send(const PathRunnerEventCheckRequested())
                    : null,
                child: Text(l10n.runnerCheck),
              ),
            ),
          ] else if (checked == null) ...[
            const SizedBox(height: 12),
            Text(
              l10n.runnerAlreadyRight,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.extras.success,
              ),
            ),
          ],
          if (grade != null) ...[
            const SizedBox(height: 12),
            StepFeedback(
              right: grade.right,
              feedback: grade.right
                  ? content.rightFeedback
                  : content.wrongFeedback,
            ),
          ],
        ],
      ],
    );
  }
}

/// Where the page stops: [text], under a lock.
class const _Locked({required final String text}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = theme.colorScheme.onSurfaceVariant;
    return Column(
      children: [
        Icon(LucideIcons.lock, size: 18, color: color),
        const SizedBox(height: 8),
        Text(
          text,
          textAlign: TextAlign.center,
          style: theme.textTheme.bodyMedium?.copyWith(color: color),
        ),
      ],
    );
  }
}

/// The path's steps: each done ticked, the one [inView] marked, those
/// beyond the page's question locked; a step on the page tapped calls
/// [onTap] with its id.
class const _Outline({
  required final PathRunnerState state,
  required final String? inView,
  required final ValueChanged<String> onTap,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return ListView(
      padding: const EdgeInsets.symmetric(vertical: 8),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          child: Text(
            l10n.runnerOutline,
            style: theme.textTheme.titleSmall?.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),
        ),
        for (final (index, step) in state.steps.indexed)
          _OutlineItem(
            step: step,
            label: step.content.title.isNotEmpty
                ? step.content.title
                : stepKindLabel(l10n, step.kind),
            kind: step.kind.isExercise ? stepKindLabel(l10n, step.kind) : null,
            done: state.progress[step.id]?.done ?? false,
            current: step.id == inView,
            locked: index > state.index,
            onTap: () => onTap(step.id),
          ),
      ],
    );
  }
}

class const _OutlineItem({
  required final LearningPathStep step,
  required final String label,
  required final String? kind,
  required final bool done,
  required final bool current,
  required final bool locked,
  required final VoidCallback onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final muted = colors.onSurfaceVariant.withValues(alpha: 0.6);
    return ListTile(
      enabled: !locked,
      selected: current,
      selectedTileColor: colors.secondaryContainer.withValues(alpha: 0.5),
      dense: true,
      leading: Icon(
        switch ((locked, done, current)) {
          (true, _, _) => LucideIcons.lock,
          (_, true, _) => LucideIcons.circleCheck,
          (_, _, true) => LucideIcons.circleDot,
          _ => LucideIcons.circle,
        },
        size: 20,
        color: locked
            ? muted
            : done || current
            ? colors.primary
            : colors.onSurfaceVariant,
      ),
      title: kind == null
          ? CutText(label, maxLines: 2)
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      stepKindIcon(step.kind),
                      size: 12,
                      color: locked ? muted : colors.onSurfaceVariant,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      kind!,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: locked ? muted : colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
                CutText(label, maxLines: 2),
              ],
            ),
      onTap: onTap,
    );
  }
}
