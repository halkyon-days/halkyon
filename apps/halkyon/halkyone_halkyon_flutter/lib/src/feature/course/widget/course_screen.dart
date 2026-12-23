import 'dart:async';

import 'package:clock/clock.dart';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:halkyone_halkyon_core/core/sync/uuid_time.dart';
import 'package:halkyone_halkyon_core/feature/course/data/course_repository.dart';
import 'package:halkyone_halkyon_core/feature/course/model/course.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/core/dependencies/person_dependencies.dart';
import 'package:halkyone_halkyon_flutter/src/core/router/route_paths.dart';
import 'package:halkyone_halkyon_flutter/src/core/widget/item_actions.dart';
import 'package:halkyone_halkyon_flutter/src/feature/course/bloc/course_progress_cubit.dart';
import 'package:halkyone_halkyon_flutter/src/feature/course/bloc/courses_cubit.dart';
import 'package:halkyone_halkyon_flutter/src/feature/course/data/step_progress.dart';
import 'package:halkyone_halkyon_flutter/src/feature/course/model/course_board.dart';
import 'package:halkyone_halkyon_flutter/src/feature/course/widget/board_canvas.dart';
import 'package:halkyone_halkyon_flutter/src/feature/course/widget/chapters_sheet.dart';
import 'package:halkyone_halkyon_flutter/src/feature/course/widget/course_actions.dart';
import 'package:halkyone_halkyon_flutter/src/feature/course/widget/course_board_view.dart';
import 'package:halkyone_halkyon_flutter/src/feature/course/widget/course_share.dart';
import 'package:halkyone_halkyon_flutter/src/feature/course/widget/stage_name_dialog.dart';
import 'package:halkyone_halkyon_flutter/src/feature/course/widget/step_names.dart';
import 'package:halkyone_halkyon_flutter/src/feature/course/widget/step_sheet.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/model/study_focus.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// A course's screen (ADR 0079, D7): its description, how far it is, and
/// its steps on a board by stages (the amendment of 18 Dec 2026, after
/// n8n: across a canvas wider than a phone, down on one), each stage's
/// steps after those of the stages before, links from each step to those
/// needing it; a studyset step with how many of its cards are learnt, Study
/// opening its studyset's session on the step's focus (D5) and Mark as done
/// offered once all are learnt (D4); adding, editing, moving, marking and
/// removing steps, editing, archiving and deleting the course. A course gone says so.
class const CourseScreen({required final String courseId, super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final person = PersonDependencies.of(context);
    final courses = person.courses;
    return MultiBlocProvider(
      providers: [
        BlocProvider(
          create: (context) => CoursesCubit(courses, person.studysets),
        ),
        BlocProvider(
          create: (context) => CourseProgressCubit(
            StepProgressReader(
              studysets: person.studysets,
              cards: person.cards,
              tags: person.tags,
              reviews: person.reviews,
              settings: person.settings,
            ),
            courses,
            courseId,
          ),
        ),
      ],
      child: FoundById<Course>(
        id: courseId,
        items: courses.watch,
        idOf: (course) => course.id,
        builder: (course, _) => _CourseView(course: course, courses: courses),
      ),
    );
  }
}

enum _Add() {
  studyset,
  chapters,
  own,
}

enum _StepOption() {
  study,
  markDone,
  unmarkDone,
  edit,
  up,
  down,
  moveToStage,
  remove,
  info,
}

class const _CourseView({
  required final Course course,
  required final CourseRepository courses,
}) extends StatefulWidget {
  @override
  State<_CourseView> createState() => _CourseViewState();
}

class _CourseViewState() extends State<_CourseView> {
  /// What the search narrows the steps to, lower case; none while empty
  /// (the developer's list of 17 Dec 2026: a search in a course).
  var _query = '';

  Course get course => widget.course;
  CourseRepository get courses => widget.courses;

  /// [steps] narrowed to those whose name holds what is searched.
  List<CourseStep> _found(
    List<CourseStep> steps,
    Map<String, Studyset> studysets,
    AppLocalizations l10n,
  ) => _query.isEmpty
      ? steps
      : [
          for (final step in steps)
            if ([
              stepName(step, studysets, l10n, owned: course.owned),
              ?chapterOf(step, studysets, l10n, owned: course.owned),
            ].any((name) => name.toLowerCase().contains(_query)))
              step,
        ];

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final studysets = context.select<CoursesCubit, Map<String, Studyset>>(
      (cubit) => cubit.state.studysets,
    );
    final description = course.content.description.plainText.trim();
    final viewOnly = course.viewOnly;
    // A search fades the steps it leaves out, the board staying whole.
    final shown = _query.isEmpty
        ? null
        : {for (final step in _found(course.steps, studysets, l10n)) step.id};
    final header = <Widget>[
      if (description.isNotEmpty) ...[
        Text(description, style: theme.textTheme.bodyLarge),
        const SizedBox(height: 16),
      ],
      if (course.steps.isEmpty)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 32),
          child: Text(
            l10n.courseEmpty,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyLarge?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        )
      else ...[
        Text(
          l10n.courseStepsDone(course.doneCount, course.steps.length),
          style: theme.textTheme.labelLarge,
        ),
        const SizedBox(height: 8),
        LinearProgressIndicator(
          value: course.doneCount / course.steps.length,
        ),
        if (shown != null && shown.isEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 16),
            child: Text(
              l10n.courseSearchNoMatches,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyLarge?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
      ],
    ];
    // On a phone the board flows down and scrolls; wider it flows across
    // on a canvas (the developer's, 18 Dec 2026, after n8n).
    final across = context.windowSize.isAtLeastMedium;
    CourseBoardView board(BoardFlow flow, double width) {
      final metrics = BoardMetrics(
        stepHeight: 84 + MediaQuery.textScalerOf(context).scale(44),
      );
      final layout = courseBoardLayout(
        course,
        flow: flow,
        width: width,
        rightToLeft: Directionality.of(context) == TextDirection.rtl,
        metrics: metrics,
      );
      return CourseBoardView(
        course: course,
        layout: layout,
        flow: flow,
        metrics: metrics,
        shown: shown,
        // a Viewer's: nothing to change but their own marks (A5)
        edits: viewOnly
            ? null
            : (
                addAfter: (id) => unawaited(
                  _addWhat(
                    context,
                    studysets,
                    needs: {id},
                    stage: course.stages[course.stageIndexOf(id)].stage.id,
                  ),
                ),
                link: (from, to) => unawaited(_link(context, from, to)),
                unlink: (from, to) => unawaited(_unlink(from, to)),
                moveToStage: (id, stage, slot) =>
                    unawaited(courses.moveToStage(id, stage, slot: slot)),
                beside: (id, besideId) =>
                    unawaited(_runBeside(context, id, besideId)),
                toNewStage: (id) => unawaited(_toNewStage(context, id)),
              ),
        stageHeader: (index, stage) => _StageHeader(
          name: stage.name ?? l10n.courseStage(index + 1),
          actions: viewOnly
              ? const []
              : _stageActions(context, l10n, index, studysets),
        ),
        emptyStage: (index) => viewOnly
            ? const SizedBox.shrink()
            : Center(
                child: TextButton.icon(
                  onPressed: () => unawaited(
                    _addWhat(
                      context,
                      studysets,
                      stage: course.stages[index].stage.id,
                    ),
                  ),
                  icon: const Icon(LucideIcons.plus),
                  label: Text(l10n.courseAddStep),
                ),
              ),
        newStage: viewOnly
            ? null
            : _NewStage(onTap: () => unawaited(_addStage(context))),
        stepBuilder: (step) {
          final stage = course.stages[layout.steps[step.id]!.stage].steps;
          return _StepNode(
            course: course,
            step: step,
            studysets: studysets,
            viewOnly: viewOnly,
            // moved among all of its stage, not among what a search finds
            first: _query.isNotEmpty || step == stage.first,
            last: _query.isNotEmpty || step == stage.last,
            onOption: (option) => unawaited(
              _stepOption(context, option, step, stage, studysets),
            ),
          );
        },
      );
    }

    return Scaffold(
      appBar: SearchAppBar(
        title: Text(course.content.title),
        searchable: course.steps.isNotEmpty,
        hintText: l10n.courseSearchHint,
        searchTooltip: l10n.courseSearch,
        onChanged: (query) =>
            setState(() => _query = query.trim().toLowerCase()),
        actions: [
          // out of its menu, as on its card (the developer's, 19 Dec 2026)
          IconButton(
            icon: Icon(course.shared ? LucideIcons.users : LucideIcons.lock),
            tooltip: l10n.courseShare,
            onPressed: ticked(() => unawaited(shareCourse(context, course))),
          ),
          MenuAnchor(
            menuChildren: itemActionButtons(context, [
              for (final entry in courseOptions(l10n, course))
                (
                  icon: entry.icon,
                  label: entry.label,
                  onChosen: () => unawaited(
                    doCourseOption(
                      context,
                      entry.option,
                      course,
                      onDeleting: () =>
                          GoRouter.of(context).go(RoutePaths.library),
                    ),
                  ),
                  destroys: entry.destroys,
                ),
            ]),
            builder: (context, menu, _) => IconButton(
              icon: const Icon(LucideIcons.ellipsisVertical),
              tooltip: l10n.courseOptions,
              onPressed: () => menu.isOpen ? menu.close() : menu.open(),
            ),
          ),
        ],
      ),
      // Add step at the lower right, as the Library's Create, asking what
      // to add on a sheet of tiles (the developer's feedback of 18 Dec
      // 2026), over the fade above the navigation bar on a phone.
      extendBody: true,
      floatingActionButtonLocation: FrameFade.buttonLocation(context),
      floatingActionButton: viewOnly
          ? null
          : FloatingActionButton(
              tooltip: l10n.courseAddStep,
              onPressed: ticked(() => _addWhat(context, studysets)),
              child: const Icon(LucideIcons.plus),
            ),
      bottomNavigationBar: const FrameFade(),
      body: across
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: header,
                  ),
                ),
                Expanded(
                  child: Builder(
                    builder: (context) {
                      final view = board(BoardFlow.across, 0);
                      return BoardCanvas(size: view.size, child: view);
                    },
                  ),
                ),
              ],
            )
          // the board's margin in the list's padding, so that its steps
          // keep their width
          : ListView(
              padding: const EdgeInsets.fromLTRB(
                16 - CourseBoardView.margin,
                8,
                16 - CourseBoardView.margin,
                96,
              ),
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: CourseBoardView.margin,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: header,
                  ),
                ),
                ...[
                  const SizedBox(height: 16 - CourseBoardView.margin),
                  LayoutBuilder(
                    builder: (context, constraints) => board(
                      BoardFlow.down,
                      constraints.maxWidth - 2 * CourseBoardView.margin,
                    ),
                  ),
                ],
              ],
            ),
    );
  }

  /// Asks what to add, then adds it to the stage [stage] (the last by
  /// default), needing [needs] at first.
  Future<void> _addWhat(
    BuildContext context,
    Map<String, Studyset> studysets, {
    Set<String> needs = const {},
    String? stage,
  }) async {
    final l10n = AppLocalizations.of(context);
    final add = await showTileChoice(
      context,
      title: l10n.courseAddStep,
      choices: [
        (
          icon: LucideIcons.libraryBig,
          label: l10n.courseAddStudyset,
          value: _Add.studyset,
        ),
        (
          icon: LucideIcons.bookOpen,
          label: l10n.courseAddChapters,
          value: _Add.chapters,
        ),
        (icon: LucideIcons.flag, label: l10n.courseAddOwn, value: _Add.own),
      ],
    );
    if (add != null && context.mounted) {
      await _add(
        context,
        add,
        studysets,
        needs,
        stage ?? course.stages.lastOrNull?.stage.id,
      );
    }
  }

  Future<void> _add(
    BuildContext context,
    _Add add,
    Map<String, Studyset> studysets,
    Set<String> needs,
    String? stage,
  ) async {
    if (add == _Add.chapters) {
      final choice = await showChaptersSheet(
        context,
        course: course,
        studysets: studysets,
        needs: needs,
        stage: stage,
      );
      if (choice != null) {
        await courses.addChapters(
          course.id,
          choice.studysetId,
          choice.chapters,
          needs: choice.needs,
          stage: stage,
        );
      }
      return;
    }
    final choice = await showStepSheet(
      context,
      course: course,
      studysets: studysets,
      own: add == _Add.own,
      needs: needs,
      stage: stage,
    );
    if (choice != null) {
      await courses.addStep(
        course.id,
        choice.subject,
        needs: choice.needs,
        stage: stage,
      );
    }
  }

  /// Has [to] need [from], refusing a step of another stage and what would
  /// make a loop.
  Future<void> _link(BuildContext context, String from, String to) async {
    final needs = course.step(to)?.content.needs;
    if (needs == null || needs.contains(from)) {
      return;
    }
    if (course.stageIndexOf(from) != course.stageIndexOf(to)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppLocalizations.of(context).courseBoardOtherStage),
        ),
      );
      return;
    }
    await _setNeeds(context, to, {...needs, from});
  }

  /// Has [to] no longer need [from].
  Future<void> _unlink(String from, String to) async {
    final needs = course.step(to)?.content.needs;
    if (needs != null && needs.contains(from)) {
      await courses.setNeeds(to, {...needs}..remove(from));
    }
  }

  /// Has the step [stepId] run beside [besideId]: in its stage, right
  /// after it, needing what it needs.
  Future<void> _runBeside(
    BuildContext context,
    String stepId,
    String besideId,
  ) async {
    final beside = course.step(besideId);
    if (beside == null) {
      return;
    }
    final needs = beside.content.needs;
    if (course.wouldCycle(stepId, needs)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppLocalizations.of(context).courseBoardLoop)),
      );
      return;
    }
    final (:stage, :steps) = course.stages[course.stageIndexOf(besideId)];
    final others = [
      for (final step in steps)
        if (step.id != stepId) step.id,
    ];
    await courses.moveToStage(
      stepId,
      stage.id,
      slot: others.indexOf(besideId) + 1,
    );
    await courses.setNeeds(stepId, needs);
  }

  /// Asks for a new stage's name, then adds it after the last.
  Future<String?> _addStage(BuildContext context) async {
    final name = await askStageName(context, adding: true);
    if (name == null) {
      return null;
    }
    return await courses.addStage(course.id, name: name);
  }

  /// Moves the step [stepId] into a new stage, once named.
  Future<void> _toNewStage(BuildContext context, String stepId) async {
    if (await _addStage(context) case final stage?) {
      await courses.moveToStage(stepId, stage);
    }
  }

  /// The options of the stage at [index], as its ⋮ menu lists them.
  List<ItemAction> _stageActions(
    BuildContext context,
    AppLocalizations l10n,
    int index,
    Map<String, Studyset> studysets,
  ) {
    final (:stage, steps: _) = course.stages[index];
    final last = index == course.stages.length - 1;
    return [
      (
        icon: LucideIcons.plus,
        label: l10n.courseAddStep,
        onChosen: () =>
            unawaited(_addWhat(context, studysets, stage: stage.id)),
        destroys: false,
      ),
      (
        icon: LucideIcons.pencil,
        label: l10n.courseStageRename,
        onChosen: () => unawaited(() async {
          final name = await askStageName(context, current: stage.name);
          if (name != null) {
            await courses.renameStage(course.id, stage.id, name);
          }
        }()),
        destroys: false,
      ),
      if (index > 0)
        (
          icon: LucideIcons.arrowLeft,
          label: l10n.courseStageMoveEarlier,
          onChosen: () =>
              unawaited(courses.moveStage(course.id, stage.id, index - 1)),
          destroys: false,
        ),
      if (!last)
        (
          icon: LucideIcons.arrowRight,
          label: l10n.courseStageMoveLater,
          onChosen: () =>
              unawaited(courses.moveStage(course.id, stage.id, index + 1)),
          destroys: false,
        ),
      if (course.stages.length > 1)
        (
          icon: LucideIcons.trash2,
          label: l10n.courseStageDelete,
          onChosen: () => unawaited(() async {
            final name = stage.name ?? l10n.courseStage(index + 1);
            final before = await courses.removeStage(course.id, stage.id);
            if (context.mounted) {
              showUndoSnackBar(
                context,
                message: l10n.courseStageDeleted(name),
                onUndo: () => unawaited(courses.restore(before)),
              );
            }
          }()),
          destroys: true,
        ),
    ];
  }

  /// Has [stepId] need [needs], unless that would make a loop, which it
  /// says instead; whether it did.
  Future<bool> _setNeeds(
    BuildContext context,
    String stepId,
    Set<String> needs,
  ) async {
    if (course.wouldCycle(stepId, needs)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(AppLocalizations.of(context).courseBoardLoop)),
      );
      return false;
    }
    final before = course.step(stepId)?.content.needs ?? const {};
    if (before.length != needs.length || !before.containsAll(needs)) {
      await courses.setNeeds(stepId, needs);
    }
    return true;
  }

  Future<void> _stepOption(
    BuildContext context,
    _StepOption option,
    CourseStep step,
    List<CourseStep> stage,
    Map<String, Studyset> studysets,
  ) async {
    // up and down within its stage, where the order means something
    final place = stage.indexOf(step);
    switch (option) {
      case _StepOption.study:
        if (step.content.subject case final StudysetSubject subject) {
          await GoRouter.of(context).push<void>(
            RoutePaths.study(
              subject.studysetId,
              query: StudyFocus(
                tag: subject.tag,
                topics: subject.topics,
              ).toQuery(),
            ),
          );
        }
      case _StepOption.markDone:
        await courses.markDone(step.id, clock.now());
        if (context.mounted) {
          // A tap too many is undone at once (the developer's feedback of
          // 18 Dec 2026).
          showUndoSnackBar(
            context,
            message:
                AppLocalizations.of(
                  context,
                ).courseStepMarkedDone(
                  stepName(step, studysets, AppLocalizations.of(context)),
                ),
            onUndo: () => unawaited(courses.unmarkDone(step.id)),
          );
        }
      case _StepOption.unmarkDone:
        await courses.unmarkDone(step.id);
      case _StepOption.edit:
        await _editStep(context, step, studysets);
      case _StepOption.up:
        await courses.move(step.id, course.steps.indexOf(stage[place - 1]));
      case _StepOption.down:
        // after the next one, which stands one closer once this one is out
        await courses.move(step.id, course.steps.indexOf(stage[place + 1]));
      case _StepOption.moveToStage:
        final l10n = AppLocalizations.of(context);
        final here = course.stageIndexOf(step.id);
        final to = await showTileChoice(
          context,
          title: l10n.courseStepMoveToStage,
          choices: [
            for (final (index, (:stage, steps: _)) in course.stages.indexed)
              if (index != here)
                (
                  icon: LucideIcons.columns3,
                  label: stage.name ?? l10n.courseStage(index + 1),
                  value: stage.id,
                ),
          ],
        );
        if (to != null) {
          await courses.moveToStage(step.id, to);
        }
      case _StepOption.remove:
        await courses.removeStep(step.id);
      case _StepOption.info:
        await _stepInfo(context, step);
    }
  }

  Future<void> _editStep(
    BuildContext context,
    CourseStep step,
    Map<String, Studyset> studysets,
  ) async {
    final choice = await showStepSheet(
      context,
      course: course,
      studysets: studysets,
      step: step,
    );
    if (choice == null) {
      return;
    }
    if (choice.subject != step.content.subject) {
      await courses.updateSubject(step.id, choice.subject);
    }
    final needs = step.content.needs;
    if (needs.length != choice.needs.length ||
        !needs.containsAll(choice.needs)) {
      await courses.setNeeds(step.id, choice.needs);
    }
  }
}

/// A step on the board: where it stands, what it is, how far it is and
/// what it waits for, Study, or Mark as done once all its cards are learnt
/// (D4); a tap opens its studyset, or edits a step of the person's own.
class const _StepNode({
  required final Course course,
  required final CourseStep step,
  required final Map<String, Studyset> studysets,

  /// Whether the person only follows the course, a Viewer: they mark it
  /// done, theirs alone, and change nothing else (A5).
  required final bool viewOnly,
  required final bool first,
  required final bool last,
  required final ValueChanged<_StepOption> onOption,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final state = course.stateOf(step);
    final subject = step.content.subject;
    final gone = switch (subject) {
      StudysetSubject(:final studysetId) => !studysets.containsKey(studysetId),
      OwnSubject() => false,
    };
    final progress = context.select<CourseProgressCubit, StepProgress?>(
      (cubit) => cubit.state.progress[step.id],
    );
    // all its cards learnt: Halkyon suggests marking it (D4)
    final suggested =
        state != CourseStepState.done &&
        progress != null &&
        progress.cards > 0 &&
        progress.learnt == progress.cards;
    final dates = MaterialLocalizations.of(context);
    // the steps of its stage it waits for; the stages before it show their
    // own on the board, by the arrows between them
    final waitingOn = [
      for (final id in course.waitingOn(step))
        if (course.step(id) case final need?)
          stepName(need, studysets, l10n, owned: course.owned),
    ];
    // a studyset gone says so in its name, or a chapter's below it
    final details = [
      ?chapterOf(step, studysets, l10n, owned: course.owned),
      if (subject case StudysetSubject(topics: false))
        l10n.courseStepWithoutTopics,
      if (subject case OwnSubject(:final date?)) dates.formatMediumDate(date),
      if (progress case (:final cards, :final learnt) when cards > 0)
        l10n.courseStepLearnt(learnt, cards),
      if (step.content.done case final done?)
        l10n.courseStepDoneOn(dates.formatMediumDate(done)),
      if (waitingOn.isNotEmpty) l10n.courseStepAfter(waitingOn.join(', ')),
    ];
    final (icon, color, label) = switch (state) {
      CourseStepState.done => (
        LucideIcons.circleCheck,
        colors.primary,
        l10n.courseStepDone,
      ),
      CourseStepState.open => (
        LucideIcons.circle,
        colors.onSurface,
        l10n.courseStepOpen,
      ),
      CourseStepState.waiting => (
        LucideIcons.hourglass,
        colors.onSurfaceVariant,
        l10n.courseStepWaiting,
      ),
    };
    final actions = _actions(l10n, state);
    const dense = VisualDensity.compact;
    final Widget? button = switch (subject) {
      // all its cards learnt: Halkyon suggests marking it (D4)
      _ when suggested => FilledButton.tonalIcon(
        style: FilledButton.styleFrom(visualDensity: dense),
        onPressed: () => onOption(_StepOption.markDone),
        icon: const Icon(LucideIcons.check),
        label: CutText(l10n.courseStepMarkDone, maxLines: 1),
      ),
      // its studyset's own session on its focus, waiting or not (Q1)
      StudysetSubject() when !gone && state != CourseStepState.done =>
        OutlinedButton.icon(
          style: OutlinedButton.styleFrom(visualDensity: dense),
          onPressed: () => onOption(_StepOption.study),
          icon: const Icon(LucideIcons.play),
          label: CutText(l10n.courseStepStudy, maxLines: 1),
        ),
      _ => null,
    };
    // A long press or a right click lifts it with its options, as every item
    // of a studyset (the developer's feedback of 18 Dec 2026).
    return LiftableItem(
      actions: actions,
      child: Material(
        color: colors.surfaceContainerLow,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          // the steps to take now stand out
          side: state == CourseStepState.open
              ? BorderSide(color: colors.primary, width: 1.5)
              : BorderSide(color: colors.outlineVariant),
        ),
        child: InkWell(
          onTap: switch (subject) {
            StudysetSubject(:final studysetId) when !gone => () => unawaited(
              GoRouter.of(context).push<void>(RoutePaths.studyset(studysetId)),
            ),
            StudysetSubject() => null,
            OwnSubject() when !viewOnly => () => onOption(_StepOption.edit),
            OwnSubject() => null,
          },
          child: Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(12, 4, 4, 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(top: 10),
                      child: Icon(
                        icon,
                        size: 18,
                        color: color,
                        semanticLabel: label,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: CutText(
                          stepName(
                            step,
                            studysets,
                            l10n,
                            owned: course.owned,
                          ),
                          maxLines: 2,
                          style: theme.textTheme.titleSmall?.copyWith(
                            color: state == CourseStepState.waiting
                                ? colors.onSurfaceVariant
                                : null,
                          ),
                        ),
                      ),
                    ),
                    MenuAnchor(
                      menuChildren: itemActionButtons(context, actions),
                      builder: (context, menu, _) => IconButton(
                        visualDensity: dense,
                        icon: const Icon(LucideIcons.ellipsisVertical),
                        tooltip: l10n.courseStepOptions,
                        onPressed: () =>
                            menu.isOpen ? menu.close() : menu.open(),
                      ),
                    ),
                  ],
                ),
                if (details.isNotEmpty)
                  Padding(
                    padding: const EdgeInsetsDirectional.only(end: 8),
                    child: CutText(
                      details.join(' · '),
                      maxLines: 1,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ),
                const Spacer(),
                Padding(
                  padding: const EdgeInsetsDirectional.only(end: 8),
                  child: switch ((button, progress)) {
                    (final button?, _) => button,
                    (null, (:final cards, :final learnt)) when cards > 0 =>
                      LinearProgressIndicator(value: learnt / cards),
                    _ => const SizedBox.shrink(),
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// The step's options, as its ⋯ menu and its lifted menu list them.
  List<ItemAction> _actions(AppLocalizations l10n, CourseStepState state) => [
    for (final (option, icon, text) in [
      if (state == CourseStepState.done)
        (_StepOption.unmarkDone, LucideIcons.undo2, l10n.courseStepUnmarkDone)
      else
        (
          _StepOption.markDone,
          LucideIcons.circleCheck,
          l10n.courseStepMarkDone,
        ),
      if (!viewOnly) ...[
        (_StepOption.edit, LucideIcons.pencil, l10n.courseStepEdit),
        if (!first)
          (_StepOption.up, LucideIcons.arrowUp, l10n.courseStepMoveUp),
        if (!last)
          (_StepOption.down, LucideIcons.arrowDown, l10n.courseStepMoveDown),
        if (course.stages.length > 1)
          (
            _StepOption.moveToStage,
            LucideIcons.columns3,
            l10n.courseStepMoveToStage,
          ),
        (_StepOption.remove, LucideIcons.trash2, l10n.courseStepRemove),
      ],
      (_StepOption.info, LucideIcons.info, l10n.moreInfo),
    ])
      (
        icon: icon,
        label: text,
        onChosen: () => onOption(option),
        destroys: option == _StepOption.remove,
      ),
  ];
}

/// What there is to know about [step]: when it was added and done, and
/// its ids.
Future<void> _stepInfo(BuildContext context, CourseStep step) {
  final l10n = AppLocalizations.of(context);
  final created = uuidV7Time(step.id);
  final done = step.content.done;
  return showMoreInfoSheet(context, [
    (
      title: null,
      rows: [
        if (created != null)
          (
            label: l10n.moreInfoCreated,
            value: infoTime(context, created),
            copyable: false,
          ),
        if (done != null)
          (
            label: l10n.courseStepDone,
            value: MaterialLocalizations.of(context).formatMediumDate(done),
            copyable: false,
          ),
      ],
    ),
    (
      title: null,
      rows: [
        (label: l10n.moreInfoItemId, value: step.id, copyable: true),
        (label: l10n.moreInfoCourseId, value: step.courseId, copyable: true),
      ],
    ),
  ]);
}

/// A stage's head on the board: its [name] and its options.
class const _StageHeader({
  required final String name,
  required final List<ItemAction> actions,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Row(
      children: [
        Expanded(
          child: CutText(
            name,
            maxLines: 1,
            style: Theme.of(context).textTheme.titleSmall,
          ),
        ),
        MenuAnchor(
          menuChildren: itemActionButtons(context, actions),
          builder: (context, menu, _) => IconButton(
            visualDensity: VisualDensity.compact,
            icon: const Icon(LucideIcons.ellipsis),
            tooltip: l10n.courseStageOptions,
            onPressed: () => menu.isOpen ? menu.close() : menu.open(),
          ),
        ),
      ],
    );
  }
}

/// Where a stage is added on the board, after the last.
class const _NewStage({required final VoidCallback onTap})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Material(
      type: MaterialType.transparency,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Center(
          child: Wrap(
            direction: Axis.vertical,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 4,
            children: [
              Icon(LucideIcons.plus, color: colors.primary),
              Text(
                AppLocalizations.of(context).courseNewStage,
                style: TextStyle(color: colors.primary),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
