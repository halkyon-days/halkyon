import 'dart:async';

import 'package:clock/clock.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:halkyone_myrmex_flutter/l10n/app_localizations.dart';
import 'package:halkyone_myrmex_flutter/src/app/myrmex_dependencies.dart';
import 'package:halkyone_myrmex_flutter/src/core/note/note.dart';
import 'package:halkyone_myrmex_flutter/src/core/widget/menu_entry.dart';
import 'package:halkyone_myrmex_flutter/src/feature/project/model/project_view.dart';
import 'package:halkyone_myrmex_flutter/src/feature/project/widget/display_sheet.dart';
import 'package:halkyone_myrmex_flutter/src/feature/project/widget/project_board.dart';
import 'package:halkyone_myrmex_flutter/src/feature/project/widget/project_calendar_view.dart';
import 'package:halkyone_myrmex_flutter/src/feature/project/widget/project_dialogs.dart';
import 'package:halkyone_myrmex_flutter/src/feature/project/widget/project_table.dart';
import 'package:halkyone_myrmex_flutter/src/feature/section/model/section.dart';
import 'package:halkyone_myrmex_flutter/src/feature/sharing/myrmex_sharing.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/bloc/myrmex_cubit.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/model/task.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/model/task_views.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/widget/quick_add_sheet.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/widget/task_drag.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/widget/task_refresh.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/widget/task_texts.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/widget/task_tile.dart';
import 'package:halkyone_myrmex_flutter/src/tabs/today_tab.dart';
import 'package:halkyone_myrmex_flutter/src/tabs/week_strip.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// A project's tasks as a list (ADR 0033, D8): those in no section first,
/// then each section under its name, count and description, with a menu to
/// add a task there, rename it or delete it; done tasks too where
/// the project's Display asks. Sub-tasks show in their task's sheet, counted on its row.
/// A section's heading stays atop the list while its tasks scroll beneath
/// it, until the next one pushes it away (the developer's, 1 Nov, D14);
/// the rows are built as they scroll into view. A row held is dragged into
/// another place, or a little to the right to become the sub-task of the
/// row it is dropped below, and the add button dropped between two rows
/// adds a task there (D16).
///
/// What it shows, in what order and grouped how, is the project's Display
/// ([ProjectView], D17): grouped otherwise than by sections, its groups
/// stand in their place; its rows are dragged only while it is sorted by
/// hand and grouped by sections.
class const ProjectTasks({required final String projectId, super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final state = context.watch<MyrmexCubit>().state;
    if (!state.loaded) {
      return const Center(child: AppLoadingIndicator());
    }
    final view =
        state.projectOf(projectId)?.content?.view ?? const ProjectView();
    if (view.layout == ProjectLayout.calendar) {
      return ProjectCalendarView(projectId: projectId, view: view);
    }
    final today = Day.of(clock.now());
    final weekStart = WeekStrip.weekOf(
      today,
      firstWeekdayOf(context),
    );
    final whose = whoseOf(context, state);
    // The project's tasks of [sectionId] its Display keeps, in its order.
    List<OpenTask> kept({String? sectionId}) => [
      for (final task in tasksIn(
        state.tasks,
        projectId,
        sectionId: sectionId,
        completed: view.completed,
      ))
        if (view.shows(
          task.content,
          id: task.id,
          today: today,
          weekStart: weekStart,
          whose: whose,
        ))
          task,
    ]..sort(view.compare);
    final loose = kept();
    final sections = state.sectionsOf(projectId);
    if (loose.isEmpty &&
        sections.isEmpty &&
        !state.tasks.any((t) => t.content.projectId == projectId)) {
      return PullRoom(
        child: EmptyListMessage(
          icon: LucideIcons.listTodo,
          title: l10n.projectEmptyTitle,
          hint: l10n.projectEmptyHint,
        ),
      );
    }
    // The groups in their order: the tasks in no section, then each
    // section's; a drop goes between two rows of one (D16).
    final groups = [
      (sectionId: null, tasks: loose),
      for (final section in sections)
        (sectionId: section.id, tasks: kept(sectionId: section.id)),
    ];
    if (view.layout == ProjectLayout.board) {
      return _board(context, state, view, sections, groups, today);
    }
    if (view.layout == ProjectLayout.table) {
      return LayoutBuilder(
        builder: (context, constraints) =>
            constraints.maxWidth >= projectTableMinWidth
            ? _table(context, state, view, sections, groups, today)
            : _list(context, state, view, sections, groups, today),
      );
    }
    return _list(context, state, view, sections, groups, today);
  }

  /// The project's tasks as a table (D36): each section's under its
  /// heading, or, grouped otherwise, each group's.
  Widget _table(
    BuildContext context,
    MyrmexState state,
    ProjectView view,
    List<StoredSection> sections,
    List<_Group> groups,
    Day today,
  ) {
    final theme = Theme.of(context);
    void onView(ProjectView changed) => unawaited(
      projectDisplay(projectId).write(
        PersonScope.of<MyrmexPerson>(context),
        state,
        changed,
      ),
    );
    Widget heading(String title, {Widget? trailing}) => ListTile(
      title: Text(title, style: theme.textTheme.titleMedium),
      trailing: trailing,
    );
    if (view.grouping == TaskGrouping.none) {
      return ProjectTable(
        view: view,
        onView: onView,
        groups: [
          (heading: null, tasks: groups.first.tasks),
          for (final (index, section) in sections.indexed)
            (
              heading: heading(
                '${section.content!.name}  ${groups[index + 1].tasks.length}',
                trailing: SectionMenu(projectId: projectId, section: section),
              ),
              tasks: groups[index + 1].tasks,
            ),
        ],
      );
    }
    final labels = {
      for (final label in state.labels)
        if (label.content case final content?) label.id: content.name,
    };
    return ProjectTable(
      view: view,
      onView: onView,
      groups: [
        for (final group in groupTasks(
          [for (final group in groups) ...group.tasks]..sort(view.compare),
          view.grouping,
          today: today,
          labelOrder: [for (final label in state.labels) label.id],
        ))
          (
            heading: heading(
              '${groupTitle(context, group.key, view.grouping, labels, today)}'
              '  ${group.tasks.length}',
            ),
            tasks: group.tasks,
          ),
      ],
    );
  }

  /// The project's tasks as a list: grouped as [view] says, or each
  /// section's under its heading, dragged where [view] allows (D16).
  Widget _list(
    BuildContext context,
    MyrmexState state,
    ProjectView view,
    List<StoredSection> sections,
    List<_Group> groups,
    Day today,
  ) {
    if (view.grouping != TaskGrouping.none) {
      return _grouped(
        context,
        state,
        view,
        [
          for (final group in groups) ...group.tasks,
        ]..sort(view.compare),
        today,
      );
    }
    final loose = groups.first.tasks;
    final last = groups.last;
    return NewTaskDropArea(
      // Below every row: last in the last group.
      onDrop: () => unawaited(
        dropAt(
          context,
          const NewTaskDrag(),
          projectId,
          DropSpot(
            sectionId: last.sectionId,
            after: last.tasks.lastOrNull?.content.position,
          ),
        ),
      ),
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverList.list(
            children: [
              if (state.projectOf(projectId)?.content?.description
                  case final description? when !description.isBlank)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                  child: RichContentView(content: description),
                ),
              for (final (index, task) in loose.indexed)
                _row(
                  state,
                  groups.first,
                  index,
                  task,
                  reorder: view.canReorder,
                ),
            ],
          ),
          for (final (index, section) in sections.indexed)
            _section(
              context,
              state,
              section,
              groups[index],
              groups[index + 1],
              reorder: view.canReorder,
            ),
          SliverPadding(
            padding: EdgeInsets.only(
              bottom: 88 + FlushNavigationBar.coverOf(context),
            ),
          ),
        ],
      ),
    );
  }

  /// The project's tasks as a board (D17): a column for the tasks in no
  /// section and one a section, or, grouped otherwise, one a group.
  Widget _board(
    BuildContext context,
    MyrmexState state,
    ProjectView view,
    List<StoredSection> sections,
    List<_Group> groups,
    Day today,
  ) {
    final l10n = AppLocalizations.of(context);
    if (view.grouping == TaskGrouping.none) {
      return ProjectBoard(
        projectId: projectId,
        reorder: view.canReorder,
        addSection: true,
        columns: [
          (
            title: l10n.boardNoSection,
            section: null,
            sectionId: null,
            tasks: groups.first.tasks,
          ),
          for (final (index, section) in sections.indexed)
            (
              title: section.content!.name,
              section: section,
              sectionId: section.id,
              tasks: groups[index + 1].tasks,
            ),
        ],
      );
    }
    final labels = {
      for (final label in state.labels)
        if (label.content case final content?) label.id: content.name,
    };
    return ProjectBoard(
      projectId: projectId,
      reorder: false,
      addSection: false,
      columns: [
        for (final group in groupTasks(
          [for (final group in groups) ...group.tasks]..sort(view.compare),
          view.grouping,
          today: today,
          labelOrder: [for (final label in state.labels) label.id],
        ))
          (
            title: groupTitle(context, group.key, view.grouping, labels, today),
            section: null,
            sectionId: null,
            tasks: group.tasks,
          ),
      ],
    );
  }

  /// [tasks] grouped by [view]'s grouping (D17), each group under a heading
  /// that stays atop the list while its rows scroll beneath it; nothing
  /// dragged, the order being the grouping's.
  Widget _grouped(
    BuildContext context,
    MyrmexState state,
    ProjectView view,
    List<OpenTask> tasks,
    Day today,
  ) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    if (tasks.isEmpty) {
      return PullRoom(
        child: EmptyListMessage(
          icon: LucideIcons.listFilter,
          title: l10n.viewNothingTitle,
          hint: l10n.viewNothingHint,
        ),
      );
    }
    final labels = {
      for (final label in state.labels)
        if (label.content case final content?) label.id: content.name,
    };
    String title(TaskGroupKey key) =>
        groupTitle(context, key, view.grouping, labels, today);
    final groups = groupTasks(
      tasks,
      view.grouping,
      today: today,
      labelOrder: [for (final label in state.labels) label.id],
    );
    return CustomScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      slivers: [
        for (final (index, group) in groups.indexed)
          SliverMainAxisGroup(
            slivers: [
              if (index > 0)
                const SliverToBoxAdapter(child: Divider(height: 24)),
              PinnedHeaderSliver(
                child: ColoredBox(
                  color: theme.colorScheme.surface,
                  child: ListTile(
                    title: Text(
                      '${title(group.key)}  ${group.tasks.length}',
                      style: theme.textTheme.titleMedium,
                    ),
                  ),
                ),
              ),
              SliverList.builder(
                itemCount: group.tasks.length,
                itemBuilder: (context, index) => TaskTile(
                  task: group.tasks[index],
                  position: rowPosition(index, group.tasks.length),
                ),
              ),
            ],
          ),
        SliverPadding(
          padding: EdgeInsets.only(
            bottom: 88 + FlushNavigationBar.coverOf(context),
          ),
        ),
      ],
    );
  }

  /// [task], the [index]th of [group], dragged and dropped on (D16).
  Widget _row(
    MyrmexState state,
    _Group group,
    int index,
    OpenTask task, {
    required bool reorder,
  }) => reorder
      ? placedTaskRow(
          state: state,
          projectId: projectId,
          sectionId: group.sectionId,
          tasks: group.tasks,
          index: index,
          child: TaskTile(
            task: group.tasks[index],
            position: rowPosition(index, group.tasks.length),
          ),
        )
      : TaskTile(task: task, position: rowPosition(index, group.tasks.length));

  Widget _section(
    BuildContext context,
    MyrmexState state,
    StoredSection section,
    _Group previous,
    _Group group, {
    required bool reorder,
  }) {
    final theme = Theme.of(context);
    final content = section.content!;
    final tasks = group.tasks;
    final heading = ListTile(
      title: Text(
        '${content.name}  ${tasks.where((t) => !t.content.completed).length}',
        style: theme.textTheme.titleMedium,
      ),
      subtitle: content.description.isNone
          ? null
          : Text(
              content.description.firstLine,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
      trailing: SectionMenu(projectId: projectId, section: section),
    );
    return SliverMainAxisGroup(
      slivers: [
        const SliverToBoxAdapter(child: Divider(height: 24)),
        PinnedHeaderSliver(
          // Opaque, so the rows scrolling beneath don't show through.
          // Above its middle, the end of the group before; below, this
          // section's start (D16).
          child: TaskDropTarget(
            projectId: projectId,
            above: DropSpot(
              sectionId: previous.sectionId,
              after: previous.tasks.lastOrNull?.content.position,
            ),
            below: DropSpot(
              sectionId: section.id,
              before: tasks.firstOrNull?.content.position,
            ),
            child: ColoredBox(
              color: theme.colorScheme.surface,
              child: heading,
            ),
          ),
        ),
        SliverList.builder(
          itemCount: tasks.length,
          itemBuilder: (context, index) =>
              _row(state, group, index, tasks[index], reorder: reorder),
        ),
      ],
    );
  }
}

/// A section's menu (D8): a task added there, the section renamed or
/// deleted with its tasks, which asks first.
class const SectionMenu({
  required final String projectId,
  required final StoredSection section,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final content = section.content!;
    return PopupMenuButton<_SectionAction>(
      tooltip: l10n.sectionMenu,
      icon: const Icon(LucideIcons.ellipsisVertical),
      onSelected: (action) async {
        final myrmex = PersonScope.of<MyrmexPerson>(context);
        switch (action) {
          case _SectionAction.add:
            await showQuickAdd(
              context,
              projectId: projectId,
              sectionId: section.id,
            );
          case _SectionAction.edit:
            if (await editSection(context, content) case final edited?) {
              await myrmex.sections.update(section.id, edited);
            }
          case _SectionAction.delete:
            if (await confirmDestructiveAction(
              context,
              title: l10n.sectionDeleteTitle,
              message: l10n.sectionDeleteMessage(content.name),
              confirmLabel: l10n.sectionDelete,
            )) {
              await myrmex.deleteSection(projectId, section.id);
            }
        }
      },
      itemBuilder: (context) => [
        PopupMenuItem(
          value: _SectionAction.add,
          child: MenuEntry(LucideIcons.plus, l10n.taskAddTitle),
        ),
        PopupMenuItem(
          value: _SectionAction.edit,
          child: MenuEntry(LucideIcons.pencil, l10n.sectionEdit),
        ),
        PopupMenuItem(
          value: _SectionAction.delete,
          child: MenuEntry(
            LucideIcons.trash2,
            l10n.sectionDelete,
            destructive: true,
          ),
        ),
      ],
    );
  }
}

/// The [index]th of [tasks], those of [sectionId] in [projectId] in their
/// order, as [child], held to be dragged into another place and taking a
/// drop above it, below it, or under it as its sub-task (D16).
Widget placedTaskRow({
  required MyrmexState state,
  required String projectId,
  required String? sectionId,
  required List<OpenTask> tasks,
  required int index,
  required Widget child,
}) {
  final task = tasks[index];
  final subTasks = subTasksOf(state.tasks, task.id);
  return TaskDropTarget(
    key: ValueKey('drop-${task.id}'),
    projectId: projectId,
    excluded: task.id,
    above: DropSpot(
      sectionId: sectionId,
      after: index > 0 ? tasks[index - 1].content.position : null,
      before: task.content.position,
    ),
    below: DropSpot(
      sectionId: sectionId,
      after: task.content.position,
      before: index + 1 < tasks.length
          ? tasks[index + 1].content.position
          : null,
    ),
    under: DropSpot(
      sectionId: sectionId,
      parentId: task.id,
      after: subTasks.lastOrNull?.content.position,
    ),
    child: DraggableTask(task: task, child: child),
  );
}

/// The heading of the group [key] of tasks grouped by [grouping] on
/// [today] (D17), [labels] naming the labels by their IDs.
String groupTitle(
  BuildContext context,
  TaskGroupKey key,
  TaskGrouping grouping,
  Map<String, String> labels,
  Day today,
) {
  final l10n = AppLocalizations.of(context);
  return switch (key) {
    OverdueGroup() => l10n.overdue,
    DayGroup(:final day?) => dayHeading(context, day, today),
    DayGroup(day: null) => switch (grouping) {
      TaskGrouping.deadline => l10n.rangeNoDeadline,
      _ => l10n.rangeNoDate,
    },
    PriorityGroup(:final priority) => priorityText(l10n, priority),
    LabelGroup(:final labelId?) => labels[labelId] ?? '',
    LabelGroup(labelId: null) => l10n.groupNoLabel,
  };
}

/// A group of a project's list: the tasks of a section, or of none.
typedef _Group = ({String? sectionId, List<OpenTask> tasks});

enum _SectionAction() {
  add,
  edit,
  delete,
}

/// Asks for a new section's name and adds it last in [projectId].
Future<void> addSection(BuildContext context, String projectId) async {
  final myrmex = PersonScope.of<MyrmexPerson>(context);
  final sections = context.read<MyrmexCubit>().state.sectionsOf(projectId);
  final added = await editSection(
    context,
    SectionContent(
      name: '',
      projectId: projectId,
      position: sections.isEmpty ? 0 : sections.last.content!.position + 1,
    ),
  );
  if (added != null) {
    await myrmex.sections.add(added);
  }
}

/// Quick add into [projectId], above its sections.
Future<void> showQuickAddIn(BuildContext context, String projectId) =>
    showQuickAdd(context, projectId: projectId);
