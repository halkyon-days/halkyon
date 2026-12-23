import 'dart:async';
import 'dart:math' as math;

import 'package:clock/clock.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_myrmex_flutter/l10n/app_localizations.dart';
import 'package:halkyone_myrmex_flutter/src/app/myrmex_dependencies.dart';
import 'package:halkyone_myrmex_flutter/src/core/note/note.dart';
import 'package:halkyone_myrmex_flutter/src/feature/location/model/task_location.dart';
import 'package:halkyone_myrmex_flutter/src/feature/project/widget/project_icon.dart';
import 'package:halkyone_myrmex_flutter/src/feature/sharing/widget/assignees.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/bloc/myrmex_cubit.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/model/task.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/model/task_views.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/widget/date_picker.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/widget/task_drag.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/widget/task_reveal.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/widget/task_selection.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/widget/task_sheet.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/widget/task_texts.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/widget/task_writes.dart';
import 'package:halkyone_myrmex_flutter/src/feature/weather/widget/weather_widgets.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// A task's row (ADR 0033, D8): its round check in its priority's colour,
/// its title (struck through once done), the first line of its
/// description, and what it has: its date in the colour of how near it is,
/// its deadline, how many of its sub-tasks are done, its labels; where
/// [showProject], the project and section it is in at the end of that
/// line. A tap opens its sheet; the check marks it done, which can be
/// undone for a moment.
///
/// Where [selectable] and tasks can be chosen (D14, as Todoist's), the row
/// swiped right is chosen, a tap then choosing it or letting it go, and
/// swiped left asks for its date; held, it is dragged where its list lets
/// it be (D16).
///
/// Where [later], it is a later time of a repeating task (a project's
/// Calendar, D17): muted, a recurrence's mark in place of the check, not
/// chosen nor swiped; a tap opens the task's sheet.
///
/// Each row stands in a rounded box, as Todoist's (the developer's review,
/// 3 Nov 2026), the rows of one list together a group rounded at its ends
/// ([position], [taskGroup]); the box is the row's own surface, so its
/// colour while chosen stays inside it as the list scrolls under a pinned
/// heading.
class const TaskTile({
  required final OpenTask task,
  final bool showProject = false,
  final bool selectable = true,
  final bool later = false,
  final TaskRowPosition position = TaskRowPosition.alone,

  /// Opens the task in place of the one showing, as a sheet's sub-tasks
  /// do; by default a tap opens the task's sheet.
  final ValueChanged<String>? onOpen,
  super.key,
}) extends StatelessWidget {
  /// The key of the mark of a task whose forecast doesn't fit (D40).
  static const weatherMarkKey = Key('weatherMark');

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final state = context.watch<MyrmexCubit>().state;
    // The task just added brings itself into view (the developer's
    // review, 10 Nov 2026); a row on a screen out of sight leaves it to
    // the one in view.
    final reveal = TaskRevealScope.maybeOf(context);
    if (reveal != null &&
        reveal.pending == task.id &&
        TickerMode.valuesOf(context).enabled &&
        reveal.claim(task.id)) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted) {
          revealRow(context, reveal);
        }
      });
    }
    final content = task.content;
    final today = Day.of(clock.now());
    final muted = theme.colorScheme.onSurfaceVariant;
    final small = theme.textTheme.bodySmall;
    final subTasks = subTasksOf(state.tasks, task.id);
    final labels = {
      for (final label in state.labels) label.id: label.content!,
    };
    final project = state.projectOf(content.projectId);
    final section = switch (content.sectionId) {
      final id? =>
        state.sections
            .where((section) => section.id == id)
            .firstOrNull
            ?.content,
      null => null,
    };
    Widget meta(IconData icon, String text, Color color) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: color),
        const SizedBox(width: 4),
        Flexible(
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: small?.copyWith(color: color),
          ),
        ),
      ],
    );
    final details = [
      if (content.date case final date?)
        meta(
          date.repeat == null ? LucideIcons.calendar : LucideIcons.repeat,
          dateText(context, date, today),
          dateColor(context, date.day, today, done: content.completed),
        ),
      // Its forecast no longer fitting the weather it needs (D40).
      if (weatherMisses(context, content) case final missed?
          when missed.isNotEmpty)
        Tooltip(
          key: TaskTile.weatherMarkKey,
          message: weatherMissesText(context, missed),
          child: Icon(
            LucideIcons.cloudAlert,
            size: 14,
            color: theme.colorScheme.error,
          ),
        ),
      if (content.deadline case final deadline?)
        meta(LucideIcons.target, dayText(context, deadline, today), muted),
      if (locationsText(content.locations) case final place?)
        meta(LucideIcons.mapPin, place, muted),
      if (subTasks.isNotEmpty)
        meta(
          LucideIcons.listTree,
          '${subTasks.where((t) => t.content.completed).length}/'
          '${subTasks.length}',
          muted,
        ),
      if (state.commentsOn(task.id).length case final count when count > 0)
        meta(LucideIcons.messageSquare, '$count', muted),
      // Its files, the description's and its comments' (the developer's,
      // 1 Dec 2026: a phone showed no sign of them).
      if (state.attachments
              .where((file) => file.content?.taskId == task.id)
              .length
          case final count when count > 0)
        meta(LucideIcons.paperclip, '$count', muted),
      for (final id in content.labelIds)
        if (labels[id] case final label?)
          meta(
            LucideIcons.tag,
            label.name,
            switch (label.color) {
              final color? => paletteText(context, color),
              null => muted,
            },
          ),
    ];
    // At the row's end (the developer's review, 3 Nov 2026), as Todoist's.
    final where = showProject && project != null
        ? Flexible(
            child: Padding(
              padding: const EdgeInsets.only(left: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Flexible(
                    child: Text(
                      [
                        if (project.inbox)
                          l10n.shellTabInbox
                        else
                          project.content!.name,
                        ?section?.name,
                      ].join(' / '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: small?.copyWith(color: muted),
                    ),
                  ),
                  const SizedBox(width: 4),
                  Icon(
                    projectIconOf(project),
                    size: 14,
                    color: muted,
                  ),
                ],
              ),
            ),
          )
        : null;
    final selection = selectable && !later
        ? TaskSelectionScope.maybeOf(context)
        : null;
    final chosen = selection?.ids.contains(task.id) ?? false;
    final subtitle =
        details.isEmpty && content.description.isNone && where == null
        ? null
        : Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (!content.description.isNone)
                Text(
                  content.description.firstLine,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              if (details.isNotEmpty || where != null)
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  // Where the task is ends the line of its date, as its
                  // place, not a detail of it (the developer's, 1 Nov).
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Wrap(
                          spacing: 12,
                          runSpacing: 2,
                          children: details,
                        ),
                      ),
                      ?where,
                    ],
                  ),
                ),
            ],
          );
    // The check stands by the title's first line, not in the middle of the
    // row, as Todoist's (the developer's review, 4 Nov 2026): a ListTile
    // centres its leading or tops it at a padding, never at the title's
    // line, so the check and the texts share its title, the texts lowered
    // by half of what the check's 48 dp tap target is taller than a line.
    final titleStyle = theme.textTheme.bodyLarge;
    final line = MediaQuery.textScalerOf(
      context,
    ).scale((titleStyle?.fontSize ?? 16) * (titleStyle?.height ?? 1.5));
    const target = 48.0;
    final check = later
        ? Tooltip(
            message: l10n.taskLater,
            child: SizedBox.square(
              dimension: target,
              child: Icon(LucideIcons.repeat, color: muted, size: 20),
            ),
          )
        : TaskCheck(task: task);
    Widget tile = ListTile(
      selected: chosen,
      selectedTileColor: theme.colorScheme.secondaryContainer,
      selectedColor: theme.colorScheme.onSecondaryContainer,
      contentPadding: const EdgeInsets.only(left: 4, right: 16),
      minVerticalPadding: 4,
      title: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: EdgeInsets.only(top: math.max(0, (line - target) / 2)),
            child: check,
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(
                top: math.max(0, (target - line) / 2),
                bottom: 4,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    content.title,
                    style: content.completed
                        ? TextStyle(
                            decoration: TextDecoration.lineThrough,
                            color: muted,
                          )
                        : later
                        ? TextStyle(color: muted)
                        : null,
                  ),
                  if (subtitle != null)
                    DefaultTextStyle.merge(
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: chosen
                            ? theme.colorScheme.onSecondaryContainer
                            : muted,
                      ),
                      child: subtitle,
                    ),
                ],
              ),
            ),
          ),
          // Who it is assigned to in its shared project (ADR 0052, D7).
          if (assigneeOf(context, project, content) case final assignee?)
            Padding(
              padding: EdgeInsets.only(
                left: 8,
                top: math.max(0, (target - 24) / 2),
              ),
              child: Tooltip(
                message: l10n.taskAssignedTo(memberNameOf(assignee)),
                child: MemberFace(face: assignee),
              ),
            ),
        ],
      ),
      onTap: selection != null && selection.active
          ? () => selection.toggle(task.id)
          : switch (onOpen) {
              final open? => () => open(task.id),
              null => () => openTaskSheet(context, task.id),
            },
    );
    // A right click opens the task's menu, unless tasks are being chosen
    // (the developer's review, 9 Nov 2026).
    if (selection == null || !selection.active) {
      tile = GestureDetector(
        onSecondaryTapUp: (details) =>
            unawaited(showTaskMenu(context, task, details.globalPosition)),
        child: tile,
      );
    }
    if (selection == null) {
      return rowBox(context, position, tile);
    }
    Widget swipe(IconData icon, Color color, Alignment alignment) => ColoredBox(
      color: color,
      child: Align(
        alignment: alignment,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Icon(icon, color: Colors.white),
        ),
      ),
    );
    final row = Semantics(
      customSemanticsActions: {
        CustomSemanticsAction(label: l10n.swipeSelect): () =>
            selection.toggle(task.id),
        CustomSemanticsAction(label: l10n.swipeDate): () =>
            unawaited(_pickDate(context)),
      },
      // Never dismissed: each swipe acts and the row springs back. Not
      // under a mouse, which drags the row at once instead (16 Nov 2026).
      child: UnderMouse(
        // Left out rather than given no direction, with which it would
        // take vertical drags (checked with Flutter v3.47).
        builder: (context, mouse) => mouse
            ? tile
            : Dismissible(
                key: ValueKey('swipe-${task.id}'),
                background: swipe(
                  LucideIcons.squareCheck,
                  PaletteColor.pacific.outline,
                  Alignment.centerLeft,
                ),
                secondaryBackground: swipe(
                  LucideIcons.calendar,
                  PaletteColor.carrot.outline,
                  Alignment.centerRight,
                ),
                confirmDismiss: (direction) async {
                  if (direction == DismissDirection.startToEnd) {
                    selection.toggle(task.id);
                  } else {
                    await _pickDate(context);
                  }
                  return false;
                },
                child: tile,
              ),
      ),
    );
    return rowBox(context, position, row);
  }

  /// Asks for the task's date and writes it.
  Future<void> _pickDate(BuildContext context) async {
    final tasks = PersonScope.of<MyrmexPerson>(context).tasks;
    final content = task.content;
    if (await pickTaskDate(context, current: content.date) case (
      :final date,
    )) {
      await tasks.update(task.id, content.copyWith(date: () => date));
    }
  }
}

/// A task's round check (ADR 0033, D8), its ring in its priority's colour;
/// a tap marks it done or not, and offers to undo it for a moment.
class const TaskCheck({required final OpenTask task, super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final content = task.content;
    final color =
        priorityColor(context, content.priority) ??
        theme.colorScheme.onSurfaceVariant;
    // A Viewer of its project completes nothing (ADR 0052, D12).
    final viewOnly = context.select<MyrmexCubit, bool>(
      (cubit) => cubit.state.projectOf(content.projectId)?.viewOnly ?? false,
    );
    return IconButton(
      tooltip: content.completed ? l10n.taskReopen : l10n.taskComplete,
      icon: Icon(
        content.completed ? LucideIcons.circleCheck : LucideIcons.circle,
        color: color,
      ),
      onPressed: viewOnly
          ? null
          : () async {
              final person = PersonScope.of<MyrmexPerson>(context);
              final tasks = person.tasks;
              final stored = StoredTask(task.id, content);
              final done = !content.completed;
              if (done) {
                // Felt as the tap lands, not once it is written.
                unawaited(person.completionFeedback.completed());
              }
              final reopen = context
                  .read<MyrmexCubit>()
                  .state
                  .settings
                  .tasks
                  .resetSubTasks;
              final now = clock.now();
              // Taken now: the row leaves its list at once, gone by the time the
              // write ends (17 Nov 2026).
              final messenger = ScaffoldMessenger.of(context);
              // Filled at once; taken back, with a snack bar, where not kept.
              final before = await writeTasks(
                context,
                change: (all) => withChanges(all, {
                  task.id: completedContent(content, now: now, done: done),
                }),
                write: () =>
                    tasks.complete(stored, done: done, reopenSubTasks: reopen),
              );
              if (before != null && done) {
                showUndoSnackBarOn(
                  messenger,
                  message: l10n.taskCompleted,
                  onUndo: () => unawaited(tasks.restore(before)),
                );
              }
            },
    );
  }
}

/// [row] in its rounded box at [position] in its group, apart from the next
/// by a hairline: a task's, or a calendar's event's (D39).
Widget rowBox(BuildContext context, TaskRowPosition position, Widget row) {
  const outer = Radius.circular(16);
  const inner = Radius.circular(4);
  final top = switch (position) {
    TaskRowPosition.alone || TaskRowPosition.first => outer,
    _ => inner,
  };
  final bottom = switch (position) {
    TaskRowPosition.alone || TaskRowPosition.last => outer,
    _ => inner,
  };
  return Padding(
    padding: const EdgeInsets.fromLTRB(12, 1, 12, 1),
    child: Material(
      color: Theme.of(context).colorScheme.surfaceContainer,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: top, bottom: bottom),
      ),
      child: row,
    ),
  );
}

/// Where a row stands in its list's group (the developer's review, 3 Nov
/// 2026): the group's box is rounded at its ends only.
enum TaskRowPosition() {
  alone,
  first,
  middle,
  last,
}

/// Where the [index]th of [length] rows stands in their group.
TaskRowPosition rowPosition(int index, int length) => switch ((index, length)) {
  (_, 1) => TaskRowPosition.alone,
  (0, _) => TaskRowPosition.first,
  (final i, final n) when i == n - 1 => TaskRowPosition.last,
  _ => TaskRowPosition.middle,
};

/// [rows] as one group, each told where it stands in it.
List<Widget> taskGroup(List<Widget Function(TaskRowPosition)> rows) => [
  for (final (index, row) in rows.indexed) row(rowPosition(index, rows.length)),
];
