import 'package:clock/clock.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_myrmex_flutter/l10n/app_localizations.dart';
import 'package:halkyone_myrmex_flutter/src/feature/project/model/project_calendar.dart';
import 'package:halkyone_myrmex_flutter/src/feature/project/model/project_view.dart';
import 'package:halkyone_myrmex_flutter/src/feature/project/widget/display_sheet.dart';
import 'package:halkyone_myrmex_flutter/src/feature/settings/model/myrmex_settings.dart';
import 'package:halkyone_myrmex_flutter/src/feature/sharing/myrmex_sharing.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/bloc/myrmex_cubit.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/model/task.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/model/task_views.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/widget/quick_add_sheet.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/widget/task_drag.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/widget/task_refresh.dart';
import 'package:halkyone_myrmex_flutter/src/tabs/day_agenda.dart';
import 'package:halkyone_myrmex_flutter/src/tabs/hour_grid.dart';
import 'package:halkyone_myrmex_flutter/src/tabs/plan_host.dart';
import 'package:halkyone_myrmex_flutter/src/tabs/tab_screen.dart';
import 'package:halkyone_myrmex_flutter/src/tabs/week_strip.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Upcoming (ADR 0033, D2, D8): every task of the person's from today on
/// that its Display keeps (D17, in their settings), as an agenda
/// ([DayAgenda], its project at the end of each row) or three days side by
/// side ([HourGrid]), with the Plan ([PlanHost], D34); the add button adds a
/// task for the day picked.
class const UpcomingTab({super.key}) extends StatefulWidget {
  /// The key of the app bar's Plan button (D34).
  static const planKey = ValueKey('upcoming-plan');

  /// The key of the phone's Plan over the hours' foot (D34).
  static const planSheetKey = ValueKey('upcoming-plan-sheet');

  @override
  State<UpcomingTab> createState() => _UpcomingTabState();
}

class _UpcomingTabState()
    extends State<UpcomingTab>
    with PlanHost<UpcomingTab> {
  Day? _selected;

  @override
  Key get planButtonKey => UpcomingTab.planKey;

  @override
  Key get planSheetKey => UpcomingTab.planSheetKey;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final state = context.watch<MyrmexCubit>().state;
    final upcoming = state.settings.upcoming;
    final view = upcoming.filters;
    final today = Day.of(clock.now());
    final weekStart = WeekStrip.weekOf(
      today,
      firstWeekdayOf(context),
    );
    final whose = whoseOf(context, state);
    final kept = [
      for (final task in state.tasks)
        if ((view.completed || !task.content.completed) &&
            view.shows(
              task.content,
              id: task.id,
              today: today,
              weekStart: weekStart,
              // The person's and nobody's at first (ADR 0052, D9).
              whose: whose,
              assigneesByDefault: AssigneeFilter.meAndUnassigned,
            ))
          task,
    ];
    ProjectCalendar calendarFor(int days) => calendarOf(
      kept,
      Day.of(clock.now()),
      days: days,
      occurrences: view.occurrences,
      order: view.sorting == TaskSorting.manual ? byTime : view.compare,
    );
    void select(Day day) => setState(() => _selected = day);
    return TabScreen(
      title: l10n.shellTabUpcoming,
      leadingActions: [
        if (upcoming.layout == UpcomingLayout.threeDay)
          planButton(context, state, today),
      ],
      actions: [
        DisplayButton(target: upcomingDisplay),
        SelectTasksMenu(completed: completedIn(state.tasks, from: today)),
      ],
      floatingActionButton: planSheetOpen
          ? null
          : AddTaskButton(
              draggable: upcoming.layout != UpcomingLayout.threeDay,
              onPressed: () => showQuickAdd(
                context,
                day: switch (_selected) {
                  final day? when !(day < Day.of(clock.now())) => day,
                  _ => Day.of(clock.now()),
                },
              ),
            ),
      body: !state.loaded
          ? const Center(child: AppLoadingIndicator())
          : switch (upcoming.layout) {
              UpcomingLayout.agenda => TaskRefresh(
                child: DayAgenda(
                  showProject: true,
                  onSelected: select,
                  calendarFor: calendarFor,
                ),
              ),
              UpcomingLayout.threeDay => plannedCalendar(
                context,
                shown: state.settings.today.plan,
                grid: (key, foot) => HourGrid(
                  key: key,
                  foot: foot,
                  coloring: upcoming.coloring,
                  onStart: select,
                  calendarFor: calendarFor,
                ),
              ),
            },
    );
  }
}
