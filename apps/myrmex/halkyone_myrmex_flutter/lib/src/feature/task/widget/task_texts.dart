import 'package:halkyone_myrmex_flutter/l10n/app_localizations.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/model/task.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

/// [minutes] after midnight as the language writes a time of day.
String timeText(BuildContext context, int minutes) => DateFormat.Hm(
  Localizations.localeOf(context).toString(),
).format(DateTime(2000, 1, 1, minutes ~/ 60, minutes % 60));

/// [day] as a task's row names it, seen on [today]: Today, Tomorrow,
/// Yesterday, the weekday within the coming week, else the day and month,
/// and the year where it isn't this one.
String dayText(BuildContext context, Day day, Day today) {
  final l10n = AppLocalizations.of(context);
  final locale = Localizations.localeOf(context).toString();
  final days = today.daysUntil(day);
  return switch (days) {
    0 => l10n.dayToday,
    1 => l10n.dayTomorrow,
    -1 => l10n.dayYesterday,
    > 1 && < 7 => DateFormat.EEEE(locale).format(day.toDate()),
    _ when day.year == today.year => DateFormat.MMMd(
      locale,
    ).format(day.toDate()),
    _ => DateFormat.yMMMd(locale).format(day.toDate()),
  };
}

/// [date] as a task's row names it: its day, and its time or its time span.
String dateText(BuildContext context, TaskDate date, Day today) {
  final day = dayText(context, date.day, today);
  final time = date.time;
  if (time == null) {
    return day;
  }
  final start = timeText(context, time);
  return switch (date.duration) {
    final duration? =>
      '$day $start–${timeText(context, (time + duration.inMinutes) % (24 * 60))}',
    null => '$day $start',
  };
}

/// [duration] in words: `30 min`, `2 h`, `1 h 30 min` (D18).
String durationText(AppLocalizations l10n, Duration duration) {
  final hours = duration.inMinutes ~/ 60;
  final minutes = duration.inMinutes % 60;
  return switch ((hours, minutes)) {
    (0, _) => l10n.durationMinutes(minutes),
    (_, 0) => l10n.durationHours(hours),
    _ => l10n.durationHoursMinutes(hours, minutes),
  };
}

/// [color] for text and icons on the screen's surface: its darker outline
/// in light mode, its fill in dark mode, so it reads on both.
Color paletteText(BuildContext context, PaletteColor color) =>
    Theme.of(context).brightness == Brightness.light
    ? color.outline
    : color.background;

/// The colour a task's date shows in (ADR 0033, D9): cerise overdue, fern
/// today, carrot tomorrow, purple in the coming week, the muted text colour
/// later, and muted for a task done.
Color dateColor(BuildContext context, Day day, Day today, {bool done = false}) {
  final days = today.daysUntil(day);
  final color = switch (days) {
    _ when done => null,
    < 0 => PaletteColor.cerise,
    0 => PaletteColor.fern,
    1 => PaletteColor.carrot,
    < 7 => PaletteColor.purple,
    _ => null,
  };
  return color == null
      ? Theme.of(context).colorScheme.onSurfaceVariant
      : paletteText(context, color);
}

/// The colour of a task's priority (ADR 0033, D9): cerise, carrot, cobalt;
/// none for one not marked.
Color? priorityColor(BuildContext context, Priority priority) =>
    switch (priority) {
      Priority.p1 => paletteText(context, PaletteColor.cerise),
      Priority.p2 => paletteText(context, PaletteColor.carrot),
      Priority.p3 => paletteText(context, PaletteColor.slateblue),
      Priority.none => null,
    };

/// The name of [priority], as its menu lists it.
String priorityText(AppLocalizations l10n, Priority priority) =>
    switch (priority) {
      Priority.p1 => l10n.priority1,
      Priority.p2 => l10n.priority2,
      Priority.p3 => l10n.priority3,
      Priority.none => l10n.priority4,
    };
