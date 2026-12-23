import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_myrmex_flutter/l10n/app_localizations.dart';
import 'package:halkyone_myrmex_flutter/src/app/myrmex_dependencies.dart';
import 'package:halkyone_myrmex_flutter/src/core/privacy/myrmex_keys.dart';
import 'package:halkyone_myrmex_flutter/src/feature/location/model/task_location.dart';
import 'package:halkyone_myrmex_flutter/src/feature/location/widget/location_picker.dart';
import 'package:halkyone_myrmex_flutter/src/feature/reminder/model/snooze.dart';
import 'package:halkyone_myrmex_flutter/src/feature/reminder/widget/reminder_picker.dart';
import 'package:halkyone_myrmex_flutter/src/feature/settings/model/myrmex_settings.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/bloc/myrmex_cubit.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

/// The automatic reminders offered, minutes before a task's time.
const automaticReminderChoices = [0, 5, 10, 15, 30, 60];

/// Settings' *Tasks* (ADR 0033, D4): the weekday weeks start on (the
/// language's unless set), and whether a recurring task done opens its
/// sub-tasks again; kept in the person's sealed settings, on every device.
class const TaskSettingsCard({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toString();
    final settings = context.select<MyrmexCubit, MyrmexSettings>(
      (cubit) => cubit.state.settings,
    );
    final tasks = settings.tasks;
    // 2 Nov 2026 is a Monday: DateTime's weekday 1.
    String weekday(int day) =>
        DateFormat.EEEE(locale).format(DateTime(2026, 11, day + 1));
    return _Card(
      title: l10n.settingsTasks,
      children: [
        ListTile(
          leading: const Icon(LucideIcons.calendarDays),
          title: Text(l10n.weekStartTitle),
          subtitle: Text(
            switch (tasks.weekStart) {
              final day? => weekday(day),
              null => l10n.weekStartLanguage,
            },
          ),
          onTap: () async {
            final picked = await _pick<int?>(
              context,
              l10n.weekStartTitle,
              [null, for (var day = 1; day <= 7; day++) day],
              tasks.weekStart,
              (day) => day == null ? l10n.weekStartLanguage : weekday(day),
            );
            if (picked case (:final value) when context.mounted) {
              await _write(
                context,
                settings.copyWith(
                  tasks: tasks.copyWith(weekStart: () => value),
                ),
              );
            }
          },
        ),
        SwitchListTile(
          secondary: const Icon(LucideIcons.listRestart),
          title: ExplainedTitle(
            l10n.resetSubTasksTitle,
            help: l10n.resetSubTasksHint,
          ),
          value: tasks.resetSubTasks,
          onChanged: (on) => _write(
            context,
            settings.copyWith(tasks: tasks.copyWith(resetSubTasks: on)),
          ),
        ),
        const _CompletionSound(),
      ],
    );
  }
}

/// Whether a desktop chimes as a task is done (decided 10 Nov 2026): the
/// device's, whoever is signed in; nothing on a phone, which ticks.
class const _CompletionSound() extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final feedback = PersonScope.of<MyrmexPerson>(context).completionFeedback;
    if (!feedback.offersSound) {
      return const SizedBox.shrink();
    }
    return ListenableBuilder(
      listenable: feedback,
      builder: (context, _) => SwitchListTile(
        secondary: const Icon(LucideIcons.volume2),
        title: ExplainedTitle(
          l10n.completionSoundTitle,
          help: l10n.completionSoundHint,
        ),
        value: feedback.soundOn,
        onChanged: (on) => feedback.setSoundOn(on: on),
      ),
    );
  }
}

/// Settings' *Reminders* (D4): the automatic reminder a task given a time
/// gets where it has none of its own (none at first), and how long a
/// reminder is snoozed for from its notification; above them, while
/// reminders are planned and the device may not show them, that
/// notifications are off, with Turn on (D31).
class const ReminderSettingsCard({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final settings = context.select<MyrmexCubit, MyrmexSettings>(
      (cubit) => cubit.state.settings,
    );
    final reminders = settings.reminders;
    String automatic(int? minutes) => minutes == null
        ? l10n.automaticReminderNone
        : reminderText(l10n, minutes);
    return _Card(
      title: l10n.remindersTitle,
      children: [
        const _NotificationsOff(),
        const _LocationOff(),
        // Shown by the page itself (Halkyon's ADR 0046, D6).
        if (PersonScope.of<MyrmexPerson>(context).inBrowser)
          ListTile(
            leading: const Icon(LucideIcons.appWindow),
            title: Text(l10n.remindersInBrowser),
          ),
        ListTile(
          leading: const Icon(LucideIcons.alarmClockPlus),
          title: ExplainedTitle(
            l10n.automaticReminderTitle,
            help: l10n.automaticReminderHint,
          ),
          subtitle: Text(automatic(reminders.automatic)),
          onTap: () async {
            final picked = await _pick<int?>(
              context,
              l10n.automaticReminderTitle,
              [null, ...automaticReminderChoices],
              reminders.automatic,
              automatic,
            );
            if (picked case (:final value) when context.mounted) {
              await _write(
                context,
                settings.copyWith(
                  reminders: reminders.copyWith(automatic: () => value),
                ),
              );
            }
          },
        ),
        ListTile(
          leading: const Icon(LucideIcons.alarmClockOff),
          title: Text(l10n.snoozeTitle),
          subtitle: Text(l10n.snoozeMinutes(reminders.snooze)),
          onTap: () async {
            final picked = await _pick<int>(
              context,
              l10n.snoozeTitle,
              snoozeChoices,
              reminders.snooze,
              l10n.snoozeMinutes,
            );
            if (picked case (:final value) when context.mounted) {
              await _write(
                context,
                settings.copyWith(
                  reminders: reminders.copyWith(snooze: value),
                ),
              );
            }
          },
        ),
      ],
    );
  }
}

/// That notifications are off while reminders are planned (D31), with Turn
/// on: asked again, or where the system asks no more, its notification
/// settings of the app opened; nothing while they are on, or nothing is
/// planned.
class const _NotificationsOff() extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final notifications = PersonScope.of<MyrmexPerson>(context).notifications;
    return ListenableBuilder(
      listenable: notifications,
      builder: (context, _) {
        if (!notifications.off) {
          return const SizedBox.shrink();
        }
        final colors = Theme.of(context).colorScheme;
        return ListTile(
          leading: Icon(LucideIcons.bellOff, color: colors.error),
          title: Text(l10n.notificationsOffTitle),
          // A page can't open the browser's settings: says where they are.
          subtitle: Text(
            PersonScope.of<MyrmexPerson>(context).inBrowser
                ? l10n.notificationsOffHintBrowser
                : l10n.notificationsOffHint,
          ),
          trailing: FilledButton.tonal(
            onPressed: notifications.turnOn,
            child: Text(l10n.notificationsTurnOn),
          ),
        );
      },
    );
  }
}

/// Places planned that the device may not watch (ADR 0033, D32), as
/// [_NotificationsOff].
class const _LocationOff() extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final access = PersonScope.of<MyrmexPerson>(context).locationAccess;
    return ListenableBuilder(
      listenable: access,
      builder: (context, _) {
        if (!access.off) {
          return const SizedBox.shrink();
        }
        final colors = Theme.of(context).colorScheme;
        return ListTile(
          leading: Icon(LucideIcons.mapPinOff, color: colors.error),
          title: Text(l10n.locationOffTitle),
          subtitle: Text(l10n.locationOffHint),
          trailing: FilledButton.tonal(
            onPressed: access.turnOn,
            child: Text(l10n.notificationsTurnOn),
          ),
        );
      },
    );
  }
}

/// Settings' *Weather* (ADR 0033, D40): the place the forecast is for, a
/// place picked as a task's is, kept in the person's sealed settings; none:
/// each task's own place. Says so where the instance gives none, and
/// credits Open-Meteo as its licence asks.
class const WeatherSettingsCard({super.key}) extends StatefulWidget {
  @override
  State<WeatherSettingsCard> createState() => _WeatherSettingsCardState();
}

class _WeatherSettingsCardState() extends State<WeatherSettingsCard> {
  late final Future<bool> _offered = MyrmexDependencies.of(
    context,
  ).weather.offered();

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final settings = context.select<MyrmexCubit, MyrmexSettings>(
      (cubit) => cubit.state.settings,
    );
    final place = settings.weatherPlace;
    return _Card(
      title: l10n.weatherSettings,
      children: [
        FutureBuilder<bool>(
          future: _offered,
          builder: (context, offered) => offered.data == false
              ? ListTile(
                  leading: const Icon(LucideIcons.cloudOff),
                  title: Text(l10n.weatherOff),
                )
              : const SizedBox.shrink(),
        ),
        ListTile(
          leading: const Icon(LucideIcons.mapPin),
          title: ExplainedTitle(l10n.weatherPlace, help: l10n.weatherPlaceHelp),
          subtitle: Text(place?.name ?? l10n.weatherPlaceNone),
          trailing: place == null
              ? null
              : IconButton(
                  tooltip: l10n.weatherPlaceRemove,
                  icon: const Icon(LucideIcons.x),
                  onPressed: () => _write(
                    context,
                    settings.copyWith(weatherPlace: () => null),
                  ),
                ),
          onTap: () async {
            final picked = await showLocationPicker(context);
            if (picked != null && context.mounted) {
              await _write(
                context,
                settings.copyWith(
                  weatherPlace: () => TaskLocation(
                    name: picked.name,
                    lat: picked.lat,
                    lon: picked.lon,
                    address: picked.address,
                  ),
                ),
              );
            }
          },
        ),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: TextButton.icon(
              icon: const Icon(LucideIcons.externalLink, size: 16),
              label: Text(l10n.weatherBy),
              onPressed: () => launchUrl(
                Uri.https('open-meteo.com'),
                mode: LaunchMode.externalApplication,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// A group of Settings under its [title].
class const _Card({
  required final String title,
  required final List<Widget> children,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => SectionCard(
    padding: const EdgeInsets.symmetric(vertical: 8),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
          child: Text(title, style: Theme.of(context).textTheme.titleMedium),
        ),
        ...children,
      ],
    ),
  );
}

/// Keeps [settings], saying so where this device can't seal.
Future<void> _write(BuildContext context, MyrmexSettings settings) async {
  final l10n = AppLocalizations.of(context);
  final messenger = ScaffoldMessenger.of(context);
  try {
    await PersonScope.of<MyrmexPerson>(context).settings.write(settings);
  } on KeysMissing {
    messenger.showSnackBar(SnackBar(content: Text(l10n.keysMissing)));
  }
}

/// Asks for one of [values], [current] ticked; none where it was closed (a
/// record, so that a value of null can be picked).
Future<({T value})?> _pick<T>(
  BuildContext context,
  String title,
  List<T> values,
  T current,
  String Function(T value) text,
) => showDialog<({T value})>(
  context: context,
  builder: (context) => SimpleDialog(
    title: Text(title),
    children: [
      for (final value in values)
        ListTile(
          title: Text(text(value)),
          trailing: value == current ? const Icon(LucideIcons.check) : null,
          onTap: () => Navigator.of(context).pop((value: value)),
        ),
    ],
  ),
);
