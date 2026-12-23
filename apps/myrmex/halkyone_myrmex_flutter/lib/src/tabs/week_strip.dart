import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_myrmex_flutter/l10n/app_localizations.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/bloc/myrmex_cubit.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/model/task.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// Upcoming's week strip (ADR 0033, D8): the month, the week around the
/// [selected] day from the language's first weekday, a dot under each day
/// with tasks ([busy]), today marked, the days before it off; a day and the
/// weeks before and after choose where the agenda below goes ([onSelect]).
///
/// The month's name, or its handle dragged down, unfolds the whole month in
/// place beneath it, the arrows then going by months; the handle dragged up
/// or the name again folds it (the developer's, 1 Nov, D14, as Todoist's).
/// Once another day than today is picked, a button beside the name goes
/// back to today (the developer's review, 3 Nov 2026).
class const WeekStrip({
  required final Day selected,
  required final Day today,
  required final Set<Day> busy,
  required final ValueChanged<Day> onSelect,

  /// Before the arrows, at the end of the month's row (a project's
  /// Calendar's No date, D17).
  final Widget? trailing,
  super.key,
}) extends StatefulWidget {
  /// The key of [day]'s button.
  static Key dayKey(Day day) => ValueKey('week-strip-$day');

  /// The key of the month's name, which unfolds the month.
  static const monthKey = ValueKey('week-strip-month');

  /// The key of the handle below, dragged to unfold or fold the month.
  static const handleKey = ValueKey('week-strip-handle');

  /// The first day of [day]'s week, the language's [firstWeekday] (Material's
  /// count: 0 for Sunday) starting it.
  static Day weekOf(Day day, int firstWeekday) {
    final first = firstWeekday == 0 ? DateTime.sunday : firstWeekday;
    return day.plus(-((day.weekday - first + 7) % 7));
  }

  @override
  State<WeekStrip> createState() => _WeekStripState();
}

class _WeekStripState() extends State<WeekStrip> {
  var _month = false;

  /// How far the handle was dragged, down positive.
  var _dragged = 0.0;

  void _setMonth(bool month) {
    if (month != _month) {
      setState(() => _month = month);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final locale = Localizations.localeOf(context).toString();
    final firstWeekday = firstWeekdayOf(context);
    final selected = widget.selected;
    final today = widget.today;
    final start = WeekStrip.weekOf(selected, firstWeekday);
    final thisWeek = WeekStrip.weekOf(today, firstWeekday);
    final firstOfMonth = Day(selected.year, selected.month, 1);
    final firstOfThisMonth = Day(today.year, today.month, 1);

    void selectFrom(Day day) => widget.onSelect(day < today ? today : day);
    Day monthsOn(int months) =>
        Day.of(DateTime(firstOfMonth.year, firstOfMonth.month + months));

    Widget dayButton(Day day, {required bool inMonth}) => _DayButton(
      key: WeekStrip.dayKey(day),
      day: day,
      selected: day == selected,
      today: day == today,
      busy: widget.busy.contains(day),
      muted: !inMonth,
      monthLabel: !inMonth && day.day == 1
          ? DateFormat.MMM(locale).format(day.toDate())
          : null,
      onTap: day < today ? null : () => widget.onSelect(day),
      weekday: _month ? null : DateFormat.E(locale).format(day.toDate()),
      label: DateFormat.MMMMEEEEd(locale).format(day.toDate()),
      scheme: scheme,
    );

    final weeks = _month
        ? [
            for (
              var week = WeekStrip.weekOf(firstOfMonth, firstWeekday);
              !(Day(
                    selected.year,
                    selected.month,
                    selected.daysInMonth,
                  ) <
                  week);
              week = week.plus(7)
            )
              week,
          ]
        : [start];

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // The name and the way back to today together, taking what
              // the arrows leave, the name shortened before anything else.
              Flexible(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(
                      child: TextButton.icon(
                        key: WeekStrip.monthKey,
                        icon: Icon(
                          _month
                              ? LucideIcons.chevronUp
                              : LucideIcons.chevronDown,
                        ),
                        iconAlignment: IconAlignment.end,
                        label: Text(
                          DateFormat.yMMMM(locale).format(selected.toDate()),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleMedium?.copyWith(
                            color: _month ? scheme.primary : null,
                          ),
                        ),
                        onPressed: () => _setMonth(!_month),
                      ),
                    ),
                    if (selected != today)
                      IconButton(
                        tooltip: l10n.weekToday,
                        icon: DayCalendarIcon(day: today.day),
                        color: scheme.primary,
                        onPressed: () => widget.onSelect(today),
                      ),
                  ],
                ),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ?widget.trailing,
                  if (_month) ...[
                    IconButton(
                      tooltip: l10n.monthPrevious,
                      icon: const Icon(LucideIcons.chevronLeft),
                      onPressed: firstOfThisMonth < firstOfMonth
                          ? () => selectFrom(monthsOn(-1))
                          : null,
                    ),
                    IconButton(
                      tooltip: l10n.monthNext,
                      icon: const Icon(LucideIcons.chevronRight),
                      onPressed: () => selectFrom(monthsOn(1)),
                    ),
                  ] else ...[
                    IconButton(
                      tooltip: l10n.weekPrevious,
                      icon: const Icon(LucideIcons.chevronLeft),
                      onPressed: thisWeek < start
                          ? () => selectFrom(start.plus(-7))
                          : null,
                    ),
                    IconButton(
                      tooltip: l10n.weekNext,
                      icon: const Icon(LucideIcons.chevronRight),
                      onPressed: () => widget.onSelect(start.plus(7)),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
        AnimatedSize(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOut,
          alignment: Alignment.topCenter,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Column(
              children: [
                if (_month)
                  Row(
                    children: [
                      for (var i = 0; i < 7; i++)
                        Expanded(
                          child: Center(
                            child: Text(
                              DateFormat.E(
                                locale,
                              ).format(weeks.first.plus(i).toDate()),
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                for (final week in weeks)
                  Row(
                    children: [
                      for (var i = 0; i < 7; i++)
                        if (week.plus(i) case final day)
                          Expanded(
                            child: dayButton(
                              day,
                              inMonth: !_month || day.month == selected.month,
                            ),
                          ),
                    ],
                  ),
              ],
            ),
          ),
        ),
        Semantics(
          button: true,
          label: _month ? l10n.monthHide : l10n.monthShow,
          excludeSemantics: true,
          child: GestureDetector(
            key: WeekStrip.handleKey,
            behavior: HitTestBehavior.opaque,
            onTap: () => _setMonth(!_month),
            onVerticalDragStart: (_) => _dragged = 0,
            onVerticalDragUpdate: (details) => _dragged += details.delta.dy,
            onVerticalDragEnd: (details) {
              final pull = _dragged + (details.primaryVelocity ?? 0) / 10;
              if (pull > 24) {
                _setMonth(true);
              } else if (pull < -24) {
                _setMonth(false);
              }
            },
            child: SizedBox(
              height: 20,
              child: Center(
                child: Container(
                  width: 32,
                  height: 4,
                  decoration: BoxDecoration(
                    color: scheme.onSurfaceVariant.withValues(alpha: 0.4),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class const _DayButton({
  required final Day day,
  required final bool selected,
  required final bool today,
  required final bool busy,
  required final VoidCallback? onTap,
  required final String label,
  required final ColorScheme scheme,

  /// Its weekday's short name above it; none in the month, whose weekdays
  /// head its columns.
  final String? weekday,

  /// Whether it lies outside the month shown.
  final bool muted = false,

  /// The month's short name above it, for the first of the next month.
  final String? monthLabel,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final off = onTap == null;
    final faint = scheme.onSurface.withValues(alpha: 0.38);
    final color = selected
        ? scheme.onPrimary
        : off
        ? faint
        : today
        ? scheme.primary
        : muted
        ? scheme.onSurfaceVariant
        : scheme.onSurface;
    final above = weekday ?? monthLabel;
    return Semantics(
      label: label,
      selected: selected,
      button: true,
      excludeSemantics: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(24),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (above != null || weekday == null)
                Text(
                  above ?? '',
                  style: text.labelSmall?.copyWith(
                    color: off ? faint : scheme.onSurfaceVariant,
                  ),
                ),
              const SizedBox(height: 4),
              Container(
                width: 36,
                height: 36,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: selected ? scheme.primary : null,
                  border: today && !selected
                      ? Border.all(color: scheme.primary)
                      : null,
                ),
                child: Text(
                  '${day.day}',
                  style: text.titleSmall?.copyWith(
                    color: color,
                    fontWeight: today || selected ? FontWeight.w700 : null,
                  ),
                ),
              ),
              const SizedBox(height: 4),
              Container(
                width: 5,
                height: 5,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: busy ? scheme.primary : Colors.transparent,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The weekday weeks start on, as Material counts (0: Sunday): the
/// person's choice in Settings (ADR 0033, D4), else the language's.
int firstWeekdayOf(BuildContext context) =>
    switch (context.select<MyrmexCubit, int?>(
      (cubit) => cubit.state.settings.tasks.weekStart,
    )) {
      // DateTime's weekdays run 1 (Monday) to 7 (Sunday).
      final weekday? => weekday % 7,
      null => MaterialLocalizations.of(context).firstDayOfWeekIndex,
    };
