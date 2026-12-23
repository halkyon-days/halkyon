import 'package:clock/clock.dart';
import 'package:halkyone_myrmex_flutter/l10n/app_localizations.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/model/task.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/widget/task_texts.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// The reminders offered, in minutes before a task's time.
const reminderChoices = [0, 5, 10, 15, 30, 60, 120, 1440];

/// [before] minutes ahead of a task's time, in words: "At its time", "30
/// minutes before", "1 day before".
String reminderText(AppLocalizations l10n, int before) => switch (before) {
  0 => l10n.reminderAtTime,
  _ when before % 1440 == 0 => l10n.reminderDaysBefore(before ~/ 1440),
  _ when before % 60 == 0 => l10n.reminderHoursBefore(before ~/ 60),
  _ => l10n.reminderMinutesBefore(before),
};

/// A reminder at a time of its own (D18) in words: its day as a task's row
/// names it, and its time.
String reminderTimeText(BuildContext context, ReminderTime at, Day today) =>
    dateText(context, TaskDate(at.day, time: at.time), today);

/// A task's reminders as its sheet lists them: those before its time, then
/// those at times of their own.
String remindersText(
  BuildContext context,
  TaskContent content,
  Day today,
) {
  final l10n = AppLocalizations.of(context);
  final texts = [
    if (content.date?.time != null)
      for (final before in content.reminders) reminderText(l10n, before),
    for (final at in content.reminderTimes)
      reminderTimeText(context, at, today),
  ];
  return texts.isEmpty ? l10n.remindersNone : texts.join(', ');
}

/// A task's reminders chosen: minutes `before` its time, and `at` times of
/// their own (D18).
typedef ReminderChoice = ({List<int> before, List<ReminderTime> at});

/// Asks which reminders a task has (ADR 0033, D5, D8, D18): so long before
/// its time where it has one ([timed]), from [before], and at times of
/// their own, from [at], each added from a day (the task's [day] at first)
/// and a time; null where the person changed their mind.
Future<ReminderChoice?> pickReminders(
  BuildContext context, {
  required List<int> before,
  required List<ReminderTime> at,
  required bool timed,
  Day? day,
}) => showAdaptiveSheet<ReminderChoice>(
  context,
  builder: (context) =>
      _ReminderSheet(before: before, at: at, timed: timed, day: day),
);

class const _ReminderSheet({
  required final List<int> before,
  required final List<ReminderTime> at,
  required final bool timed,
  required final Day? day,
}) extends StatefulWidget {
  @override
  State<_ReminderSheet> createState() => _ReminderSheetState();
}

class _ReminderSheetState() extends State<_ReminderSheet> {
  late final Set<int> _chosen = {...widget.before};
  late final Set<ReminderTime> _at = {...widget.at};

  Future<void> _addTime() async {
    final today = Day.of(clock.now());
    final day = widget.day ?? today;
    final picked = await showDatePicker(
      context: context,
      initialDate: (day < today ? today : day).toDate(),
      firstDate: today.toDate(),
      lastDate: DateTime(today.year + 20),
    );
    if (picked == null || !mounted) {
      return;
    }
    final time = await showTimePicker(
      context: context,
      initialTime: const TimeOfDay(hour: 9, minute: 0),
    );
    if (time != null) {
      setState(
        () =>
            _at.add(ReminderTime(Day.of(picked), time.hour * 60 + time.minute)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final today = Day.of(clock.now());
    final offered = {...reminderChoices, ...widget.before}.toList()..sort();
    final times = _at.toList()..sort();
    return SheetScaffold(
      title: l10n.remindersTitle,
      footer: Padding(
        padding: const EdgeInsets.all(16),
        child: Align(
          alignment: Alignment.centerRight,
          child: FilledButton(
            onPressed: () => Navigator.of(context).pop<ReminderChoice>((
              before: widget.timed ? ([..._chosen]..sort()) : widget.before,
              at: times,
            )),
            child: Text(l10n.save),
          ),
        ),
      ),
      body: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (widget.timed)
            for (final before in offered)
              CheckboxListTile(
                title: Text(reminderText(l10n, before)),
                value: _chosen.contains(before),
                onChanged: (on) => setState(
                  () => on! ? _chosen.add(before) : _chosen.remove(before),
                ),
              ),
          if (widget.timed) const Divider(),
          for (final at in times)
            ListTile(
              leading: const Icon(LucideIcons.alarmClock),
              title: Text(reminderTimeText(context, at, today)),
              trailing: IconButton(
                tooltip: l10n.reminderRemove,
                icon: const Icon(LucideIcons.x),
                onPressed: () => setState(() => _at.remove(at)),
              ),
            ),
          ListTile(
            leading: const Icon(LucideIcons.alarmClockPlus),
            title: Text(l10n.reminderAddTime),
            onTap: _addTime,
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: Text(
              l10n.remindersOnThisDevice,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
        ],
      ),
    );
  }
}
