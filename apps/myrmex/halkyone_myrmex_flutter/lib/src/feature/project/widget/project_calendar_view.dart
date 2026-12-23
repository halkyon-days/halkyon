import 'package:clock/clock.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_myrmex_flutter/l10n/app_localizations.dart';
import 'package:halkyone_myrmex_flutter/src/feature/project/model/project_calendar.dart';
import 'package:halkyone_myrmex_flutter/src/feature/project/model/project_view.dart';
import 'package:halkyone_myrmex_flutter/src/feature/project/widget/month_grid.dart';
import 'package:halkyone_myrmex_flutter/src/feature/settings/model/myrmex_settings.dart';
import 'package:halkyone_myrmex_flutter/src/feature/sharing/myrmex_sharing.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/bloc/myrmex_cubit.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/model/task.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/model/task_views.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/widget/task_tile.dart';
import 'package:halkyone_myrmex_flutter/src/tabs/day_agenda.dart';
import 'package:halkyone_myrmex_flutter/src/tabs/hour_grid.dart';
import 'package:halkyone_myrmex_flutter/src/tabs/week_strip.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// A project's tasks as a Calendar (ADR 0033, D17, as Todoist's): Upcoming's
/// week strip and agenda ([DayAgenda]) over the tasks of [projectId] its
/// Display keeps, sub-tasks too, a day's in its sorting (by time where it
/// sorts by hand); where it asks, repeating tasks also on their later days.
/// *No date* beside the month opens the tasks without one. From
/// [ProjectCalendarView.monthWidth] on, a month instead ([MonthGrid]). The
/// Inbox's, where its Display asks, three days of hours ([HourGrid]).
class const ProjectCalendarView({
  required final String projectId,
  required final ProjectView view,
  super.key,
}) extends StatelessWidget {
  /// How wide the Calendar is at least to show a month: seven days of a
  /// little over a hundred pixels each, a desktop's window with its rail.
  static const monthWidth = 720.0;

  /// The key of the button opening the tasks without a date.
  static const noDateKey = ValueKey('calendar-no-date');

  /// The project's tasks the Display keeps, done ones where it shows them.
  static List<OpenTask> keptOf(
    BuildContext context,
    MyrmexState state,
    String projectId,
    ProjectView view,
  ) {
    final today = Day.of(clock.now());
    final weekStart = WeekStrip.weekOf(
      today,
      firstWeekdayOf(context),
    );
    final whose = whoseOf(context, state);
    return [
      for (final task in state.tasks)
        if (task.content.projectId == projectId &&
            (view.completed || !task.content.completed) &&
            view.shows(
              task.content,
              id: task.id,
              today: today,
              weekStart: weekStart,
              whose: whose,
            ))
          task,
    ];
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final state = context.watch<MyrmexCubit>().state;
    final kept = keptOf(context, state, projectId, view);
    final noDate = TextButton(
      key: noDateKey,
      onPressed: () => _showNoDate(context, projectId, view),
      child: Text(l10n.calendarNoDate),
    );
    final order = view.sorting == TaskSorting.manual ? byTime : view.compare;
    ProjectCalendar calendarFor(int days) => calendarOf(
      kept,
      Day.of(clock.now()),
      days: days,
      occurrences: view.occurrences,
      order: order,
    );
    // The Inbox's three days of hours, as Upcoming's (the developer's
    // review, 7 Nov 2026), whatever the width.
    if (view.calendarLayout == CalendarLayout.threeDay &&
        (state.projectOf(projectId)?.inbox ?? false)) {
      return HourGrid(
        coloring: TaskColoring.priority,
        calendarFor: calendarFor,
      );
    }
    return LayoutBuilder(
      builder: (context, constraints) => constraints.maxWidth >= monthWidth
          ? MonthGrid(
              projectId: projectId,
              trailing: noDate,
              entriesFor: (from, to) => monthOf(
                kept,
                Day.of(clock.now()),
                from: from,
                to: to,
                occurrences: view.occurrences,
                order: order,
              ),
            )
          : DayAgenda(
              projectId: projectId,
              trailing: noDate,
              calendarFor: calendarFor,
            ),
    );
  }
}

/// The tasks of [projectId] without a date that [view] keeps, in its
/// order, in a sheet; a row swiped left gives one a date (D14).
Future<void> _showNoDate(
  BuildContext context,
  String projectId,
  ProjectView view,
) => showAdaptiveSheet<void>(
  context,
  builder: (context) {
    final l10n = AppLocalizations.of(context);
    final state = context.watch<MyrmexCubit>().state;
    final undated = [
      for (final task in ProjectCalendarView.keptOf(
        context,
        state,
        projectId,
        view,
      ))
        if (task.content.date == null) task,
    ]..sort(view.compare);
    return SheetScaffold(
      title: l10n.calendarNoDate,
      body: undated.isEmpty
          ? Padding(
              padding: const EdgeInsets.all(24),
              child: EmptyListMessage(
                icon: LucideIcons.calendarCheck,
                title: l10n.calendarNoDateEmpty,
                hint: l10n.calendarNoDateHint,
              ),
            )
          : Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final task in undated) TaskTile(task: task),
              ],
            ),
    );
  },
);
