import 'dart:async';

import 'package:clock/clock.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_myrmex_flutter/l10n/app_localizations.dart';
import 'package:halkyone_myrmex_flutter/src/feature/calendar/bloc/calendar_cubit.dart';
import 'package:halkyone_myrmex_flutter/src/feature/calendar/widget/event_tile.dart';
import 'package:halkyone_myrmex_flutter/src/feature/project/model/project_calendar.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/bloc/myrmex_cubit.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/model/task.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/widget/quick_add_sheet.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/widget/task_drag.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/widget/task_sheet.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/widget/task_texts.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/widget/task_tile.dart';
import 'package:halkyone_myrmex_flutter/src/tabs/week_strip.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// How tall a task's line in a day is.
const _lineHeight = 22.0;

/// How tall a day's number is, above its tasks.
const _dayNumberHeight = 26.0;

/// A project's Calendar as a month (ADR 0033, D17, as Todoist's on the
/// desktop), where it is wide enough: the month's weeks from the week's
/// first day ([firstWeekdayOf]), each day with as many of its tasks
/// ([monthOf] over [entriesFor]) as fit and the rest counted, opening all
/// of them in a sheet; the days of the months beside it muted. A task held
/// and dropped on another day moves there ([DayDropArea]), a day's free
/// space tapped adds a task on it in [projectId], a task tapped opens it.
/// [trailing] stands beside the month's name (*No date*).
class const MonthGrid({
  required final String projectId,
  required final Map<Day, List<CalendarEntry>> Function(Day from, Day to)
  entriesFor,
  final Widget? trailing,
  super.key,
}) extends StatefulWidget {
  /// The key of [day]'s cell.
  static Key dayKey(Day day) => ValueKey('month-day-$day');

  /// The key of the line of [taskId] on [day].
  static Key chipKey(String taskId, Day day) =>
      ValueKey('month-task-$taskId-$day');

  /// The key of the line of the calendar's event [uid] on [day] (D39).
  static Key eventKey(String uid, Day day) => ValueKey('month-event-$uid-$day');

  /// The key of the count of [day]'s tasks that don't fit.
  static Key moreKey(Day day) => ValueKey('month-more-$day');

  @override
  State<MonthGrid> createState() => _MonthGridState();
}

class _MonthGridState() extends State<MonthGrid> {
  /// The month shown, as its first day; none: today's.
  Day? _month;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final locale = Localizations.localeOf(context).toString();
    final today = Day.of(clock.now());
    final thisMonth = Day(today.year, today.month, 1);
    final month = _month ?? thisMonth;
    void go(Day day) => setState(() => _month = Day(day.year, day.month, 1));
    final weeks = monthWeeks(month, firstWeekdayOf(context));
    final entries = widget.entriesFor(weeks.first, weeks.last.plus(7));
    // The project's calendar's events beside its tasks (D39).
    final events = eventsFrom(
      context,
      weeks.first,
      weeks.first.daysUntil(weeks.last.plus(7)),
      projectId: widget.projectId,
    );
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Row(
            children: [
              Flexible(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Text(
                    DateFormat.yMMMM(locale).format(month.toDate()),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleMedium,
                  ),
                ),
              ),
              if (month != thisMonth)
                IconButton(
                  tooltip: l10n.weekToday,
                  icon: DayCalendarIcon(day: today.day),
                  color: theme.colorScheme.primary,
                  onPressed: () => go(today),
                ),
              const Spacer(),
              ?widget.trailing,
              IconButton(
                tooltip: l10n.monthPrevious,
                icon: const Icon(LucideIcons.chevronLeft),
                onPressed: () =>
                    go(Day.of(DateTime(month.year, month.month - 1))),
              ),
              IconButton(
                tooltip: l10n.monthNext,
                icon: const Icon(LucideIcons.chevronRight),
                onPressed: () =>
                    go(Day.of(DateTime(month.year, month.month + 1))),
              ),
            ],
          ),
        ),
        Row(
          children: [
            for (var index = 0; index < 7; index++)
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Text(
                    DateFormat.E(
                      locale,
                    ).format(weeks.first.plus(index).toDate()),
                    textAlign: TextAlign.center,
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ),
          ],
        ),
        const Divider(height: 1),
        Expanded(
          child: Padding(
            padding: EdgeInsets.only(
              bottom: 88 + FlushNavigationBar.coverOf(context),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final week in weeks)
                  Expanded(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (var index = 0; index < 7; index++)
                          Expanded(
                            child: _DayCell(
                              key: MonthGrid.dayKey(week.plus(index)),
                              day: week.plus(index),
                              today: today,
                              inMonth: week.plus(index).month == month.month,
                              entries: entries[week.plus(index)] ?? const [],
                              events:
                                  events[weeks.first.daysUntil(
                                    week.plus(index),
                                  )],
                              projectId: widget.projectId,
                            ),
                          ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// A day of the month: its number, today's marked, then as many of its
/// tasks as fit, the rest counted.
class const _DayCell({
  required final Day day,
  required final Day today,
  required final bool inMonth,
  required final List<CalendarEntry> entries,
  required final String projectId,
  final List<FeedEvent> events = const [],
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isToday = day == today;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: inMonth ? null : scheme.surfaceContainerLow,
        border: Border(
          right: BorderSide(color: scheme.outlineVariant),
          bottom: BorderSide(color: scheme.outlineVariant),
        ),
      ),
      child: DayDropArea(
        day: day,
        projectId: projectId,
        child: InkWell(
          onTap: () =>
              unawaited(showQuickAdd(context, projectId: projectId, day: day)),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final room =
                  ((constraints.maxHeight - _dayNumberHeight - 4) / _lineHeight)
                      .floor()
                      .clamp(0, 99);
              // Its events first, then its tasks (D39).
              final lines = <Widget>[
                for (final event in events)
                  _EventLine(
                    key: MonthGrid.eventKey(event.event.uid, day),
                    entry: event,
                    day: day,
                  ),
                for (final entry in entries)
                  _TaskLine(
                    key: MonthGrid.chipKey(entry.task.id, day),
                    entry: entry,
                  ),
              ];
              final fits = lines.length <= room;
              final shown = fits ? lines : lines.take(room - 1).toList();
              return Padding(
                padding: const EdgeInsets.all(2),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SizedBox(
                      height: _dayNumberHeight,
                      child: Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: isToday ? scheme.primary : null,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 2,
                            ),
                            child: Text(
                              '${day.day}',
                              style: theme.textTheme.labelLarge?.copyWith(
                                color: isToday
                                    ? scheme.onPrimary
                                    : inMonth
                                    ? null
                                    : scheme.onSurfaceVariant,
                                fontWeight: isToday ? FontWeight.w700 : null,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    for (final line in shown)
                      SizedBox(height: _lineHeight, child: line),
                    if (!fits && room > 0)
                      SizedBox(
                        height: _lineHeight,
                        child: TextButton(
                          key: MonthGrid.moreKey(day),
                          style: TextButton.styleFrom(
                            padding: const EdgeInsets.symmetric(horizontal: 6),
                            alignment: AlignmentDirectional.centerStart,
                            minimumSize: Size.zero,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            textStyle: theme.textTheme.labelSmall,
                          ),
                          onPressed: () =>
                              _showDay(context, day, entries, events),
                          child: Text(
                            l10n.monthMore(lines.length - shown.length),
                          ),
                        ),
                      ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

/// A task's line in a day: its time where it has one and its title, its
/// mark in its priority's colour, struck through once done, muted with the
/// recurrence's mark for a later time; tapped it opens the task, held it
/// is dragged, but for a later time.
class const _TaskLine({required final CalendarEntry entry, super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final content = entry.task.content;
    final muted = entry.occurrence || content.completed;
    final color = priorityColor(context, content.priority) ?? scheme.outline;
    final line = InkWell(
      borderRadius: BorderRadius.circular(4),
      onTap: () => openTaskSheet(context, entry.task.id),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: Row(
          children: [
            Icon(
              entry.occurrence
                  ? LucideIcons.repeat
                  : content.completed
                  ? LucideIcons.circleCheck
                  : LucideIcons.circle,
              size: 11,
              color: color,
            ),
            const SizedBox(width: 4),
            Expanded(
              child: Text(
                [
                  if (content.date?.time case final time?)
                    timeText(context, time),
                  content.title,
                ].join(' '),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: muted ? scheme.onSurfaceVariant : null,
                  decoration: content.completed
                      ? TextDecoration.lineThrough
                      : null,
                ),
              ),
            ),
          ],
        ),
      ),
    );
    return entry.occurrence
        ? line
        : DraggableTask(task: entry.task, child: line);
  }
}

/// All of [day]'s tasks in a sheet, the later times of repeating ones as
/// such.
Future<void> _showDay(
  BuildContext context,
  Day day,
  List<CalendarEntry> entries,
  List<FeedEvent> events,
) => showAdaptiveSheet<void>(
  context,
  builder: (context) {
    // Watched, so a task done or moved changes in the sheet.
    final state = context.watch<MyrmexCubit>().state;
    final current = {for (final task in state.tasks) task.id: task};
    return SheetScaffold(
      title: dayText(context, day, Day.of(clock.now())),
      body: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ...taskGroup([
            for (final event in events)
              (position) =>
                  EventTile(entry: event, day: day, position: position),
          ]),
          for (final entry in entries)
            if (entry.occurrence)
              TaskTile(task: entry.task, later: true)
            else if (current[entry.task.id] case final task?
                when task.content.date?.day == day)
              TaskTile(task: task),
        ],
      ),
    );
  },
);

/// A calendar's event's line in a day (D39): its project's mark, its time
/// and its title; tapped it shows what it is, and can't be dragged.
class const _EventLine({
  required final FeedEvent entry,
  required final Day day,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = context.select<MyrmexCubit, PaletteColor?>(
      (cubit) => cubit.state.colorOf(entry.projectId),
    );
    final event = entry.event;
    return InkWell(
      borderRadius: BorderRadius.circular(4),
      onTap: () => unawaited(showEvent(context, entry, day)),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: Row(
          children: [
            Icon(
              LucideIcons.calendarDays,
              size: 11,
              color: paletteText(context, palette ?? PaletteColor.cobalt),
            ),
            const SizedBox(width: 4),
            Expanded(
              child: Text(
                [
                  if (!event.allDay && Day.of(event.start) == day)
                    timeText(
                      context,
                      event.start.hour * 60 + event.start.minute,
                    ),
                  event.title,
                ].join(' '),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.labelSmall,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
