import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_myrmex_flutter/l10n/app_localizations.dart';
import 'package:halkyone_myrmex_flutter/src/app/myrmex_dependencies.dart';
import 'package:halkyone_myrmex_flutter/src/core/privacy/myrmex_keys.dart';
import 'package:halkyone_myrmex_flutter/src/feature/project/model/project_view.dart';
import 'package:halkyone_myrmex_flutter/src/feature/project/widget/project_table.dart';
import 'package:halkyone_myrmex_flutter/src/feature/settings/model/myrmex_settings.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/bloc/myrmex_cubit.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/model/task.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/widget/task_pickers.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/widget/task_texts.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// What a Display sheet sets (ADR 0033, D17): a project's view, or
/// Upcoming's in the person's settings. [viewOf] reads its done tasks,
/// future occurrences, sorting and filters, [write] keeps them, [layout]
/// builds the rows above them (the layout's picker and what goes with
/// it), and [reset] puts it all back as at first, which [isDefault] says
/// it is.
final class const DisplayTarget({
  required final ProjectView Function(MyrmexState state) viewOf,
  required final Future<void> Function(
    MyrmexPerson myrmex,
    MyrmexState state,
    ProjectView view,
  )
  write,
  required final bool Function(MyrmexState state) isDefault,
  required final Future<void> Function(MyrmexPerson myrmex, MyrmexState state)
  reset,
  required final List<Widget> Function(
    BuildContext context,
    MyrmexState state,
    Future<void> Function(Future<void> Function(MyrmexPerson myrmex) change)
    apply,
  )
  layout,

  /// Whether it groups (a project's list and board).
  final bool Function(MyrmexState state) grouping = _never,

  /// Whether it filters by date (a project; Upcoming is days already).
  final bool dateFilter = true,

  /// Whether it shows repeating tasks' later times (a Calendar, Upcoming).
  final bool Function(MyrmexState state) occurrences = _never,

  /// The sortings it offers; manual first, named [manualText].
  final List<TaskSorting> sortings = TaskSorting.values,
  final String Function(AppLocalizations l10n)? manualText,

  /// Whether it sets its layout alone (Today's, D30): no done tasks,
  /// sorting nor filters but whose tasks it keeps.
  final bool layoutOnly = false,

  /// Whether it chooses whose tasks it keeps (ADR 0052, D9): a shared
  /// project, Today and Upcoming.
  final bool Function(MyrmexState state) assignees = _never,

  /// Whose tasks it keeps where none was chosen.
  final AssigneeFilter assigneesByDefault = AssigneeFilter.everyone,
});

bool _never(MyrmexState state) => false;

/// A project's Display (D17): its layout (list, board, calendar), done
/// tasks, grouping but in a Calendar, future occurrences in one, sorting,
/// filters; kept in the project's sealed row.
DisplayTarget projectDisplay(String projectId) {
  ProjectView viewOf(MyrmexState state) =>
      state.projectOf(projectId)?.content?.view ?? const ProjectView();
  Future<void> write(
    MyrmexPerson myrmex,
    MyrmexState state,
    ProjectView view,
  ) async {
    if (state.projectOf(projectId)?.content case final content?) {
      await myrmex.projects.update(projectId, content.copyWith(view: view));
    }
  }

  bool calendar(MyrmexState state) =>
      viewOf(state).layout == ProjectLayout.calendar;
  return DisplayTarget(
    viewOf: viewOf,
    write: write,
    // Reset returns to the Display the project was made with (D28).
    isDefault: (state) =>
        state.projectOf(projectId)?.content?.viewIsDefault ?? true,
    reset: (myrmex, state) => write(
      myrmex,
      state,
      state.projectOf(projectId)?.content?.defaultView ?? const ProjectView(),
    ),
    grouping: (state) => !calendar(state),
    occurrences: calendar,
    // Whose tasks, where people share it (ADR 0052, D9).
    assignees: (state) => state.projectOf(projectId)?.isShared ?? false,
    layout: (context, state, apply) {
      final l10n = AppLocalizations.of(context);
      final view = viewOf(state);
      return [
        LayoutPicker<ProjectLayout>(
          selected: view.layout,
          segments: projectLayouts(
            l10n,
            table:
                context.windowSize.isAtLeastExpanded ||
                view.layout == ProjectLayout.table,
          ),
          onPicked: (layout) => apply(
            (myrmex) => write(myrmex, state, view.copyWith(layout: layout)),
          ),
        ),
        // The Inbox's Calendar as an agenda or three days of hours, as
        // Todoist's Display offers in the Inbox alone (the developer's
        // review, 7 Nov 2026): a project's quick add from the hours would
        // add to the Inbox.
        if (view.layout == ProjectLayout.calendar &&
            (state.projectOf(projectId)?.inbox ?? false))
          ListTile(
            key: calendarLayoutKey,
            leading: const Icon(LucideIcons.columns3),
            title: Text(l10n.layoutTitle),
            subtitle: Text(calendarLayoutText(l10n, view.calendarLayout)),
            onTap: () async {
              if (await pickOne(
                    context,
                    l10n.layoutTitle,
                    CalendarLayout.values,
                    view.calendarLayout,
                    (layout) => calendarLayoutText(l10n, layout),
                  )
                  case final layout? when context.mounted) {
                final now = context.read<MyrmexCubit>().state;
                await apply(
                  (myrmex) => write(
                    myrmex,
                    now,
                    viewOf(now).copyWith(calendarLayout: layout),
                  ),
                );
              }
            },
          ),
        if (view.layout == ProjectLayout.table)
          ListTile(
            leading: const Icon(LucideIcons.columns3),
            title: Text(l10n.tableColumns),
            trailing: Badge(
              smallSize: 8,
              isLabelVisible: !tableIsDefault(view),
              child: const Icon(LucideIcons.chevronRight),
            ),
            onTap: () => showTableColumns(
              context,
              viewOf: viewOf,
              write: (changed) => apply(
                (myrmex) =>
                    write(myrmex, context.read<MyrmexCubit>().state, changed),
              ),
            ),
          ),
      ];
    },
  );
}

/// The key of the Inbox's Calendar's row choosing Agenda or 3-day.
const calendarLayoutKey = ValueKey('display-calendar-layout');

/// [layout]'s name, as Upcoming's Display names its own.
String calendarLayoutText(AppLocalizations l10n, CalendarLayout layout) =>
    switch (layout) {
      CalendarLayout.agenda => l10n.layoutAgenda,
      CalendarLayout.threeDay => l10n.layoutThreeDay,
    };

/// Upcoming's Display (D17, as Todoist's): agenda or 3-day, in the grid
/// what tasks are coloured by, done tasks, future occurrences, sorting
/// (smart: by time, then priority), and the filters by deadline, priority
/// and label; kept in the person's settings.
final upcomingDisplay = DisplayTarget(
  viewOf: (state) => state.settings.upcoming.filters,
  write: _writeUpcoming,
  isDefault: (state) => state.settings.upcoming.isDefault,
  reset: (myrmex, state) => myrmex.settings.write(
    state.settings.copyWith(upcoming: const UpcomingView()),
  ),
  dateFilter: false,
  occurrences: (_) => true,
  assignees: (_) => true,
  assigneesByDefault: AssigneeFilter.meAndUnassigned,
  sortings: const [
    TaskSorting.manual,
    TaskSorting.name,
    TaskSorting.deadline,
    TaskSorting.addedDate,
    TaskSorting.priority,
  ],
  manualText: (l10n) => l10n.sortingSmart,
  layout: (context, state, apply) {
    final l10n = AppLocalizations.of(context);
    final upcoming = state.settings.upcoming;
    Future<void> set(UpcomingView view) => apply(
      (myrmex) =>
          myrmex.settings.write(state.settings.copyWith(upcoming: view)),
    );
    return [
      LayoutPicker<UpcomingLayout>(
        selected: upcoming.layout,
        segments: [
          (UpcomingLayout.agenda, LucideIcons.list, l10n.layoutAgenda),
          (UpcomingLayout.threeDay, LucideIcons.columns3, l10n.layoutThreeDay),
        ],
        onPicked: (layout) => set(upcoming.copyWith(layout: layout)),
      ),
      if (upcoming.layout == UpcomingLayout.threeDay)
        ListTile(
          leading: const Icon(LucideIcons.palette),
          title: Text(l10n.displayColoring),
          subtitle: Text(coloringText(l10n, upcoming.coloring)),
          onTap: () async {
            if (await pickOne(
                  context,
                  l10n.displayColoring,
                  TaskColoring.values,
                  upcoming.coloring,
                  (coloring) => coloringText(l10n, coloring),
                )
                case final coloring?) {
              await set(upcoming.copyWith(coloring: coloring));
            }
          },
        ),
    ];
  },
);

/// Today's Display (ADR 0033, D30, as Todoist's): its layout alone, List
/// or Calendar; kept in the person's settings as Upcoming's.
final todayDisplay = DisplayTarget(
  // Whose tasks it keeps alone of a view's filters (ADR 0052, D9).
  viewOf: (state) => ProjectView(assignees: state.settings.today.assignees),
  write: (myrmex, state, view) => myrmex.settings.write(
    state.settings.copyWith(
      today: TodayView(
        layout: state.settings.today.layout,
        plan: state.settings.today.plan,
        assignees: view.assignees,
      ),
    ),
  ),
  isDefault: (state) => state.settings.today.isDefault,
  reset: (myrmex, state) => myrmex.settings.write(
    state.settings.copyWith(
      today: TodayView(plan: state.settings.today.plan),
    ),
  ),
  layoutOnly: true,
  assignees: (_) => true,
  assigneesByDefault: AssigneeFilter.meAndUnassigned,
  layout: (context, state, apply) {
    final l10n = AppLocalizations.of(context);
    final today = state.settings.today;
    return [
      LayoutPicker<TodayLayout>(
        selected: today.layout,
        segments: [
          (TodayLayout.list, LucideIcons.list, l10n.layoutList),
          (TodayLayout.calendar, LucideIcons.calendarDays, l10n.layoutCalendar),
        ],
        onPicked: (layout) => apply(
          (myrmex) => myrmex.settings.write(
            state.settings.copyWith(today: today.copyWith(layout: layout)),
          ),
        ),
      ),
    ];
  },
);

Future<void> _writeUpcoming(
  MyrmexPerson myrmex,
  MyrmexState state,
  ProjectView view,
) => myrmex.settings.write(
  state.settings.copyWith(
    upcoming: state.settings.upcoming.copyWith(filters: view),
  ),
);

/// The button opening [target]'s Display (ADR 0033, D17), a dot on it
/// while anything differs from how it shows at first.
class const DisplayButton({required final DisplayTarget target, super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final changed = context.select<MyrmexCubit, bool>(
      (cubit) => !target.isDefault(cubit.state),
    );
    return IconButton(
      tooltip: AppLocalizations.of(context).display,
      icon: Badge(
        smallSize: 8,
        isLabelVisible: changed,
        child: const Icon(LucideIcons.squareMenu),
      ),
      onPressed: () => showDisplaySheet(context, target),
    );
  }
}

/// [target]'s Display (D17, as Todoist's): its layout, done tasks shown or
/// not, how it groups and sorts, and what it filters by date, deadline,
/// priority and label; each change written at once, synced to every
/// device, Reset all putting it back as at first.
Future<void> showDisplaySheet(BuildContext context, DisplayTarget target) =>
    showAdaptiveSheet<void>(
      context,
      builder: (context) => _DisplaySheet(target: target),
    );

class const _DisplaySheet({required final DisplayTarget target})
    extends StatelessWidget {
  /// Runs [change] with the person's data, saying so where this device
  /// can't seal.
  Future<void> _apply(
    BuildContext context,
    Future<void> Function(MyrmexPerson myrmex) change,
  ) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final myrmex = PersonScope.of<MyrmexPerson>(context);
    try {
      await change(myrmex);
    } on KeysMissing {
      messenger.showSnackBar(SnackBar(content: Text(l10n.keysMissing)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final state = context.watch<MyrmexCubit>().state;
    final view = target.viewOf(state);
    Future<void> set(ProjectView view) =>
        _apply(context, (myrmex) => target.write(myrmex, state, view));
    Future<void> apply(Future<void> Function(MyrmexPerson myrmex) change) =>
        _apply(context, change);
    String sortingName(TaskSorting sorting) =>
        sorting == TaskSorting.manual && target.manualText != null
        ? target.manualText!(l10n)
        : sortingText(l10n, sorting);
    final labels = {
      for (final label in state.labels)
        if (label.content case final content?) label.id: content.name,
    };
    Widget heading(String text) => Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
      child: Text(
        text,
        style: theme.textTheme.titleSmall,
      ),
    );
    Widget choice(
      IconData icon,
      String title,
      String value,
      Future<void> Function() onTap,
    ) => ListTile(
      leading: Icon(icon),
      title: Text(title),
      subtitle: Text(value),
      onTap: onTap,
    );
    // Whose tasks it keeps (ADR 0052, D9).
    final assignees = target.assignees(state)
        ? choice(
            LucideIcons.userCheck,
            l10n.displayAssignee,
            assigneeFilterText(
              l10n,
              view.assignees ?? target.assigneesByDefault,
            ),
            () async {
              if (await pickOne(
                    context,
                    l10n.displayAssignee,
                    AssigneeFilter.values,
                    view.assignees ?? target.assigneesByDefault,
                    (filter) => assigneeFilterText(l10n, filter),
                  )
                  case final filter?) {
                await set(view.copyWith(assignees: filter));
              }
            },
          )
        : null;
    return SheetScaffold(
      title: l10n.display,
      body: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          heading(l10n.layoutTitle),
          RoundedGroup(children: target.layout(context, state, apply)),
          if (target.layoutOnly && assignees != null) ...[
            heading(l10n.displayFilter),
            RoundedGroup(children: [assignees]),
          ],
          if (!target.layoutOnly) ...[
            RoundedGroup(
              children: [
                SwitchListTile(
                  secondary: const Icon(LucideIcons.circleCheck),
                  title: Text(l10n.displayCompleted),
                  value: view.completed,
                  onChanged: (on) => set(view.copyWith(completed: on)),
                ),
                if (target.occurrences(state))
                  SwitchListTile(
                    secondary: const Icon(LucideIcons.repeat),
                    title: Text(l10n.displayOccurrences),
                    value: view.occurrences,
                    onChanged: (on) => set(view.copyWith(occurrences: on)),
                  ),
              ],
            ),
            heading(l10n.displaySort),
            RoundedGroup(
              children: [
                if (target.grouping(state))
                  choice(
                    LucideIcons.group,
                    l10n.displayGrouping,
                    groupingText(l10n, view.grouping),
                    () async {
                      if (await pickOne(
                            context,
                            l10n.displayGrouping,
                            TaskGrouping.values,
                            view.grouping,
                            (grouping) => groupingText(l10n, grouping),
                          )
                          case final grouping?) {
                        await set(view.copyWith(grouping: grouping));
                      }
                    },
                  ),
                choice(
                  LucideIcons.arrowUpDown,
                  l10n.displaySorting,
                  sortingName(view.sorting),
                  () async {
                    if (await pickOne(
                          context,
                          l10n.displaySorting,
                          target.sortings,
                          view.sorting,
                          sortingName,
                        )
                        case final sorting?) {
                      await set(view.copyWith(sorting: sorting));
                    }
                  },
                ),
              ],
            ),
            heading(l10n.displayFilter),
            RoundedGroup(
              children: [
                ?assignees,
                if (target.dateFilter)
                  choice(
                    LucideIcons.calendar,
                    l10n.dateTitle,
                    rangeText(l10n, view.date),
                    () async {
                      if (await pickOne(
                            context,
                            l10n.dateTitle,
                            DayRange.values,
                            view.date,
                            (range) => rangeText(l10n, range),
                          )
                          case final range?) {
                        await set(view.copyWith(date: range));
                      }
                    },
                  ),
                choice(
                  LucideIcons.target,
                  l10n.displayDeadline,
                  rangeText(l10n, view.deadline, deadline: true),
                  () async {
                    if (await pickOne(
                          context,
                          l10n.displayDeadline,
                          DayRange.values,
                          view.deadline,
                          (range) => rangeText(l10n, range, deadline: true),
                        )
                        case final range?) {
                      await set(view.copyWith(deadline: range));
                    }
                  },
                ),
                if (target.dateFilter)
                  choice(
                    LucideIcons.clock,
                    l10n.taskColumnCreated,
                    rangeText(l10n, view.created),
                    () async {
                      if (await pickOne(
                            context,
                            l10n.taskColumnCreated,
                            DayRange.values,
                            view.created,
                            (range) => rangeText(l10n, range),
                          )
                          case final range?) {
                        await set(view.copyWith(created: range));
                      }
                    },
                  ),
                choice(
                  LucideIcons.flag,
                  l10n.priorityTitle,
                  view.priorities.isEmpty
                      ? l10n.displayAll
                      : [
                          for (final priority in Priority.values)
                            if (view.priorities.contains(priority))
                              priorityText(l10n, priority),
                        ].join(', '),
                  () async {
                    if (await pickPriorities(context, view.priorities)
                        case final picked?) {
                      await set(view.copyWith(priorities: picked));
                    }
                  },
                ),
                choice(
                  LucideIcons.tag,
                  l10n.displayLabel,
                  view.labelIds.isEmpty
                      ? l10n.displayAny
                      : [
                          for (final id in view.labelIds) ?labels[id],
                        ].join(', '),
                  () async {
                    if (await pickLabels(context, [...view.labelIds])
                        case final picked?) {
                      await set(view.copyWith(labelIds: {...picked}));
                    }
                  },
                ),
              ],
            ),
          ],
        ],
      ),
      footer: Row(
        children: [
          TextButton(
            onPressed: target.isDefault(state)
                ? null
                : () => apply((myrmex) => target.reset(myrmex, state)),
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
  }
}

/// A Display's layouts side by side, as Todoist's (the developer's review,
/// 3 Nov 2026): each a phone's outline with its layout's picture in it,
/// its name below on one line, and a radio button marking the one in use;
/// the picture, the name or the button picks it.
/// A project's layouts as a [LayoutPicker] offers them: List, Board,
/// Calendar, and with [table] Table (D36), which a phone has no room for,
/// each with its picture.
List<(ProjectLayout, IconData, String)> projectLayouts(
  AppLocalizations l10n, {
  required bool table,
}) => [
  (ProjectLayout.list, LucideIcons.list, l10n.layoutList),
  (ProjectLayout.board, LucideIcons.squareKanban, l10n.layoutBoard),
  (ProjectLayout.calendar, LucideIcons.calendarDays, l10n.layoutCalendar),
  if (table) (ProjectLayout.table, LucideIcons.table, l10n.layoutTable),
];

/// Layouts side by side, as Todoist's (D22): each a phone's outline with its
/// picture, its name below, a radio button marking the [selected] one.
class const LayoutPicker<T>({
  required final T selected,
  required final List<(T, IconData, String)> segments,
  required final ValueChanged<T> onPicked,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return RadioGroup<T>(
      groupValue: selected,
      onChanged: (picked) {
        if (picked != null) {
          onPicked(picked);
        }
      },
      child: Row(
        children: [
          for (final (value, icon, label) in segments)
            Expanded(
              child: Builder(
                builder: (context) {
                  final on = value == selected;
                  final color = on ? scheme.primary : scheme.onSurfaceVariant;
                  return InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () => onPicked(value),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      child: Column(
                        children: [
                          // A phone's outline, its layout's picture in it.
                          Container(
                            width: 44,
                            height: 72,
                            decoration: BoxDecoration(
                              color: on
                                  ? scheme.primary.withValues(alpha: 0.12)
                                  : null,
                              border: Border.all(color: color, width: 2),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Icon(icon, color: color, size: 24),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            label,
                            maxLines: 1,
                            softWrap: false,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.labelLarge?.copyWith(
                              color: color,
                            ),
                          ),
                          Radio<T>(value: value),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }
}

/// [children] in a box rounded at its ends, as Todoist's Display groups
/// its rows (the developer's review, 3 Nov 2026), and a project's editor
/// its own (D28).
class const RoundedGroup({required final List<Widget> children, super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
    child: Material(
      color: Theme.of(context).colorScheme.surfaceContainer,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      ),
    ),
  );
}

/// Asks for one of [values], [current] ticked.
Future<T?> pickOne<T>(
  BuildContext context,
  String title,
  List<T> values,
  T current,
  String Function(T value) text,
) => showDialog<T>(
  context: context,
  builder: (context) => SimpleDialog(
    title: Text(title),
    children: [
      for (final value in values)
        ListTile(
          title: Text(text(value)),
          trailing: value == current ? const Icon(LucideIcons.check) : null,
          onTap: () => Navigator.of(context).pop(value),
        ),
    ],
  ),
);

/// Asks for the priorities kept, [current] ticked; none ticked keeps all.
Future<Set<Priority>?> pickPriorities(
  BuildContext context,
  Set<Priority> current,
) {
  final l10n = AppLocalizations.of(context);
  var picked = {...current};
  return showDialog<Set<Priority>>(
    context: context,
    builder: (context) => StatefulBuilder(
      builder: (context, setState) => AlertDialog(
        title: Text(l10n.priorityTitle),
        contentPadding: const EdgeInsets.symmetric(vertical: 8),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final priority in Priority.values)
              CheckboxListTile(
                secondary: Icon(
                  LucideIcons.flag,
                  color: priorityColor(context, priority),
                ),
                title: Text(priorityText(l10n, priority)),
                value: picked.contains(priority),
                onChanged: (on) => setState(() {
                  picked = {...picked};
                  if (on ?? false) {
                    picked.add(priority);
                  } else {
                    picked.remove(priority);
                  }
                }),
              ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(l10n.displayCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(picked),
            child: Text(l10n.displaySave),
          ),
        ],
      ),
    ),
  );
}

/// [grouping]'s name.
String groupingText(AppLocalizations l10n, TaskGrouping grouping) =>
    switch (grouping) {
      TaskGrouping.none => l10n.groupingNone,
      TaskGrouping.date => l10n.groupingDate,
      TaskGrouping.deadline => l10n.groupingDeadline,
      TaskGrouping.addedDate => l10n.groupingAdded,
      TaskGrouping.priority => l10n.groupingPriority,
      TaskGrouping.label => l10n.groupingLabel,
    };

/// [sorting]'s name.
String sortingText(AppLocalizations l10n, TaskSorting sorting) =>
    switch (sorting) {
      TaskSorting.manual => l10n.sortingManual,
      TaskSorting.name => l10n.sortingName,
      TaskSorting.date => l10n.sortingDate,
      TaskSorting.deadline => l10n.sortingDeadline,
      TaskSorting.addedDate => l10n.sortingAdded,
      TaskSorting.priority => l10n.sortingPriority,
    };

/// [coloring]'s name.
String coloringText(AppLocalizations l10n, TaskColoring coloring) =>
    switch (coloring) {
      TaskColoring.priority => l10n.priorityTitle,
      TaskColoring.label => l10n.displayLabel,
      TaskColoring.project => l10n.coloringProject,
    };

/// [range]'s name, for a filter by date or, where [deadline], by deadline.
String rangeText(
  AppLocalizations l10n,
  DayRange range, {
  bool deadline = false,
}) => switch (range) {
  DayRange.all => l10n.displayAll,
  DayRange.today => l10n.rangeToday,
  DayRange.thisWeek => l10n.rangeThisWeek,
  DayRange.next7Days => l10n.rangeNext7,
  DayRange.thisMonth => l10n.rangeThisMonth,
  DayRange.next30Days => l10n.rangeNext30,
  DayRange.none => deadline ? l10n.rangeNoDeadline : l10n.rangeNoDate,
};

/// [filter]'s name, as the Display offers it (ADR 0052, D9).
String assigneeFilterText(AppLocalizations l10n, AssigneeFilter filter) =>
    switch (filter) {
      AssigneeFilter.me => l10n.assigneeMe,
      AssigneeFilter.meAndUnassigned => l10n.assigneeMeAndUnassigned,
      AssigneeFilter.others => l10n.assigneeOthers,
      AssigneeFilter.everyone => l10n.assigneeEveryone,
    };
