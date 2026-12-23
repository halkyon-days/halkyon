import 'package:clock/clock.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_myrmex_flutter/l10n/app_localizations.dart';
import 'package:halkyone_myrmex_flutter/src/app/myrmex_dependencies.dart';
import 'package:halkyone_myrmex_flutter/src/feature/calendar/widget/event_tile.dart';
import 'package:halkyone_myrmex_flutter/src/feature/project/model/project_calendar.dart';
import 'package:halkyone_myrmex_flutter/src/feature/project/widget/display_sheet.dart';
import 'package:halkyone_myrmex_flutter/src/feature/report/widget/reporting_screen.dart';
import 'package:halkyone_myrmex_flutter/src/feature/settings/model/myrmex_settings.dart';
import 'package:halkyone_myrmex_flutter/src/feature/sharing/myrmex_sharing.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/bloc/myrmex_cubit.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/model/task.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/model/task_views.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/widget/date_picker.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/widget/quick_add_sheet.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/widget/task_drag.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/widget/task_refresh.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/widget/task_tile.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/widget/task_writes.dart';
import 'package:halkyone_myrmex_flutter/src/feature/weather/widget/weather_widgets.dart';
import 'package:halkyone_myrmex_flutter/src/tabs/hour_grid.dart';
import 'package:halkyone_myrmex_flutter/src/tabs/plan_host.dart';
import 'package:halkyone_myrmex_flutter/src/tabs/tab_screen.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// Today (ADR 0033, D2, D8), where the app opens, laid out as its Display
/// sets (D30, kept in the person's settings). As a list, at most two
/// groups, as Todoist's (the developer's review, 3 Nov 2026): what is
/// overdue, folding under its heading, with Reschedule moving all of it to
/// a day at once, then today's, headed by the day alone; each with its
/// project. As a calendar, today's hours ([HourGrid], one day) and the Plan
/// ([PlanHost]). A
/// button adds a task for today.
class const TodayTab({super.key}) extends StatefulWidget {
  /// The key of the app bar's Plan button (D30).
  static const planKey = ValueKey('today-plan');

  /// The key of the phone's Plan over the day's foot (D30).
  static const planSheetKey = ValueKey('today-plan-sheet');

  @override
  State<TodayTab> createState() => _TodayTabState();
}

class _TodayTabState() extends State<TodayTab> with PlanHost<TodayTab> {
  /// Whether what is overdue is folded away.
  bool _overdueFolded = false;

  @override
  Key get planButtonKey => TodayTab.planKey;

  @override
  Key get planSheetKey => TodayTab.planSheetKey;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final state = context.watch<MyrmexCubit>().state;
    final today = Day.of(clock.now());
    final view = state.settings.today;
    // Whose, as its Display chose (ADR 0052, D9).
    final (:overdue, :due) = todayOf(
      assignedFor(context, state, state.tasks, view.assignees),
      today,
    );
    // Overdue and today's counted together, as Todoist's (the developer's
    // review, 4 Nov 2026).
    final count = overdue.length + due.length;
    final calendar = view.layout == TodayLayout.calendar;
    return TabScreen(
      title: l10n.shellTabToday,
      subtitle: state.loaded && count > 0 ? l10n.todayCount(count) : null,
      leadingActions: [if (calendar) planButton(context, state, today)],
      actions: [
        DisplayButton(target: todayDisplay),
        SelectTasksMenu(
          completed: completedIn(state.tasks, from: today, until: today),
        ),
      ],
      floatingActionButton: calendar && planSheetOpen
          ? null
          : AddTaskButton(
              draggable: !calendar,
              onPressed: () => showQuickAdd(context, day: today),
            ),
      body: Column(
        children: [
          const GoalReachedCard(),
          Expanded(
            child: !state.loaded
                ? const Center(child: AppLoadingIndicator())
                : calendar
                ? _calendar(context, today, due, view)
                : _list(context, today, overdue, due),
          ),
        ],
      ),
    );
  }

  /// Today's hours beside or under the Plan (D30).
  Widget _calendar(
    BuildContext context,
    Day today,
    List<OpenTask> due,
    TodayView view,
  ) {
    ProjectCalendar calendarFor(int _) => (
      overdue: const [],
      days: [
        (today, [for (final task in due) (task: task, occurrence: false)]),
      ],
      busy: const {},
    );
    return plannedCalendar(
      context,
      shown: view.plan,
      grid: (key, foot) => HourGrid(
        key: key,
        days: 1,
        foot: foot,
        coloring: TaskColoring.priority,
        // The hour before now at the top, as the day's rest is to plan.
        firstHour: clock.now().hour - 1,
        calendarFor: calendarFor,
      ),
    );
  }

  /// What is overdue, then today's, as a list.
  Widget _list(
    BuildContext context,
    Day today,
    List<OpenTask> overdue,
    List<OpenTask> due,
  ) {
    final l10n = AppLocalizations.of(context);
    // Today's events of the calendars linked to projects (D39).
    final events = eventsOn(context, today);
    // The add button dropped on the list adds a task for today (D16).
    return NewTaskDropArea(
      onDrop: () => showQuickAdd(context, day: today),
      child: overdue.isEmpty && due.isEmpty && events.isEmpty
          ? TaskRefresh(
              fill: true,
              child: EmptyListMessage(
                icon: LucideIcons.calendarCheck,
                title: l10n.todayEmptyTitle,
                hint: l10n.todayEmptyHint,
              ),
            )
          : TaskRefresh(
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: EdgeInsets.only(
                  bottom: 88 + FlushNavigationBar.coverOf(context),
                ),
                children: [
                  if (overdue.isNotEmpty) ...[
                    DayHeading(
                      title: l10n.overdue,
                      action: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          TextButton(
                            onPressed: () => reschedule(context, overdue),
                            child: Text(l10n.reschedule),
                          ),
                          IconButton(
                            tooltip: _overdueFolded
                                ? l10n.overdueShow
                                : l10n.overdueHide,
                            icon: Icon(
                              _overdueFolded
                                  ? LucideIcons.chevronDown
                                  : LucideIcons.chevronUp,
                            ),
                            onPressed: () => setState(
                              () => _overdueFolded = !_overdueFolded,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (!_overdueFolded)
                      ...taskGroup([
                        for (final task in overdue)
                          (position) => TaskTile(
                            task: task,
                            showProject: true,
                            position: position,
                          ),
                      ]),
                  ],
                  DayHeading(title: dayTitle(context, today), day: today),
                  ...taskGroup([
                    for (final event in events)
                      (position) => EventTile(
                        entry: event,
                        day: today,
                        position: position,
                      ),
                  ]),
                  if (events.isNotEmpty && due.isNotEmpty)
                    const SizedBox(height: 8),
                  ...taskGroup([
                    for (final task in due)
                      (position) => TaskTile(
                        task: task,
                        showProject: true,
                        position: position,
                      ),
                  ]),
                ],
              ),
            ),
    );
  }
}

/// A day's heading in Today's and Upcoming's lists, muted where
/// [quiet] (a day without tasks), with an [action] at its end.
///
/// Where [day] is given, its forecast stands before the action (D40).
class const DayHeading({
  required final String title,
  final Day? day,
  final Widget? action,
  final bool quiet = false,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 8, 4),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: theme.textTheme.titleSmall?.copyWith(
                color: quiet ? theme.colorScheme.onSurfaceVariant : null,
              ),
            ),
          ),
          if (day case final day?) DayWeatherBadge(day),
          ?action,
        ],
      ),
    );
  }
}

/// [day] as a heading names it, as Todoist's ("Tuesday, 3 Nov"; the
/// developer's review, 3 Nov 2026): its weekday, day and short month.
String dayTitle(BuildContext context, Day day) => DateFormat(
  AppLocalizations.of(context).dayHeadingPattern,
  Localizations.localeOf(context).toString(),
).format(day.toDate());

/// [day]'s heading, seen on [today]: [dayTitle], and Today or Tomorrow
/// where it is.
String dayHeading(BuildContext context, Day day, Day today) {
  final l10n = AppLocalizations.of(context);
  final date = dayTitle(context, day);
  return switch (today.daysUntil(day)) {
    0 => l10n.dayHeadingNamed(date, l10n.dayToday),
    1 => l10n.dayHeadingNamed(date, l10n.dayTomorrow),
    _ => date,
  };
}

/// Moves [tasks] to the day the person picks, each keeping its time.
Future<void> reschedule(BuildContext context, List<OpenTask> tasks) async {
  final myrmex = PersonScope.of<MyrmexPerson>(context);
  if (await pickTaskDate(context) case (date: final date?)) {
    final contents = {
      for (final task in tasks)
        task.id: task.content.copyWith(
          date: () => TaskDate(
            date.day,
            time: date.time ?? task.content.date?.time,
            duration: task.content.date?.duration,
            repeat: task.content.date?.repeat,
          ),
        ),
    };
    if (context.mounted) {
      await writeTasks(
        context,
        change: (all) => withChanges(all, contents),
        write: () => myrmex.tasks.updateAll(contents),
      );
    }
  }
}
