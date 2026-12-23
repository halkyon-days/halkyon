import 'dart:async';

import 'package:clock/clock.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_myrmex_flutter/l10n/app_localizations.dart';
import 'package:halkyone_myrmex_flutter/src/feature/calendar/bloc/calendar_cubit.dart';
import 'package:halkyone_myrmex_flutter/src/feature/calendar/model/ical.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/bloc/myrmex_cubit.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/model/task.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/widget/task_texts.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/widget/task_tile.dart';
import 'package:halkyone_myrmex_flutter/src/tabs/today_tab.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// The events of the calendars linked to the person's projects that run on
/// [day] (ADR 0033, D39), those of [projectId]'s alone where given; none
/// outside a person's app.
List<FeedEvent> eventsOn(
  BuildContext context,
  Day day, {
  String? projectId,
}) => eventsFrom(context, day, 1, projectId: projectId).first;

/// The events of the [days] days from [first] on, a list a day, as
/// [eventsOn].
List<List<FeedEvent>> eventsFrom(
  BuildContext context,
  Day first,
  int days, {
  String? projectId,
}) {
  final state = context.watch<CalendarCubit?>()?.state;
  if (state == null || state.texts.isEmpty) {
    return [for (var i = 0; i < days; i++) const []];
  }
  final all = state.eventsIn(first.toDate(), first.plus(days).toDate());
  return [
    for (var i = 0; i < days; i++)
      [
        for (final entry in all)
          if ((projectId == null || entry.projectId == projectId) &&
              _runsOn(entry.event, first.plus(i)))
            entry,
      ],
  ];
}

bool _runsOn(IcalEvent event, Day day) =>
    event.start.isBefore(day.plus(1).toDate()) &&
        event.end.isAfter(day.toDate()) ||
    // An event of no length, at midnight.
    event.start == day.toDate();

/// When [event] runs on [day], as a row says it: all day, or its times on
/// that day.
String eventTimes(BuildContext context, IcalEvent event, Day day) {
  final l10n = AppLocalizations.of(context);
  if (event.allDay) {
    return l10n.allDay;
  }
  int minutes(DateTime time) => time.hour * 60 + time.minute;
  final from = Day.of(event.start) == day ? minutes(event.start) : 0;
  final until = Day.of(event.end) == day ? minutes(event.end) : 24 * 60;
  return until == from
      ? timeText(context, from)
      : '${timeText(context, from)}–${timeText(context, until)}';
}

/// An event of a project's calendar on [day] (D39), read-only: a stripe in
/// the project's colour, its title, its times and its place; a tap shows
/// what it is ([showEvent]). Boxed as a task's row is, at [position] in
/// its group.
class const EventTile({
  required final FeedEvent entry,
  required final Day day,
  final TaskRowPosition position = TaskRowPosition.alone,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = context.select<MyrmexCubit, PaletteColor?>(
      (cubit) => cubit.state.colorOf(entry.projectId),
    );
    final event = entry.event;
    final muted = theme.colorScheme.onSurfaceVariant;
    return rowBox(
      context,
      position,
      ListTile(
        leading: Icon(
          LucideIcons.calendarDays,
          color: paletteText(context, color ?? PaletteColor.cobalt),
        ),
        title: Text(event.title),
        subtitle: Text(
          [
            eventTimes(context, event, day),
            if (event.location case final place? when place.isNotEmpty) place,
          ].join(' · '),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(color: muted),
        ),
        onTap: () => unawaited(showEvent(context, entry, day)),
      ),
    );
  }
}

/// Shows what [entry] is: its title, when it runs on [day], its place, and
/// which project's calendar it comes from; nothing in it can be changed.
Future<void> showEvent(BuildContext context, FeedEvent entry, Day day) {
  final l10n = AppLocalizations.of(context);
  final state = context.read<MyrmexCubit>().state;
  final project = state.projectOf(entry.projectId)?.content?.name ?? '';
  final event = entry.event;
  final today = Day.of(clock.now());
  return showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    showDragHandle: true,
    builder: (context) {
      final theme = Theme.of(context);
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(event.title, style: theme.textTheme.titleLarge),
              const SizedBox(height: 12),
              _Line(
                LucideIcons.clock,
                '${dayHeading(context, day, today)}, '
                '${eventTimes(context, event, day)}',
              ),
              if (event.location case final place? when place.isNotEmpty)
                _Line(LucideIcons.mapPin, place),
              _Line(
                LucideIcons.calendarDays,
                l10n.eventFromCalendar(project),
              ),
            ],
          ),
        ),
      );
    },
  );
}

class const _Line(final IconData icon, final String text)
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          icon,
          size: 20,
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        ),
        const SizedBox(width: 16),
        Expanded(child: Text(text)),
      ],
    ),
  );
}
