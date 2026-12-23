import 'package:clock/clock.dart';
import 'package:halkyone_myrmex_flutter/l10n/app_localizations.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/model/repeat.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/model/task.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/widget/repeat_picker.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/widget/task_texts.dart';
import 'package:halkyone_myrmex_flutter/src/tabs/week_strip.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// A date chosen ([TaskDate] or none, to clear it); null from [pickTaskDate]
/// where the person changed their mind.
typedef DateChoice = ({TaskDate? date});

/// Asks for a task's date (ADR 0033, D8): today, tomorrow, the coming
/// weekend, next week (the day the language starts it on), a day from the
/// calendar, with a time where the person adds one and with it a duration
/// (D18, as Todoist's), recurring as they pick (D7, [pickRepeat]); or
/// none, where [current] has one.
///
/// A time or duration picked counts however the sheet is closed (the
/// developer's review, 4 Nov 2026: closed after a time, it had kept none):
/// on [current]'s day, or today where there was none, as Todoist's.
///
/// Where the task needs weather (ADR 0033, D40), [fitting] are the coming
/// days its forecast fits, offered under the choices; none fitting says so.
Future<DateChoice?> pickTaskDate(
  BuildContext context, {
  TaskDate? current,
  List<Day>? fitting,
}) async {
  final pending = ValueNotifier<DateChoice?>(null);
  try {
    final chosen = await showAdaptiveSheet<DateChoice>(
      context,
      builder: (context) => _DateSheet(
        current: current,
        pending: pending,
        fitting: fitting,
      ),
    );
    return chosen ?? pending.value;
  } finally {
    pending.dispose();
  }
}

/// The key of the date picker's row of days the weather fits (D40).
const fittingDaysKey = Key('fittingDays');

/// Asks for a deadline, a day alone: none to clear it, null where the
/// person changed their mind.
Future<({Day? day})?> pickDeadline(BuildContext context, {Day? current}) async {
  final today = Day.of(clock.now());
  final picked = await showDatePicker(
    context: context,
    initialDate: (current ?? today).toDate(),
    firstDate: DateTime(today.year - 5),
    lastDate: DateTime(today.year + 20),
  );
  return picked == null ? null : (day: Day.of(picked));
}

class const _DateSheet({
  required final TaskDate? current,
  required final ValueNotifier<DateChoice?> pending,
  final List<Day>? fitting,
}) extends StatefulWidget {
  @override
  State<_DateSheet> createState() => _DateSheetState();
}

class _DateSheetState() extends State<_DateSheet> {
  late int? _time = widget.current?.time;
  late Duration? _duration = widget.current?.duration;
  late final Repeat? _repeat = widget.current?.repeat;

  /// Sets [_time] and [_duration] and keeps the date they make for where
  /// the sheet is closed without a day picked: [_DateSheet.current]'s, or
  /// today's; nothing where there was no date and the time is taken away.
  void _setTime(int? time, Duration? duration) {
    setState(() {
      _time = time;
      _duration = time == null ? null : duration;
    });
    final current = widget.current;
    widget.pending.value = current == null && time == null
        ? null
        : (
            date: TaskDate(
              current?.day ?? Day.of(clock.now()),
              time: _time,
              duration: _duration,
              repeat: _repeat,
            ),
          );
  }

  void _choose(Day day, {Repeat? repeat}) =>
      Navigator.of(context).pop<DateChoice>((
        date: TaskDate(
          day,
          time: _time,
          duration: _time == null ? null : _duration,
          repeat: repeat,
        ),
      ));

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final today = Day.of(clock.now());
    final firstDay = firstWeekdayOf(context);
    // DateTime's weekdays run 1 (Monday) to 7, Material's 0 (Sunday) to 6.
    int until(int weekday) => (weekday - today.toDate().weekday + 7) % 7;
    final nextWeek = today.plus(
      switch (until(firstDay == 0 ? 7 : firstDay)) {
        0 => 7,
        final days => days,
      },
    );
    final weekend = today.plus(until(DateTime.saturday));
    Widget option(IconData icon, String label, Day day) => ListTile(
      leading: Icon(icon),
      title: Text(label),
      trailing: Text(dayText(context, day, today)),
      onTap: () => _choose(day, repeat: _repeat),
    );
    return SheetScaffold(
      title: l10n.dateTitle,
      body: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          option(LucideIcons.calendarCheck, l10n.dayToday, today),
          option(LucideIcons.sun, l10n.dayTomorrow, today.plus(1)),
          if (weekend != today && weekend != today.plus(1))
            option(LucideIcons.sofa, l10n.dateWeekend, weekend),
          option(LucideIcons.calendarArrowUp, l10n.dateNextWeek, nextWeek),
          if (widget.fitting case final fitting?) ...[
            ListTile(
              leading: const Icon(LucideIcons.cloudSun),
              title: Text(l10n.weatherFittingDays),
              subtitle: fitting.isEmpty ? Text(l10n.weatherNoFittingDay) : null,
            ),
            if (fitting.isNotEmpty)
              SingleChildScrollView(
                key: fittingDaysKey,
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: Row(
                  spacing: 8,
                  children: [
                    for (final day in fitting)
                      ActionChip(
                        label: Text(dayText(context, day, today)),
                        onPressed: () => _choose(day, repeat: _repeat),
                      ),
                  ],
                ),
              ),
          ],
          ListTile(
            leading: const Icon(LucideIcons.calendarDays),
            title: Text(l10n.datePick),
            onTap: () async {
              final picked = await showDatePicker(
                context: context,
                initialDate: (widget.current?.day ?? today).toDate(),
                firstDate: DateTime(today.year - 5),
                lastDate: DateTime(today.year + 20),
              );
              if (picked != null && context.mounted) {
                _choose(Day.of(picked), repeat: _repeat);
              }
            },
          ),
          ListTile(
            leading: const Icon(LucideIcons.clock),
            title: Text(l10n.dateTime),
            trailing: switch (_time) {
              final time? => InputChip(
                label: Text(timeText(context, time)),
                onDeleted: () => _setTime(null, null),
              ),
              null => null,
            },
            onTap: () async {
              final picked = await showTimePicker(
                context: context,
                initialTime: switch (_time) {
                  final time? => TimeOfDay(
                    hour: time ~/ 60,
                    minute: time % 60,
                  ),
                  null => const TimeOfDay(hour: 9, minute: 0),
                },
              );
              if (picked != null && context.mounted) {
                _setTime(picked.hour * 60 + picked.minute, _duration);
              }
            },
          ),
          if (_time != null)
            ListTile(
              leading: const Icon(LucideIcons.hourglass),
              title: Text(l10n.durationTitle),
              trailing: switch (_duration) {
                final duration? => InputChip(
                  label: Text(durationText(l10n, duration)),
                  onDeleted: () => _setTime(_time, null),
                ),
                null => null,
              },
              onTap: () async {
                if (await _pickDuration(context, _duration)
                    case (
                      :final duration,
                    )
                    when context.mounted) {
                  _setTime(_time, duration);
                }
              },
            ),
          ListTile(
            leading: const Icon(LucideIcons.repeat),
            title: Text(l10n.repeatTitle),
            subtitle: switch (_repeat) {
              final repeat? => Text(
                repeatText(context, repeat, widget.current?.day ?? today),
              ),
              null => null,
            },
            onTap: () async {
              final day = widget.current?.day ?? today;
              if (await pickRepeat(context, day: day, current: _repeat)
                  case (
                    :final repeat,
                  )
                  when context.mounted) {
                _choose(repeat?.firstFrom(day) ?? day, repeat: repeat);
              }
            },
          ),
          if (widget.current != null)
            ListTile(
              leading: const Icon(LucideIcons.calendarX),
              title: Text(l10n.dateNone),
              onTap: () => Navigator.of(context).pop<DateChoice>((date: null)),
            ),
        ],
      ),
    );
  }
}

/// The durations offered, in minutes (D18, as Todoist's).
const durationChoices = [15, 30, 45, 60, 90, 120, 180, 240];

/// Asks how long a task with a time lasts: none, or one of
/// [durationChoices] (or [current]); null where the person changed their
/// mind.
Future<({Duration? duration})?> _pickDuration(
  BuildContext context,
  Duration? current,
) => showAdaptiveSheet<({Duration? duration})>(
  context,
  builder: (context) {
    final l10n = AppLocalizations.of(context);
    final offered = {
      ...durationChoices,
      ?current?.inMinutes,
    }.toList()..sort();
    Widget option(Duration? duration, String label) => ListTile(
      title: Text(label),
      trailing: duration == current ? const Icon(LucideIcons.check) : null,
      onTap: () => Navigator.of(
        context,
      ).pop<({Duration? duration})>((duration: duration)),
    );
    return SheetScaffold(
      title: l10n.durationTitle,
      body: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          option(null, l10n.durationNone),
          for (final minutes in offered)
            option(
              Duration(minutes: minutes),
              durationText(l10n, Duration(minutes: minutes)),
            ),
        ],
      ),
    );
  },
);
