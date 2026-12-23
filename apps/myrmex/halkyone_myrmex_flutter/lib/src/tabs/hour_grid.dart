import 'dart:async';

import 'package:clock/clock.dart';
import 'package:flutter/gestures.dart'
    show DragStartBehavior, PointerDeviceKind;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_myrmex_flutter/l10n/app_localizations.dart';
import 'package:halkyone_myrmex_flutter/src/feature/calendar/bloc/calendar_cubit.dart';
import 'package:halkyone_myrmex_flutter/src/feature/calendar/model/ical.dart';
import 'package:halkyone_myrmex_flutter/src/feature/calendar/widget/event_tile.dart';
import 'package:halkyone_myrmex_flutter/src/feature/project/model/project_calendar.dart';
import 'package:halkyone_myrmex_flutter/src/feature/settings/model/myrmex_settings.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/bloc/myrmex_cubit.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/model/day_grid.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/model/task.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/widget/quick_add_sheet.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/widget/task_drag.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/widget/task_sheet.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/widget/task_texts.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/widget/task_tile.dart';
import 'package:halkyone_myrmex_flutter/src/feature/weather/widget/weather_widgets.dart';
import 'package:halkyone_myrmex_flutter/src/tabs/today_tab.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// How tall an hour is in the grid.
const _hourHeight = 60.0;

/// How wide the hours' column is.
const _gutter = 56.0;

/// Whether the label of [hour] shows in the hours' column, the time [now]
/// (minutes after midnight) labelled there too where given: within nine
/// minutes of it, either side, the hour's label gives way to it, as
/// Todoist's (the developer's review, 7 Nov 2026: the two overlapped).
bool hourLabelShown(int hour, {int? now}) =>
    now == null || (now - hour * 60).abs() > 9;

/// Days of hours (ADR 0033, D17, D30, as Todoist's): Upcoming's 3-day
/// layout, or Today's Calendar, one day ([days] 1). Several days stand side
/// by side from [onStart]'s day on, never before today, swiped or stepped
/// as many days at a time, each named above its column; their tasks
/// without a time *All day* above, and below the day's hours with each
/// timed task a block as long as it lasts (half an hour at least),
/// overlapping ones side by side, coloured by [coloring], a line at the
/// time it is now across today. A long press on a free half hour marks it
/// and adds a task there for half an hour; a block tapped opens its task,
/// and held and dragged moves it to another of the days shown and another
/// time, its top snapping to a quarter hour, or onto a day's *All day*,
/// taking its time away ([moveTask], which can be undone); a task's row
/// dragged onto an hour from elsewhere (Today's Plan) goes there the same
/// way. *Overdue* opens what is overdue, with Reschedule, where several
/// days show: Today's Plan holds it beside one.
class const HourGrid({
  required final ProjectCalendar Function(int days) calendarFor,
  required final TaskColoring coloring,
  final int days = 3,

  /// The hour at the top of the hours at first.
  final int firstHour = 7,

  /// The room below the last hour above the navigation bar's cover: none,
  /// the hours running on down to the bar as Todoist's (the developer's
  /// review, 7 Nov 2026: a strip as high as the add button was left empty
  /// at the day's end, the button sliding away as the hours scroll on);
  /// the Plan's height where it covers a phone's foot.
  final double foot = 0,
  final ValueChanged<Day>? onStart,
  super.key,
}) extends StatefulWidget {
  /// The key of the block of [taskId] on [day].
  static Key blockKey(String taskId, Day day) =>
      ValueKey('grid-block-$taskId-$day');

  /// The key of [day]'s column of hours.
  static Key columnKey(Day day) => ValueKey('grid-day-$day');

  /// The key of [day]'s tasks without a time.
  static Key allDayKey(Day day) => ValueKey('grid-all-day-$day');

  /// The key of the button opening the overdue tasks.
  static const overdueKey = ValueKey('grid-overdue');

  /// The key of the hours' scroll view.
  static const hoursKey = ValueKey('grid-hours');

  /// The key of the line at the time it is now.
  static const nowKey = ValueKey('grid-now');

  /// The key of the block of the calendar's event [uid] on [day] (D39).
  static Key eventKey(String uid, Day day) => ValueKey('grid-event-$uid-$day');

  /// The strip of a day's width its blocks leave free on the right, where
  /// a tap, a click or a stretch held and dragged still adds a task beside
  /// them, as Proton Calendar's (the developer's review, 10 Nov 2026).
  static const freeStrip = 12.0;

  @override
  State<HourGrid> createState() => _HourGridState();
}

class _HourGridState() extends State<HourGrid> {
  late final _scroll = ScrollController(
    initialScrollOffset: widget.firstHour.clamp(0, 23) * _hourHeight,
  );
  Day? _start;

  /// Minutes after midnight now, drawn again as each minute begins.
  int _now = _minutesOf(clock.now());
  Timer? _minute;

  static int _minutesOf(DateTime time) => time.hour * 60 + time.minute;

  @override
  void initState() {
    super.initState();
    _wait();
  }

  /// Draws the line again just after the next minute begins, and waits again.
  void _wait() {
    final now = clock.now();
    final next = DateTime(
      now.year,
      now.month,
      now.day,
      now.hour,
      now.minute + 1,
    );
    _minute = Timer(next.difference(now), () {
      if (mounted) {
        setState(() => _now = _minutesOf(clock.now()));
        _wait();
      }
    });
  }

  void _go(Day day) {
    final today = Day.of(clock.now());
    final start = day < today ? today : day;
    setState(() => _start = start);
    widget.onStart?.call(start);
  }

  @override
  void dispose() {
    _minute?.cancel();
    _scroll.dispose();
    super.dispose();
  }

  // Scrolled to the time now as it opens: Today chosen again keeps it
  // there rather than going back to 0:00 (17 Nov 2026).
  @override
  Widget build(BuildContext context) =>
      TabScrollKept(child: Builder(builder: _grid));

  Widget _grid(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final locale = Localizations.localeOf(context).toString();
    final today = Day.of(clock.now());
    final start = switch (_start) {
      final day? when !(day < today) => day,
      _ => today,
    };
    final count = widget.days;
    final several = count > 1;
    final (:overdue, :days, busy: _) = widget.calendarFor(
      today.daysUntil(start) + count,
    );
    // The calendars' events beside the tasks (D39).
    final events = eventsFrom(context, start, count);
    final shown = [
      for (final (day, entries) in days)
        if (!(day < start))
          (
            day,
            layOutItems<_Item>(
              [
                if (start.daysUntil(day) case final at when at < count)
                  for (final event in events[at]) _EventItem(event),
                for (final entry in entries) _TaskItem(entry),
              ],
              (item) => switch (item) {
                _TaskItem(:final entry) => taskSpan(entry),
                _EventItem(:final entry) => eventSpan(entry.event, day),
              },
            ),
          ),
    ];
    final nowColor = paletteText(context, PaletteColor.cerise);
    final nowShown = shown.any((shown) => shown.$1 == today);
    return Column(
      children: [
        if (several)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            // The arrows first, where neither the month's length nor the way
            // back to today can move them.
            child: Row(
              children: [
                IconButton(
                  tooltip: l10n.daysPrevious,
                  icon: const Icon(LucideIcons.chevronLeft),
                  onPressed: today < start
                      ? () => _go(start.plus(-count))
                      : null,
                ),
                IconButton(
                  tooltip: l10n.daysNext,
                  icon: const Icon(LucideIcons.chevronRight),
                  onPressed: () => _go(start.plus(count)),
                ),
                Expanded(
                  child: Row(
                    children: [
                      Flexible(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          child: Text(
                            DateFormat.yMMMM(locale).format(start.toDate()),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleMedium,
                          ),
                        ),
                      ),
                      if (start != today)
                        IconButton(
                          tooltip: l10n.weekToday,
                          icon: DayCalendarIcon(day: today.day),
                          color: theme.colorScheme.primary,
                          onPressed: () => _go(today),
                        ),
                    ],
                  ),
                ),
                if (overdue.isNotEmpty)
                  TextButton(
                    key: HourGrid.overdueKey,
                    onPressed: () => _showOverdue(context),
                    child: Text(l10n.overdue),
                  ),
              ],
            ),
          ),
        // The days' names, and their tasks without a time.
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: _gutter,
              child: Padding(
                padding: EdgeInsets.only(left: 8, top: several ? 36 : 8),
                child: Text(l10n.allDay, style: theme.textTheme.labelSmall),
              ),
            ),
            for (final (day, (:allDay, blocks: _)) in shown)
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (several)
                      _DayName(day: day, today: today, locale: locale),
                    _AllDayDropArea(
                      key: HourGrid.allDayKey(day),
                      day: day,
                      child: SingleChildScrollView(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            for (final item in allDay)
                              Padding(
                                padding: const EdgeInsets.all(2),
                                child: SizedBox(
                                  height: 26,
                                  child: switch (item) {
                                    _TaskItem(:final entry) => _TaskBlock(
                                      key: HourGrid.blockKey(
                                        entry.task.id,
                                        day,
                                      ),
                                      entry: entry,
                                      coloring: widget.coloring,
                                    ),
                                    _EventItem(:final entry) => _EventBlock(
                                      key: HourGrid.eventKey(
                                        entry.event.uid,
                                        day,
                                      ),
                                      entry: entry,
                                      day: day,
                                    ),
                                  },
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
        const Divider(height: 1),
        Expanded(
          child: GestureDetector(
            // Swiped across, as many days on or back.
            onHorizontalDragEnd: several
                ? (details) {
                    final velocity = details.primaryVelocity ?? 0;
                    if (velocity < -200) {
                      _go(start.plus(count));
                    } else if (velocity > 200 && today < start) {
                      _go(start.plus(-count));
                    }
                  }
                : null,
            child: SingleChildScrollView(
              key: HourGrid.hoursKey,
              controller: _scroll,
              padding: EdgeInsets.only(
                bottom: widget.foot + FlushNavigationBar.coverOf(context),
              ),
              child: SizedBox(
                height: 24 * _hourHeight,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SizedBox(
                      width: _gutter,
                      child: Stack(
                        children: [
                          for (var hour = 1; hour < 24; hour++)
                            if (hourLabelShown(
                              hour,
                              now: nowShown ? _now : null,
                            ))
                              Positioned(
                                top: hour * _hourHeight - 8,
                                left: 8,
                                child: Text(
                                  timeText(context, hour * 60),
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: theme.colorScheme.onSurfaceVariant,
                                  ),
                                ),
                              ),
                          if (nowShown)
                            Positioned(
                              top: _now / 60 * _hourHeight - 9,
                              left: 2,
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  color: theme.colorScheme.surface,
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 4,
                                    vertical: 1,
                                  ),
                                  child: Text(
                                    timeText(context, _now),
                                    style: theme.textTheme.labelSmall?.copyWith(
                                      color: nowColor,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    for (final (day, (allDay: _, :blocks)) in shown)
                      Expanded(
                        child: _DayColumn(
                          key: HourGrid.columnKey(day),
                          day: day,
                          blocks: blocks,
                          coloring: widget.coloring,
                          now: day == today ? _now : null,
                          nowColor: nowColor,
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  /// The overdue tasks in a sheet, with Reschedule.
  Future<void> _showOverdue(BuildContext context) => showAdaptiveSheet<void>(
    context,
    builder: (context) {
      final l10n = AppLocalizations.of(context);
      final today = Day.of(clock.now());
      final overdue = widget.calendarFor(1).overdue;
      // Watched, so a task done or moved leaves the sheet.
      context.watch<MyrmexCubit>();
      return SheetScaffold(
        title: l10n.overdue,
        body: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final task in overdue) TaskTile(task: task, showProject: true),
          ],
        ),
        footer: Row(
          children: [
            Text(dayText(context, today, today)),
            const Spacer(),
            FilledButton(
              onPressed: overdue.isEmpty
                  ? null
                  : () => reschedule(context, overdue),
              child: Text(l10n.reschedule),
            ),
          ],
        ),
      );
    },
  );
}

/// A day's name above its column: its weekday and day, today marked.
class const _DayName({
  required final Day day,
  required final Day today,
  required final String locale,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isToday = day == today;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            DateFormat.E(locale).format(day.toDate()),
            style: theme.textTheme.labelLarge,
          ),
          const SizedBox(width: 6),
          DecoratedBox(
            decoration: BoxDecoration(
              color: isToday ? scheme.primary : null,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              child: Text(
                '${day.day}',
                style: theme.textTheme.labelLarge?.copyWith(
                  color: isToday ? scheme.onPrimary : null,
                  fontWeight: isToday ? FontWeight.w700 : null,
                ),
              ),
            ),
          ),
          // Its forecast, the icon alone in a day's narrow column (D40).
          DayWeatherBadge(day, compact: true),
        ],
      ),
    );
  }
}

/// A day's hours: a line each, its timed tasks as blocks, a line at [now]
/// (minutes after midnight) where it is today, and a long press on a half
/// hour adding a task there.
class const _DayColumn({
  required final Day day,
  required final List<GridBlock<_Item>> blocks,
  required final TaskColoring coloring,
  required final Color nowColor,
  final int? now,
  super.key,
}) extends StatefulWidget {
  @override
  State<_DayColumn> createState() => _DayColumnState();
}

class _DayColumnState() extends State<_DayColumn> {
  /// The stretch chosen, while it is dragged and while quick add is open
  /// for it.
  ({int start, int minutes})? _held;

  /// The quarter hour pressed, from 0 to 95, while a stretch is dragged.
  int? _anchor;

  /// The quarter hour the pointer is over, while a stretch is dragged.
  int? _reach;

  static int _quarterAt(double dy) =>
      (dy / (_hourHeight / 4)).floor().clamp(0, 24 * 4 - 1);

  /// From the quarter pressed to the one the pointer is over, both whole,
  /// whichever way it was dragged; half an hour from the quarter pressed
  /// where it never left it, as a tap gives.
  ({int start, int minutes}) _stretch(int anchor, int reach) {
    if (anchor == reach) {
      return (start: anchor * 15, minutes: minBlockMinutes);
    }
    final first = anchor < reach ? anchor : reach;
    final last = anchor < reach ? reach : anchor;
    return (start: first * 15, minutes: (last - first + 1) * 15);
  }

  void _press(double dy) {
    final quarter = _quarterAt(dy);
    setState(() {
      _anchor = quarter;
      _reach = quarter;
      _held = _stretch(quarter, quarter);
    });
  }

  void _drag(double dy) {
    final anchor = _anchor;
    final quarter = _quarterAt(dy);
    if (anchor == null || quarter == _reach) {
      return;
    }
    setState(() {
      _reach = quarter;
      _held = _stretch(anchor, quarter);
    });
  }

  void _letGo() {
    final held = _held;
    _anchor = null;
    _reach = null;
    if (held != null) {
      unawaited(_add(held));
    }
  }

  void _cancel() => setState(() {
    _anchor = null;
    _reach = null;
    _held = null;
  });

  Future<void> _add(({int start, int minutes}) stretch) async {
    setState(() => _held = stretch);
    await showQuickAdd(
      context,
      day: widget.day,
      time: stretch.start,
      duration: Duration(minutes: stretch.minutes),
    );
    if (mounted) {
      setState(() => _held = null);
    }
  }

  /// Where a block dragged over the column would start, in minutes after
  /// midnight.
  int? _hover;

  /// Where a block dragged by [drag] would start with the pointer at
  /// [position], across the screen: its top a quarter hour, all of it on
  /// the day.
  int _startAt(TaskDrag drag, Offset position) {
    final box = context.findRenderObject()! as RenderBox;
    final top = box.globalToLocal(position).dy - drag.grabY;
    final quarters = (top / _hourHeight * 4).round();
    return quarters.clamp(0, 24 * 4 - 1) * 15;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final line = scheme.outlineVariant;
    return DragTarget<TaskDrag>(
      onMove: (details) {
        final start = _startAt(details.data, details.offset);
        if (start != _hover) {
          setState(() => _hover = start);
        }
      },
      onLeave: (_) => setState(() => _hover = null),
      onAcceptWithDetails: (details) {
        final start = _startAt(details.data, details.offset);
        setState(() => _hover = null);
        unawaited(moveTask(context, details.data.id, widget.day, time: start));
      },
      builder: (context, _, _) => _hours(theme, line),
    );
  }

  Widget _hours(ThemeData theme, Color line) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      // A finger held, then dragged, chooses a stretch, as a mouse
      // dragged does at once: the day scrolls under a finger alone.
      onLongPressStart: (details) => _press(details.localPosition.dy),
      onLongPressMoveUpdate: (details) => _drag(details.localPosition.dy),
      onLongPressEnd: (_) => _letGo(),
      onLongPressCancel: _cancel,
      // Where it lands says when, so a tap or a click is enough (D33); a
      // tap that stops the day scrolling doesn't reach here.
      onTapUp: (details) {
        final quarter = _quarterAt(details.localPosition.dy);
        unawaited(_add(_stretch(quarter, quarter)));
      },
      child: GestureDetector(
        supportedDevices: const {PointerDeviceKind.mouse},
        dragStartBehavior: DragStartBehavior.down,
        onVerticalDragStart: (details) => _press(details.localPosition.dy),
        onVerticalDragUpdate: (details) => _drag(details.localPosition.dy),
        onVerticalDragEnd: (_) => _letGo(),
        onVerticalDragCancel: _cancel,
        child: _column(theme, line),
      ),
    );
  }

  Widget _column(ThemeData theme, Color line) {
    final scheme = theme.colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(left: BorderSide(color: line)),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final blocksWidth = constraints.maxWidth - HourGrid.freeStrip;
          double top(int minutes) => minutes / 60 * _hourHeight;
          return Stack(
            children: [
              for (var hour = 1; hour < 24; hour++)
                Positioned(
                  top: top(hour * 60),
                  left: 0,
                  right: 0,
                  child: Divider(height: 1, color: line),
                ),
              if (_held case final held?)
                Positioned(
                  top: top(held.start),
                  height: top(held.minutes),
                  left: 2,
                  right: HourGrid.freeStrip,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: scheme.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      child: Text(
                        '${timeText(context, held.start)} – '
                        '${timeText(context, held.start + held.minutes)}',
                        maxLines: 1,
                        overflow: TextOverflow.clip,
                        style: theme.textTheme.labelSmall,
                      ),
                    ),
                  ),
                ),
              if (_hover case final hover?)
                Positioned(
                  top: top(hover),
                  height: _hourHeight / 2,
                  left: 2,
                  right: HourGrid.freeStrip,
                  child: IgnorePointer(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: scheme.primary.withValues(alpha: 0.12),
                        border: Border.all(color: scheme.primary),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        child: Text(
                          timeText(context, hover),
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: scheme.primary,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              for (final block in widget.blocks)
                Positioned(
                  top: top(block.start) + 1,
                  height: top(block.end) - top(block.start) - 2,
                  left: block.lane * blocksWidth / block.lanes + 1,
                  width: blocksWidth / block.lanes - 2,
                  child: switch (block.entry) {
                    _TaskItem(:final entry) => _TaskBlock(
                      key: HourGrid.blockKey(entry.task.id, widget.day),
                      entry: entry,
                      coloring: widget.coloring,
                    ),
                    _EventItem(:final entry) => _EventBlock(
                      key: HourGrid.eventKey(entry.event.uid, widget.day),
                      entry: entry,
                      day: widget.day,
                    ),
                  },
                ),
              if (widget.now case final now?)
                Positioned(
                  key: HourGrid.nowKey,
                  top: top(now) - 4,
                  left: 0,
                  right: 0,
                  height: 8,
                  child: IgnorePointer(
                    child: Row(
                      children: [
                        DecoratedBox(
                          decoration: BoxDecoration(
                            color: widget.nowColor,
                            shape: BoxShape.circle,
                          ),
                          child: const SizedBox.square(dimension: 8),
                        ),
                        Expanded(
                          child: Container(height: 2, color: widget.nowColor),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

/// A day's tasks without a time, where a block dropped goes without its
/// time; tinted while one is over it.
class const _AllDayDropArea({
  required final Day day,
  required final Widget child,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => DragTarget<TaskDrag>(
    onAcceptWithDetails: (details) =>
        unawaited(moveTask(context, details.data.id, day, allDay: true)),
    builder: (context, candidates, _) => DecoratedBox(
      decoration: BoxDecoration(
        color: candidates.isEmpty
            ? null
            : Theme.of(context).colorScheme.primary.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(6),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 32, maxHeight: 96),
        child: child,
      ),
    ),
  );
}

/// A block held and dragged (D17): it follows the pointer where it was
/// grabbed, its place meanwhile faded, the grid scrolling at its edges.
class const _DraggableBlock({
  required final String taskId,
  required final Widget child,
}) extends StatefulWidget {
  @override
  State<_DraggableBlock> createState() => _DraggableBlockState();
}

class _DraggableBlockState() extends State<_DraggableBlock> {
  late final _drag = TaskDrag(widget.taskId);
  var _grab = Offset.zero;

  /// One for each scrollable the block is in, innermost first.
  var _scrollers = <EdgeDraggingAutoScroller>[];

  void _stop() {
    for (final scroller in _scrollers) {
      scroller.stopAutoScroll();
    }
    _scrollers = [];
  }

  @override
  void dispose() {
    _stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) => Listener(
      onPointerDown: (event) {
        _grab = event.localPosition;
        _drag.grabY = event.localPosition.dy;
      },
      child: LongPressDraggable<TaskDrag>(
        data: _drag,
        dragAnchorStrategy: pointerDragAnchorStrategy,
        onDragStarted: () {
          _scrollers = [
            for (
              var scrollable = Scrollable.maybeOf(context);
              scrollable != null;
              scrollable = Scrollable.maybeOf(scrollable.context)
            )
              EdgeDraggingAutoScroller(scrollable, velocityScalar: 20),
          ];
        },
        onDragUpdate: (details) {
          for (final scroller in _scrollers) {
            scroller.startAutoScrollIfNecessary(
              Rect.fromCenter(
                center: details.globalPosition,
                width: 1,
                height: 64,
              ),
            );
          }
        },
        onDragEnd: (_) => _stop(),
        onDraggableCanceled: (_, _) => _stop(),
        onDragCompleted: _stop,
        // Built as the drag starts, once the grab is known.
        feedback: Builder(
          builder: (context) => Transform.translate(
            offset: -_grab,
            child: Material(
              elevation: 6,
              type: MaterialType.transparency,
              child: SizedBox.fromSize(
                size: constraints.biggest,
                child: widget.child,
              ),
            ),
          ),
        ),
        childWhenDragging: Opacity(opacity: 0.4, child: widget.child),
        child: widget.child,
      ),
    ),
  );
}

/// A task's block, coloured by [coloring] (its priority, first label with a
/// colour, or project's), struck through once done, muted with the
/// recurrence's mark for a later time; a tap opens the task, a long press
/// drags it, but for a later time.
class const _TaskBlock({
  required final CalendarEntry entry,
  required final TaskColoring coloring,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final state = context.watch<MyrmexCubit>().state;
    final content = entry.task.content;
    final palette = switch (coloring) {
      TaskColoring.priority => null,
      TaskColoring.label => [
        for (final id in content.labelIds)
          for (final label in state.labels)
            if (label.id == id) ?label.content?.color,
      ].firstOrNull,
      TaskColoring.project => state.colorOf(content.projectId),
    };
    final color =
        switch (palette) {
          final palette? => paletteText(context, palette),
          null when coloring == TaskColoring.priority => priorityColor(
            context,
            content.priority,
          ),
          null => null,
        } ??
        scheme.outline;
    final muted = entry.occurrence || content.completed;
    final textStyle = theme.textTheme.labelMedium?.copyWith(
      color: muted ? scheme.onSurfaceVariant : null,
      decoration: content.completed ? TextDecoration.lineThrough : null,
    );
    final block = Material(
      color: Color.alphaBlend(
        color.withValues(alpha: muted ? 0.08 : 0.18),
        scheme.surface,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(6),
        side: BorderSide(color: color.withValues(alpha: 0.6)),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => openTaskSheet(context, entry.task.id),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                entry.occurrence
                    ? LucideIcons.repeat
                    : content.completed
                    ? LucideIcons.circleCheck
                    : LucideIcons.circle,
                size: 12,
                color: color,
              ),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  content.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: textStyle,
                ),
              ),
            ],
          ),
        ),
      ),
    );
    return entry.occurrence
        ? block
        : _DraggableBlock(taskId: entry.task.id, child: block);
  }
}

/// What a day of the grid holds: a task, or an event of a calendar linked
/// to a project (D39).
sealed class const _Item();

final class const _TaskItem(final CalendarEntry entry) extends _Item;

final class const _EventItem(final FeedEvent entry) extends _Item;

/// When [event] runs on [day], minutes after midnight; none where it is
/// all day, or runs through the whole day.
(int, int)? eventSpan(IcalEvent event, Day day) {
  if (event.allDay) {
    return null;
  }
  int minutes(DateTime time) => time.hour * 60 + time.minute;
  final from = Day.of(event.start) == day ? minutes(event.start) : 0;
  final until = Day.of(event.end) == day ? minutes(event.end) : 24 * 60;
  return from == 0 && until == 24 * 60 ? null : (from, until);
}

/// A calendar's event's block (D39), read-only: tinted in its project's
/// colour, its title; a tap shows what it is.
class const _EventBlock({
  required final FeedEvent entry,
  required final Day day,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final palette = context.select<MyrmexCubit, PaletteColor?>(
      (cubit) => cubit.state.colorOf(entry.projectId),
    );
    final color = paletteText(context, palette ?? PaletteColor.cobalt);
    return Material(
      color: Color.alphaBlend(color.withValues(alpha: 0.28), scheme.surface),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => unawaited(showEvent(context, entry, day)),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(LucideIcons.calendarDays, size: 12, color: color),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  entry.event.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelMedium,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
