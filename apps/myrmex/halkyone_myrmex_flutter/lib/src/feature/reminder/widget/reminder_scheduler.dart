import 'dart:async';

import 'package:clock/clock.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_myrmex_flutter/l10n/app_localizations.dart';
import 'package:halkyone_myrmex_flutter/src/app/myrmex_dependencies.dart';
import 'package:halkyone_myrmex_flutter/src/feature/location/model/location_plan.dart';
import 'package:halkyone_myrmex_flutter/src/feature/reminder/model/reminder_plan.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/bloc/myrmex_cubit.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/model/task.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/widget/task_texts.dart';
import 'package:material_ui/material_ui.dart';

/// Keeps the device's reminders in step with the person's tasks (ADR 0033,
/// D5): planned again whenever the tasks change, here or through sync,
/// when the app comes back to the front, and every few hours as the
/// planned weeks move on; handed to the system only where the plan, or how
/// long a reminder is snoozed for (D4), changed. Where the plan holds a
/// reminder, the person is asked to let the app notify (D31,
/// `NotificationAccess`). The places its tasks remind at go the same way to
/// `LocationReminderGateway` (D32), asking nothing: that is asked as a person
/// chooses such a reminder.
class const ReminderScheduler({required final Widget child, super.key})
    extends StatefulWidget {
  @override
  State<ReminderScheduler> createState() => _ReminderSchedulerState();
}

class _ReminderSchedulerState() extends State<ReminderScheduler> {
  List<PlannedReminder>? _planned;
  List<LocationWatch>? _watched;
  int? _snooze;
  Locale? _locale;
  Timer? _timer;
  AppLifecycleListener? _lifecycle;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(hours: 6), (_) => _plan());
    _lifecycle = AppLifecycleListener(onResume: _plan);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Words in another language: the same plan, said anew.
    final locale = Localizations.localeOf(context);
    if (locale != _locale) {
      _locale = locale;
      _planned = null;
      _watched = null;
      _plan();
    }
  }

  void _plan() {
    final state = context.read<MyrmexCubit>().state;
    if (!state.loaded) {
      return;
    }
    final tasks = [
      for (final task in state.tasks) StoredTask(task.id, task.content),
    ];
    final watching = _watch(tasks);
    final plan = planReminders(tasks, now: clock.now());
    // Asked to notify wherever the reminders came from (D31): typed, added
    // by the automatic reminder, chosen in a sheet or synced, or at a place
    // (D32); and read again as the app comes back, from the system's
    // settings perhaps.
    unawaited(
      PersonScope.of<MyrmexPerson>(
        context,
      ).notifications.planned(any: plan.isNotEmpty || watching),
    );
    final snooze = state.settings.reminders.snooze;
    if (listEquals(plan, _planned) && snooze == _snooze) {
      return;
    }
    _planned = plan;
    _snooze = snooze;
    final l10n = AppLocalizations.of(context);
    unawaited(
      PersonScope.of<MyrmexPerson>(context).reminders.replace(
        [
          for (final reminder in plan)
            (
              id: reminder.id,
              at: reminder.at,
              title: reminder.title,
              taskId: reminder.taskId,
              body: switch (reminder.time) {
                final time? => l10n.reminderDue(timeText(context, time)),
                null => l10n.reminderBody,
              },
            ),
        ],
        channel: l10n.remindersChannel,
        snooze: (minutes: snooze, label: l10n.reminderSnooze(snooze)),
      ),
    );
  }

  /// Hands the places [tasks] remind at to the device, where they changed;
  /// whether there are any.
  bool _watch(List<StoredTask> tasks) {
    final l10n = AppLocalizations.of(context);
    final myrmex = PersonScope.of<MyrmexPerson>(context);
    final watches = [
      for (final watch in planLocationWatches(tasks))
        watch.saying(
          watch.arrive
              ? l10n.locationArrived(watch.name)
              : l10n.locationLeft(watch.name),
        ),
    ];
    unawaited(myrmex.locationAccess.planned(any: watches.isNotEmpty));
    if (!listEquals(watches, _watched)) {
      _watched = watches;
      unawaited(
        myrmex.locationReminders.replace(
          watches,
          channel: l10n.remindersChannel,
          watching: l10n.locationWatching,
          watchingChannel: l10n.locationWatchingChannel,
        ),
      );
    }
    return watches.isNotEmpty;
  }

  @override
  void dispose() {
    _timer?.cancel();
    _lifecycle?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => BlocListener<MyrmexCubit, MyrmexState>(
    listenWhen: (before, after) =>
        before.loaded != after.loaded ||
        !identical(before.tasks, after.tasks) ||
        before.settings.reminders != after.settings.reminders,
    listener: (context, state) => _plan(),
    child: widget.child,
  );
}
