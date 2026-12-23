import 'dart:async';

import 'package:clock/clock.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_myrmex_flutter/l10n/app_localizations.dart';
import 'package:halkyone_myrmex_flutter/src/core/note/note.dart';
import 'package:halkyone_myrmex_flutter/src/core/widget/menu_entry.dart';
import 'package:halkyone_myrmex_flutter/src/feature/project/model/project_view.dart';
import 'package:halkyone_myrmex_flutter/src/feature/project/widget/display_sheet.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/bloc/myrmex_cubit.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/model/task.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/model/task_views.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/widget/task_pickers.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/widget/task_sheet.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/widget/task_texts.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/widget/task_tile.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// The width of its own a project's table needs to show at all (D36);
/// narrower, it is shown as a list.
const projectTableMinWidth = 720.0;

/// A group of a project's table: its heading, none for the tasks in no
/// section, and its tasks.
typedef TableGroup = ({Widget? heading, List<OpenTask> tasks});

const _rowPadding = 12.0;
const _taskMinWidth = 220.0;
const _cellEnd = EdgeInsetsDirectional.only(end: 8);

/// How wide [column] is; the task's takes what is left, at least
/// [_taskMinWidth].
double _widthOf(TaskColumn column) => switch (column) {
  TaskColumn.task => _taskMinWidth,
  TaskColumn.description => 240,
  TaskColumn.date => 130,
  TaskColumn.deadline => 110,
  TaskColumn.priority => 100,
  TaskColumn.labels => 140,
  TaskColumn.created => 90,
};

/// A column's name.
String columnName(AppLocalizations l10n, TaskColumn column) => switch (column) {
  TaskColumn.task => l10n.taskColumnTask,
  TaskColumn.description => l10n.taskColumnDescription,
  TaskColumn.date => l10n.taskColumnDate,
  TaskColumn.deadline => l10n.taskColumnDeadline,
  TaskColumn.priority => l10n.priorityTitle,
  TaskColumn.labels => l10n.labelsTitle,
  TaskColumn.created => l10n.taskColumnCreated,
};

/// A column's icon.
IconData columnIcon(TaskColumn column) => switch (column) {
  TaskColumn.task => LucideIcons.circle,
  TaskColumn.description => LucideIcons.alignLeft,
  TaskColumn.date => LucideIcons.calendar,
  TaskColumn.deadline => LucideIcons.target,
  TaskColumn.priority => LucideIcons.flag,
  TaskColumn.labels => LucideIcons.tag,
  TaskColumn.created => LucideIcons.clock,
};

/// A project's tasks as a table (ADR 0033, D36, as Todoist's), for wide
/// windows: the columns [view] keeps under a heading that stays, a heading
/// opening what can be done with its column, a row opening the task's
/// sheet. Wider than the room it has, it scrolls sideways. Its rows aren't
/// dragged: the list is where they are placed by hand.
class const ProjectTable({
  required final List<TableGroup> groups,
  required final ProjectView view,
  required final ValueChanged<ProjectView> onView,
  super.key,
}) extends StatelessWidget {
  static const headingKey = ValueKey('project-table-heading');

  static ValueKey<String> rowKey(String id) =>
      ValueKey('project-table-row-$id');

  static ValueKey<TaskColumn> columnKey(TaskColumn column) => ValueKey(column);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final need =
        view.columns
            .map(_widthOf)
            .fold<double>(0, (sum, width) => sum + width) +
        2 * _rowPadding;
    Widget table(double width) => SizedBox(
      width: width,
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          PinnedHeaderSliver(
            key: headingKey,
            child: ColoredBox(
              color: theme.colorScheme.surface,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: _rowPadding,
                ),
                child: _Cells(
                  columns: view.columns,
                  cell: (column) => _Heading(
                    column: column,
                    view: view,
                    onView: onView,
                  ),
                ),
              ),
            ),
          ),
          for (final group in groups)
            if (group.heading != null || group.tasks.isNotEmpty)
              SliverMainAxisGroup(
                slivers: [
                  if (group.heading case final heading?)
                    SliverToBoxAdapter(child: heading),
                  SliverList.builder(
                    itemCount: group.tasks.length,
                    itemBuilder: (context, index) => _TableRow(
                      task: group.tasks[index],
                      view: view,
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
      ),
    );
    return LayoutBuilder(
      builder: (context, constraints) => constraints.maxWidth >= need
          ? table(constraints.maxWidth)
          : SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: table(need),
            ),
    );
  }
}

/// A row's cells in [columns]' order and widths, the task's taking what is
/// left.
class const _Cells({
  required final List<TaskColumn> columns,
  required final Widget Function(TaskColumn column) cell,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Row(
    children: [
      for (final column in columns)
        if (column == TaskColumn.task)
          Expanded(child: cell(column))
        else
          SizedBox(width: _widthOf(column), child: cell(column)),
    ],
  );
}

/// A column's heading (as Todoist's): hovered it shows it can be opened,
/// and a tap or click opens what can be done with the column.
class const _Heading({
  required final TaskColumn column,
  required final ProjectView view,
  required final ValueChanged<ProjectView> onView,
}) extends StatefulWidget {
  @override
  State<_Heading> createState() => _HeadingState();
}

class _HeadingState() extends State<_Heading> {
  var _hovered = false;

  Future<void> _filter(BuildContext context) async {
    final l10n = AppLocalizations.of(context);
    final view = widget.view;
    Future<DayRange?> range(DayRange current, {bool deadline = false}) =>
        pickOne(
          context,
          columnName(l10n, widget.column),
          DayRange.values,
          current,
          (range) => rangeText(l10n, range, deadline: deadline),
        );
    switch (widget.column) {
      case TaskColumn.date:
        if (await range(view.date) case final picked?) {
          widget.onView(view.copyWith(date: picked));
        }
      case TaskColumn.deadline:
        if (await range(view.deadline, deadline: true) case final picked?) {
          widget.onView(view.copyWith(deadline: picked));
        }
      case TaskColumn.created:
        if (await range(view.created) case final picked?) {
          widget.onView(view.copyWith(created: picked));
        }
      case TaskColumn.priority:
        if (await pickPriorities(context, view.priorities) case final picked?) {
          widget.onView(view.copyWith(priorities: picked));
        }
      case TaskColumn.labels:
        if (await pickLabels(context, [...view.labelIds]) case final picked?) {
          widget.onView(view.copyWith(labelIds: {...picked}));
        }
      case TaskColumn.task || TaskColumn.description:
        break;
    }
  }

  bool get _filtered => switch (widget.column) {
    TaskColumn.date => widget.view.date != DayRange.all,
    TaskColumn.deadline => widget.view.deadline != DayRange.all,
    TaskColumn.created => widget.view.created != DayRange.all,
    TaskColumn.priority => widget.view.priorities.isNotEmpty,
    TaskColumn.labels => widget.view.labelIds.isNotEmpty,
    TaskColumn.task || TaskColumn.description => false,
  };

  Future<void> _open(BuildContext context) async {
    final l10n = AppLocalizations.of(context);
    final column = widget.column;
    final view = widget.view;
    final at = view.columns.indexOf(column);
    final box = context.findRenderObject()! as RenderBox;
    final overlay =
        Navigator.of(context).overlay!.context.findRenderObject()! as RenderBox;
    final origin = box.localToGlobal(
      box.size.bottomLeft(Offset.zero),
      ancestor: overlay,
    );
    final picked = await showMenu<_ColumnAction>(
      context: context,
      position: RelativeRect.fromRect(
        origin & const Size(1, 1),
        Offset.zero & overlay.size,
      ),
      items: [
        if (column.filters) ...[
          PopupMenuItem(
            value: _ColumnAction.filter,
            child: MenuEntry(LucideIcons.listFilter, l10n.tableFilter),
          ),
          const PopupMenuDivider(),
        ],
        if (column.sorting != null) ...[
          PopupMenuItem(
            value: _ColumnAction.sortUp,
            child: MenuEntry(LucideIcons.arrowUp, l10n.tableSortUp),
          ),
          PopupMenuItem(
            value: _ColumnAction.sortDown,
            child: MenuEntry(LucideIcons.arrowDown, l10n.tableSortDown),
          ),
          const PopupMenuDivider(),
        ],
        PopupMenuItem(
          value: _ColumnAction.left,
          enabled: at > 0,
          child: MenuEntry(LucideIcons.arrowLeft, l10n.tableMoveLeft),
        ),
        PopupMenuItem(
          value: _ColumnAction.right,
          enabled: at < view.columns.length - 1,
          child: MenuEntry(LucideIcons.arrowRight, l10n.tableMoveRight),
        ),
        if (column != TaskColumn.task) ...[
          const PopupMenuDivider(),
          PopupMenuItem(
            value: _ColumnAction.hide,
            child: MenuEntry(LucideIcons.eyeOff, l10n.tableHide),
          ),
        ],
      ],
    );
    if (!context.mounted) {
      return;
    }
    switch (picked) {
      case _ColumnAction.filter:
        await _filter(context);
      case _ColumnAction.sortUp:
        widget.onView(
          view.copyWith(sorting: column.sorting, descending: false),
        );
      case _ColumnAction.sortDown:
        widget.onView(view.copyWith(sorting: column.sorting, descending: true));
      case _ColumnAction.left:
        widget.onView(view.movingColumn(column, -1));
      case _ColumnAction.right:
        widget.onView(view.movingColumn(column, 1));
      case _ColumnAction.hide:
        widget.onView(view.withColumn(column, shown: false));
      case null:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final view = widget.view;
    final sorted =
        widget.column.sorting != null && widget.column.sorting == view.sorting;
    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: InkWell(
        key: ProjectTable.columnKey(widget.column),
        onTap: () => unawaited(_open(context)),
        child: Container(
          height: 40,
          color: _hovered ? theme.colorScheme.surfaceContainerHigh : null,
          padding: const EdgeInsetsDirectional.only(start: 8, end: 4),
          child: Row(
            children: [
              Flexible(
                child: Text(
                  columnName(l10n, widget.column),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelLarge,
                ),
              ),
              if (sorted)
                Icon(
                  view.descending ? LucideIcons.arrowDown : LucideIcons.arrowUp,
                  size: 14,
                ),
              if (_filtered) const Icon(LucideIcons.listFilter, size: 14),
              if (_hovered) ...[
                const Spacer(),
                const Icon(LucideIcons.ellipsis, size: 18),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

enum _ColumnAction() {
  filter,
  sortUp,
  sortDown,
  left,
  right,
  hide,
}

class const _TableRow({
  required final OpenTask task,
  required final ProjectView view,
}) extends StatelessWidget {
  Widget _detail(BuildContext context, IconData icon, String text) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    return Padding(
      padding: const EdgeInsetsDirectional.only(start: 8),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: muted),
          const SizedBox(width: 2),
          Text(text, style: theme.textTheme.bodySmall?.copyWith(color: muted)),
        ],
      ),
    );
  }

  Widget _text(String text, TextStyle? style) => Padding(
    padding: _cellEnd + const EdgeInsetsDirectional.only(start: 8),
    child: Text(
      text,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: style,
    ),
  );

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final state = context.watch<MyrmexCubit>().state;
    final content = task.content;
    final today = Day.of(clock.now());
    final small = theme.textTheme.bodySmall;
    final muted = theme.colorScheme.onSurfaceVariant;
    final subTasks = subTasksOf(state.tasks, task.id);
    final comments = state.commentsOn(task.id).length;
    final reminders = content.reminders.length + content.reminderTimes.length;
    final hidden = view.hiddenDetails;
    final labels = [
      for (final id in content.labelIds)
        for (final label in state.labels)
          if (label.id == id) label.content!.name,
    ];
    Widget cell(TaskColumn column) => switch (column) {
      TaskColumn.task => Row(
        children: [
          TaskCheck(task: task),
          Flexible(
            child: Text(
              content.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: content.completed
                  ? TextStyle(
                      color: muted,
                      decoration: TextDecoration.lineThrough,
                    )
                  : null,
            ),
          ),
          if (subTasks.isNotEmpty && !hidden.contains(TaskDetail.subTasks))
            _detail(
              context,
              LucideIcons.listTree,
              '${subTasks.where((t) => t.content.completed).length}/'
              '${subTasks.length}',
            ),
          if (comments > 0 && !hidden.contains(TaskDetail.comments))
            _detail(context, LucideIcons.messageSquare, '$comments'),
          if (reminders > 0 && !hidden.contains(TaskDetail.reminders))
            _detail(context, LucideIcons.alarmClock, '$reminders'),
          const SizedBox(width: 8),
        ],
      ),
      TaskColumn.description => _text(
        content.description.firstLine,
        small?.copyWith(color: muted),
      ),
      TaskColumn.date => switch (content.date) {
        final date? => _text(
          dateText(context, date, today),
          small?.copyWith(
            color: dateColor(
              context,
              date.day,
              today,
              done: content.completed,
            ),
          ),
        ),
        null => const SizedBox.shrink(),
      },
      TaskColumn.deadline => switch (content.deadline) {
        final deadline? => _text(
          dayText(context, deadline, today),
          small?.copyWith(color: muted),
        ),
        null => const SizedBox.shrink(),
      },
      TaskColumn.priority =>
        content.priority == Priority.none
            ? const SizedBox.shrink()
            : _text(
                priorityText(l10n, content.priority),
                small?.copyWith(
                  color: priorityColor(context, content.priority),
                ),
              ),
      TaskColumn.labels => _text(
        labels.join(', '),
        small?.copyWith(color: muted),
      ),
      TaskColumn.created => switch (addedAt(task.id)) {
        final at? => _text(
          dayText(context, Day.of(at.toLocal()), today),
          small?.copyWith(color: muted),
        ),
        null => const SizedBox.shrink(),
      },
    };
    return InkWell(
      key: ProjectTable.rowKey(task.id),
      onTap: () => openTaskSheet(context, task.id),
      child: DecoratedBox(
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(color: theme.colorScheme.outlineVariant),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: _rowPadding),
          child: _Cells(columns: view.columns, cell: cell),
        ),
      ),
    );
  }
}

/// What a table shows (D36, as Todoist's Columns): its columns, each on or
/// off, and what its task cell says beside a task's name.
Future<void> showTableColumns(
  BuildContext context, {
  required ProjectView Function(MyrmexState state) viewOf,
  required Future<void> Function(ProjectView view) write,
}) => showAdaptiveSheet<void>(
  context,
  builder: (context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final view = viewOf(context.watch<MyrmexCubit>().state);
    Widget heading(String text) => Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: Text(text, style: theme.textTheme.titleSmall),
    );
    return SheetScaffold(
      title: l10n.tableColumns,
      body: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          RoundedGroup(
            children: [
              for (final column in TaskColumn.values)
                if (column != TaskColumn.task)
                  SwitchListTile(
                    secondary: Icon(columnIcon(column)),
                    title: Text(columnName(l10n, column)),
                    value: view.columns.contains(column),
                    onChanged: (on) =>
                        write(view.withColumn(column, shown: on)),
                  ),
            ],
          ),
          heading(l10n.tableDetails),
          RoundedGroup(
            children: [
              for (final (detail, icon, name) in [
                (
                  TaskDetail.subTasks,
                  LucideIcons.listTree,
                  l10n.tableSubTasks,
                ),
                (
                  TaskDetail.comments,
                  LucideIcons.messageSquare,
                  l10n.commentsTitle,
                ),
                (
                  TaskDetail.reminders,
                  LucideIcons.alarmClock,
                  l10n.tableReminders,
                ),
              ])
                SwitchListTile(
                  secondary: Icon(icon),
                  title: Text(name),
                  value: !view.hiddenDetails.contains(detail),
                  onChanged: (on) => write(
                    view.copyWith(
                      hiddenDetails: on
                          ? ({...view.hiddenDetails}..remove(detail))
                          : {...view.hiddenDetails, detail},
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
      footer: Row(
        children: [
          TextButton(
            onPressed: tableIsDefault(view)
                ? null
                : () => write(
                    view.copyWith(
                      columns: TaskColumn.shownAtFirst,
                      hiddenDetails: const {},
                    ),
                  ),
            child: Text(l10n.displayReset),
          ),
          const Spacer(),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(l10n.displayDone),
          ),
        ],
      ),
    );
  },
);

/// Whether a table shows what it does at first.
bool tableIsDefault(ProjectView view) =>
    view.hiddenDetails.isEmpty &&
    view.columns.length == TaskColumn.shownAtFirst.length &&
    [
      for (final (index, column) in view.columns.indexed)
        column == TaskColumn.shownAtFirst[index],
    ].every((same) => same);
