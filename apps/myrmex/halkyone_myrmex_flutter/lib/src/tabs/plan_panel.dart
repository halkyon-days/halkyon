import 'dart:async';

import 'package:clock/clock.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_myrmex_flutter/l10n/app_localizations.dart';
import 'package:halkyone_myrmex_flutter/src/feature/project/model/project_tree.dart';
import 'package:halkyone_myrmex_flutter/src/feature/project/model/stored_project.dart';
import 'package:halkyone_myrmex_flutter/src/feature/project/widget/project_icon.dart';
import 'package:halkyone_myrmex_flutter/src/feature/sharing/myrmex_sharing.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/bloc/myrmex_cubit.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/model/task.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/model/task_search.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/model/task_views.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/widget/task_drag.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/widget/task_texts.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/widget/task_tile.dart';
import 'package:halkyone_myrmex_flutter/src/tabs/today_tab.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// A group of Today's Plan (D30).
enum _PlanGroup() {
  overdue,
  toPlan,
  timed,
  noDate,
}

/// Today's Plan (ADR 0033, D30, as Todoist's desktop Today): beside the day
/// of hours from medium widths on, a sheet over its foot on a phone. Its
/// tasks ([planOf]) in groups, each folding under its heading with its
/// count: *Overdue* with Reschedule, *To plan* (today's without a time),
/// *Time-blocked* (today's with one) and *No date* (D34), narrowed to the projects [projectIds]
/// names (none: all), picked from *All projects* ([onProjects]). A row held
/// and dropped on an hour goes there, on that hour's day; a block of today
/// dropped on the Plan loses its time and stays today ([moveTask], which can
/// be undone). [onDragging] hears when one of its rows is being dragged, as
/// the phone's sheet then steps aside; [onClose] closes it where given.
class const PlanPanel({
  required final Set<String> projectIds,
  required final ValueChanged<Set<String>> onProjects,
  final ValueChanged<bool>? onDragging,
  final VoidCallback? onClose,
  final VoidCallback? onHeaderTap,
  super.key,
}) extends StatefulWidget {
  /// The key of the Plan, where a block dropped loses its time.
  static const dropKey = ValueKey('plan-drop');

  /// The key of the button picking the projects shown.
  static const projectsKey = ValueKey('plan-projects');

  @override
  State<PlanPanel> createState() => _PlanPanelState();
}

class _PlanPanelState() extends State<PlanPanel> {
  /// The groups folded away, for as long as the Plan shows.
  final _folded = <_PlanGroup>{};

  /// Whether one of the Plan's own rows is being dragged: dropped back on
  /// it, nothing changes.
  bool _dragging = false;

  void _drag(bool dragging) {
    if (dragging != _dragging) {
      setState(() => _dragging = dragging);
    }
    widget.onDragging?.call(dragging);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final state = context.watch<MyrmexCubit>().state;
    final today = Day.of(clock.now());
    // Whose, as Today's Display chose (ADR 0052, D9).
    final plan = planOf(
      assignedFor(context, state, state.tasks, state.settings.today.assignees),
      today,
      projectIds: widget.projectIds,
    );
    bool timedToday(String id) => state.tasks.any(
      (task) =>
          task.id == id &&
          !task.content.completed &&
          task.content.date?.day == today &&
          task.content.date?.time != null,
    );
    final groups = [
      (_PlanGroup.overdue, l10n.overdue, plan.overdue),
      (_PlanGroup.toPlan, l10n.planToPlan, plan.toPlan),
      (_PlanGroup.timed, l10n.planTimeBlocked, plan.timed),
      (_PlanGroup.noDate, l10n.planNoDate, plan.noDate),
    ];
    return DragTarget<TaskDrag>(
      key: PlanPanel.dropKey,
      // A block of the day, not one of the Plan's own rows dropped back.
      onWillAcceptWithDetails: (details) =>
          !_dragging && timedToday(details.data.id),
      onAcceptWithDetails: (details) => unawaited(
        moveTask(context, details.data.id, today, allDay: true),
      ),
      builder: (context, candidates, _) => Stack(
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _PlanHeading(
                count: plan.count,
                projectIds: widget.projectIds,
                onProjects: widget.onProjects,
                onClose: widget.onClose,
                onTap: widget.onHeaderTap,
              ),
              Expanded(
                child: plan.isEmpty
                    ? Center(
                        child: Text(
                          l10n.planEmpty,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      )
                    : ListView(
                        padding: EdgeInsets.only(
                          bottom: 16 + FlushNavigationBar.coverOf(context),
                        ),
                        children: [
                          for (final (group, title, tasks) in groups)
                            if (tasks.isNotEmpty) ...[
                              _GroupHeading(
                                title: title,
                                count: tasks.length,
                                folded: _folded.contains(group),
                                onFold: () => setState(() {
                                  if (!_folded.remove(group)) {
                                    _folded.add(group);
                                  }
                                }),
                                action: group == _PlanGroup.overdue
                                    ? TextButton(
                                        style: TextButton.styleFrom(
                                          visualDensity: VisualDensity.compact,
                                          foregroundColor: paletteText(
                                            context,
                                            PaletteColor.cerise,
                                          ),
                                        ),
                                        onPressed: () =>
                                            reschedule(context, tasks),
                                        child: Text(l10n.reschedule),
                                      )
                                    : null,
                              ),
                              if (!_folded.contains(group))
                                ...taskGroup([
                                  for (final task in tasks)
                                    (position) => DraggableTask(
                                      key: ValueKey('plan-${task.id}'),
                                      task: task,
                                      onDragging: _drag,
                                      child: TaskTile(
                                        task: task,
                                        showProject: true,
                                        selectable: false,
                                        position: position,
                                      ),
                                    ),
                                ]),
                            ],
                        ],
                      ),
              ),
            ],
          ),
          if (candidates.isNotEmpty)
            Positioned.fill(
              child: IgnorePointer(
                child: ColoredBox(
                  color: theme.colorScheme.primary.withValues(alpha: 0.12),
                  child: Align(
                    alignment: Alignment.topCenter,
                    child: Padding(
                      padding: const EdgeInsets.only(top: 64),
                      child: Text(
                        l10n.planDropHint,
                        style: theme.textTheme.labelLarge?.copyWith(
                          color: theme.colorScheme.primary,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// The Plan's heading: its name and count, the projects it shows, and
/// where given its close button; [onTap] where the heading itself is tapped.
class const _PlanHeading({
  required final int count,
  required final Set<String> projectIds,
  required final ValueChanged<Set<String>> onProjects,
  final VoidCallback? onClose,
  final VoidCallback? onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final state = context.watch<MyrmexCubit>().state;
    final label = switch (projectIds.length) {
      0 => l10n.planAllProjects,
      1 => _projectName(l10n, state.projectOf(projectIds.single)),
      final many => l10n.planProjectsCount(many),
    };
    return InkWell(
      onTap: onTap,
      child: SizedBox(
        height: 56,
        child: Padding(
          padding: const EdgeInsets.only(left: 16, right: 4),
          child: Row(
            children: [
              Text(l10n.planTitle, style: theme.textTheme.titleMedium),
              const SizedBox(width: 8),
              Text(
                '$count',
                style: theme.textTheme.titleMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              // At the end, beside the close button (the developer's review,
              // 7 Nov 2026: a spacer and a flexible of four shares left a
              // fifth of the room after them), shortened where it is long.
              Expanded(
                child: Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: TextButton.icon(
                    key: PlanPanel.projectsKey,
                    iconAlignment: IconAlignment.end,
                    icon: const Icon(LucideIcons.chevronDown, size: 18),
                    label: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    onPressed: () =>
                        _pickProjects(context, projectIds, onProjects),
                  ),
                ),
              ),
              if (onClose case final close?)
                IconButton(
                  tooltip: l10n.planHide,
                  icon: const Icon(LucideIcons.x),
                  onPressed: close,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A group's heading in the Plan: a chevron folding it, its name and count,
/// and an [action] at its end.
class const _GroupHeading({
  required final String title,
  required final int count,
  required final bool folded,
  required final VoidCallback onFold,
  final Widget? action,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 8, 8, 0),
      child: Row(
        children: [
          IconButton(
            tooltip: folded
                ? l10n.planGroupShow(title)
                : l10n.planGroupHide(title),
            icon: Icon(
              folded ? LucideIcons.chevronRight : LucideIcons.chevronDown,
              size: 18,
            ),
            onPressed: onFold,
          ),
          Flexible(
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.titleSmall,
            ),
          ),
          const SizedBox(width: 8),
          Text(
            '$count',
            style: theme.textTheme.titleSmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const Spacer(),
          ?action,
        ],
      ),
    );
  }
}

/// [project]'s name, the Inbox's in the app's language.
String _projectName(AppLocalizations l10n, StoredProject? project) =>
    switch (project) {
      StoredProject(inbox: true) => l10n.shellTabInbox,
      final project? => project.content?.name ?? '',
      null => '',
    };

/// Asks which projects the Plan shows, as Todoist's *Filter by project*: a
/// field searching their names and a box to tick for each, the Inbox first,
/// a sub-project under the path of its parents (D28); each tick applied at
/// once through [onProjects], none ticked showing all.
Future<void> _pickProjects(
  BuildContext context,
  Set<String> current,
  ValueChanged<Set<String>> onProjects,
) {
  final l10n = AppLocalizations.of(context);
  final state = context.read<MyrmexCubit>().state;
  final inbox = state.projects.where((project) => project.inbox).firstOrNull;
  final choices = [
    if (inbox != null) (project: inbox, path: null as String?),
    for (final node in projectTree(state.projects))
      (project: node.project, path: _pathOf(state, node.project)),
  ];
  var picked = {...current};
  var query = '';
  return showDialog<void>(
    context: context,
    builder: (context) => StatefulBuilder(
      builder: (context, setState) {
        final words = folded(query.trim());
        final shown = [
          for (final choice in choices)
            if (words.isEmpty ||
                folded(_projectName(l10n, choice.project)).contains(words))
              choice,
        ];
        void set(Set<String> ids) {
          setState(() => picked = ids);
          onProjects(ids);
        }

        return AlertDialog(
          title: Text(l10n.planFilterTitle),
          contentPadding: const EdgeInsets.symmetric(vertical: 8),
          content: SizedBox(
            width: 360,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: TextField(
                    decoration: InputDecoration(
                      prefixIcon: const Icon(LucideIcons.search),
                      hintText: l10n.planFilterTitle,
                    ),
                    onChanged: (text) => setState(() => query = text),
                  ),
                ),
                const SizedBox(height: 8),
                Flexible(
                  child: ListView(
                    shrinkWrap: true,
                    children: [
                      for (final (:project, :path) in shown)
                        CheckboxListTile(
                          secondary: Icon(
                            projectIconOf(project),
                            color: switch (state.colorOf(project.id)) {
                              final color? => paletteText(context, color),
                              null => null,
                            },
                          ),
                          title: Text(_projectName(l10n, project)),
                          subtitle: path == null ? null : Text(path),
                          value: picked.contains(project.id),
                          onChanged: (on) => set(
                            (on ?? false)
                                ? {...picked, project.id}
                                : ({...picked}..remove(project.id)),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: picked.isEmpty ? null : () => set({}),
              child: Text(l10n.planAllProjects),
            ),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(l10n.displayDone),
            ),
          ],
        );
      },
    ),
  );
}

/// The path of [project]'s parents, outermost first ("Work / Clients");
/// null for a project of its own. Stops at a parent already passed, as
/// parents run in a circle where two devices moved each under the other.
String? _pathOf(MyrmexState state, StoredProject project) {
  final names = <String>[];
  final passed = {project.id};
  var parentId = project.content?.parentId;
  while (parentId != null && passed.add(parentId)) {
    final parent = state.projectOf(parentId);
    if (parent == null || parent.inbox || parent.content == null) {
      break;
    }
    names.insert(0, parent.content!.name);
    parentId = parent.content!.parentId;
  }
  return names.isEmpty ? null : names.join(' / ');
}
