import 'dart:async';
import 'dart:math';

import 'package:clock/clock.dart';
import 'package:halkyone_myrmex_flutter/l10n/app_localizations.dart';
import 'package:halkyone_myrmex_flutter/src/feature/calendar/bloc/calendar_cubit.dart';
import 'package:halkyone_myrmex_flutter/src/feature/calendar/widget/event_tile.dart';
import 'package:halkyone_myrmex_flutter/src/feature/project/model/project_calendar.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/model/task.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/widget/quick_add_sheet.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/widget/task_drag.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/widget/task_tile.dart';
import 'package:halkyone_myrmex_flutter/src/tabs/today_tab.dart';
import 'package:halkyone_myrmex_flutter/src/tabs/week_strip.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// How many days an agenda lists at least, from today on.
const upcomingDays = 28;

/// The days from today on as Upcoming and a project's Calendar show them
/// (ADR 0033, D8, D17): the week strip on top ([WeekStrip], [trailing] at
/// the end of its month's row), and below it what is overdue, then every
/// day with its rows, a day without any kept but muted, and on each a
/// button adding a task for that day, in [projectId] where given. A day
/// picked in the strip scrolls the agenda to it (which reaches as far as
/// the day picked, four weeks at least, [calendarFor] working out that
/// many days); scrolling the agenda moves the strip along, [onSelected]
/// told. Rows are dragged onto another day (D16); a later time of a
/// repeating task (D17) is not.
class const DayAgenda({
  required final ProjectCalendar Function(int days) calendarFor,
  final String? projectId,
  final bool showProject = false,
  final Widget? trailing,
  final ValueChanged<Day>? onSelected,
  super.key,
}) extends StatefulWidget {
  @override
  State<DayAgenda> createState() => _DayAgendaState();
}

class _DayAgendaState() extends State<DayAgenda> {
  final _scroll = ScrollController();
  final _headings = <Day, GlobalKey>{};
  Day? _selected;

  /// Whether the agenda moves because a day was picked: then the strip
  /// doesn't follow the scrolling.
  bool _jumping = false;

  GlobalKey _keyOf(Day day) => _headings.putIfAbsent(day, GlobalKey.new);

  void _setSelected(Day day) {
    setState(() => _selected = day);
    widget.onSelected?.call(day);
  }

  Future<void> _select(Day day) async {
    _setSelected(day);
    _jumping = true;
    // Once the agenda reaches the day.
    await WidgetsBinding.instance.endOfFrame;
    final heading = _headings[day]?.currentContext;
    if (heading != null && heading.mounted) {
      await Scrollable.ensureVisible(
        heading,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    }
    _jumping = false;
  }

  /// The day whose heading is the last at or above the agenda's top.
  void _follow(Day today) {
    if (_jumping) {
      return;
    }
    final viewport = _scroll.position.context.storageContext.findRenderObject();
    if (viewport is! RenderBox) {
      return;
    }
    final top = viewport.localToGlobal(Offset.zero).dy;
    Day? atTop;
    final days = _headings.keys.where((day) => !(day < today)).toList()..sort();
    for (final day in days) {
      final box = _headings[day]?.currentContext?.findRenderObject();
      if (box is! RenderBox || !box.attached) {
        continue;
      }
      if (box.localToGlobal(Offset.zero).dy <= top + 8) {
        atTop = day;
      } else {
        break;
      }
    }
    final day = atTop ?? today;
    if (day != (_selected ?? today)) {
      _setSelected(day);
    }
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final today = Day.of(clock.now());
    final selected = switch (_selected) {
      final day? when !(day < today) => day,
      _ => today,
    };
    final firstWeekday = firstWeekdayOf(context);
    final reach = max(
      upcomingDays,
      today.daysUntil(WeekStrip.weekOf(selected, firstWeekday).plus(6)) + 1,
    );
    final (:overdue, :days, :busy) = widget.calendarFor(reach);
    // The calendars' events beside the tasks (D39): a project's own alone
    // in its Calendar.
    final events = days.isEmpty
        ? const <List<FeedEvent>>[]
        : eventsFrom(
            context,
            days.first.$1,
            days.first.$1.daysUntil(days.last.$1) + 1,
            projectId: widget.projectId,
          );
    List<FeedEvent> eventsOf(Day day) => switch (days.first.$1.daysUntil(
      day,
    )) {
      final at when at >= 0 && at < events.length => events[at],
      _ => const [],
    };
    final busyDays = {
      ...busy,
      for (final (day, _) in days)
        if (eventsOf(day).isNotEmpty) day,
    };
    Widget row(CalendarEntry entry, TaskRowPosition position) =>
        entry.occurrence
        ? TaskTile(
            task: entry.task,
            showProject: widget.showProject,
            later: true,
            position: position,
          )
        : DraggableTask(
            task: entry.task,
            child: TaskTile(
              task: entry.task,
              showProject: widget.showProject,
              position: position,
            ),
          );
    return Column(
      children: [
        WeekStrip(
          selected: selected,
          today: today,
          busy: busyDays,
          trailing: widget.trailing,
          onSelect: (day) => unawaited(_select(day)),
        ),
        const Divider(height: 1),
        Expanded(
          child: NotificationListener<ScrollUpdateNotification>(
            onNotification: (_) {
              _follow(today);
              return false;
            },
            // Every day built, so that a day picked can be scrolled to: a
            // few weeks of tasks, not thousands.
            child: SingleChildScrollView(
              controller: _scroll,
              physics: const AlwaysScrollableScrollPhysics(),
              padding: EdgeInsets.only(
                bottom: 88 + FlushNavigationBar.coverOf(context),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (overdue.isNotEmpty) ...[
                    DayHeading(
                      title: l10n.overdue,
                      action: TextButton(
                        onPressed: () => reschedule(context, overdue),
                        child: Text(l10n.reschedule),
                      ),
                    ),
                    ...taskGroup([
                      for (final task in overdue)
                        (position) =>
                            row((task: task, occurrence: false), position),
                    ]),
                  ],
                  // The add button dropped on a day adds a task for it, a
                  // row held and dropped there moves to it (D16).
                  for (final (day, entries) in days)
                    DayDropArea(
                      key: _keyOf(day),
                      day: day,
                      projectId: widget.projectId,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          DayHeading(
                            title: dayHeading(context, day, today),
                            day: day,
                            quiet: entries.isEmpty && eventsOf(day).isEmpty,
                            action: IconButton(
                              tooltip: l10n.taskAddOn(
                                dayHeading(context, day, today),
                              ),
                              icon: const Icon(LucideIcons.plus),
                              onPressed: () => showQuickAdd(
                                context,
                                projectId: widget.projectId,
                                day: day,
                              ),
                            ),
                          ),
                          ...taskGroup([
                            for (final event in eventsOf(day))
                              (position) => EventTile(
                                entry: event,
                                day: day,
                                position: position,
                              ),
                          ]),
                          if (eventsOf(day).isNotEmpty && entries.isNotEmpty)
                            const SizedBox(height: 8),
                          ...taskGroup([
                            for (final entry in entries)
                              (position) => row(entry, position),
                          ]),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
