import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_taygete_flutter/l10n/app_localizations.dart';
import 'package:halkyone_taygete_flutter/src/app/taygete_dependencies.dart';
import 'package:halkyone_taygete_flutter/src/feature/movement/bloc/movement_cubit.dart';
import 'package:halkyone_taygete_flutter/src/feature/movement/model/movement_settings.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

/// The notifications' words for [settings], in [l10n]'s language (D4).
MovementTexts movementTexts(
  AppLocalizations l10n,
  MovementSettings settings,
) => MovementTexts(
  channel: l10n.movementChannel,
  remindTitle: l10n.movementRemindTitle,
  remindText: l10n.movementRemindText(settings.idleMinutes),
  walkingTitle: l10n.movementWalkingTitle,
  runningTitle: l10n.movementRunningTitle,
  suggestText: l10n.movementSuggestText,
);

/// Opens Moving more, from Settings (ADR 0037, D3).
Future<void> openMovementScreen(BuildContext context) {
  final movement = PersonScope.of<TaygetePerson>(context).movement!;
  return Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (context) => BlocProvider(
        create: (context) => MovementCubit(movement)..open(),
        child: const MovementScreen(),
      ),
    ),
  );
}

/// Reminders to move and suggested workouts (ADR 0037): each on its own
/// switch, the reminder's idle time, hours, break and days.
class const MovementScreen({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final locale = Localizations.localeOf(context).toString();
    final state = context.watch<MovementCubit>().state;
    final settings = state.settings;
    final usable = state.available ?? false;
    void change(MovementSettings changed) => unawaited(
      context.read<MovementCubit>().change(
        changed,
        movementTexts(l10n, changed),
      ),
    );
    String time(int minutes) => DateFormat.Hm(
      locale,
    ).format(DateTime(2000, 1, 1, minutes ~/ 60, minutes % 60));
    Future<int?> pick(int minutes) async {
      final picked = await showTimePicker(
        context: context,
        initialTime: TimeOfDay(hour: minutes ~/ 60, minute: minutes % 60),
      );
      return picked == null ? null : picked.hour * 60 + picked.minute;
    }

    final muted = theme.textTheme.bodyMedium?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    // Monday 2 Nov 2026 onwards, for the days' short names.
    String day(int weekday) =>
        DateFormat.E(locale).format(DateTime(2026, 11, 1 + weekday));
    return Scaffold(
      appBar: AppBar(title: Text(l10n.movementTitle)),
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: readableContentMaxWidth),
          child: ListView(
            padding: const EdgeInsets.all(12),
            children: [
              if (state.available == false)
                Padding(
                  padding: const EdgeInsets.all(8),
                  child: Text(l10n.movementUnavailable),
                ),
              if (state.refused)
                Padding(
                  padding: const EdgeInsets.all(8),
                  child: Text(
                    l10n.movementRefused,
                    style: TextStyle(color: theme.colorScheme.error),
                  ),
                ),
              SectionCard(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SwitchListTile(
                      title: ExplainedTitle(
                        l10n.movementRemind,
                        help: l10n.movementRemindHint,
                      ),
                      value: settings.remind,
                      onChanged: usable
                          ? (on) => change(settings.copyWith(remind: on))
                          : null,
                    ),
                    if (settings.remind) ...[
                      ListTile(
                        title: Text(l10n.movementIdle),
                        trailing: DropdownButton<int>(
                          value: settings.idleMinutes,
                          items: [
                            for (final minutes in MovementSettings.idleChoices)
                              DropdownMenuItem(
                                value: minutes,
                                child: Text(l10n.movementIdleMinutes(minutes)),
                              ),
                          ],
                          onChanged: (minutes) => change(
                            settings.copyWith(idleMinutes: minutes),
                          ),
                        ),
                      ),
                      _Range(
                        title: l10n.movementHours,
                        from: time(settings.from),
                        until: time(settings.until),
                        onFrom: () async {
                          if (await pick(settings.from) case final from?) {
                            change(settings.copyWith(from: from));
                          }
                        },
                        onUntil: () async {
                          if (await pick(settings.until) case final until?) {
                            change(settings.copyWith(until: until));
                          }
                        },
                      ),
                      _Range(
                        title: l10n.movementBreak,
                        subtitle: l10n.movementBreakHint,
                        from: time(settings.breakFrom),
                        until: time(settings.breakUntil),
                        onFrom: () async {
                          if (await pick(settings.breakFrom) case final from?) {
                            change(settings.copyWith(breakFrom: from));
                          }
                        },
                        onUntil: () async {
                          if (await pick(settings.breakUntil)
                              case final until?) {
                            change(settings.copyWith(breakUntil: until));
                          }
                        },
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              l10n.movementDays,
                              style: theme.textTheme.titleSmall,
                            ),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                for (var weekday = 1; weekday <= 7; weekday++)
                                  FilterChip(
                                    label: Text(day(weekday)),
                                    selected: settings.days.contains(weekday),
                                    onSelected: (on) => change(
                                      settings.copyWith(
                                        days: on
                                            ? {...settings.days, weekday}
                                            : ({...settings.days}
                                                ..remove(weekday)),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 12),
              SectionCard(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: SwitchListTile(
                  title: ExplainedTitle(
                    l10n.movementSuggest,
                    help: l10n.movementSuggestHint,
                  ),
                  value: settings.suggest,
                  onChanged: usable
                      ? (on) => change(settings.copyWith(suggest: on))
                      : null,
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: Text(l10n.movementLate, style: muted),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A span of the day: its start and its end, each tapped to change.
class const _Range({
  required final String title,
  final String? subtitle,
  required final String from,
  required final String until,
  required final VoidCallback onFrom,
  required final VoidCallback onUntil,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return ListTile(
      title: Text(title),
      subtitle: subtitle == null ? null : Text(subtitle!),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextButton(onPressed: onFrom, child: Text(from)),
          const Text('–'),
          TextButton(onPressed: onUntil, child: Text(until)),
        ],
      ),
    );
  }
}
