import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_enhydra_flutter/l10n/app_localizations.dart';
import 'package:halkyone_enhydra_flutter/src/core/privacy/keys_missing.dart';
import 'package:halkyone_enhydra_flutter/src/feature/practice/widget/practice_texts.dart';
import 'package:halkyone_enhydra_flutter/src/feature/settings/model/enhydra_settings.dart';
import 'package:halkyone_enhydra_flutter/src/feature/sitting/bloc/practice_cubit.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// Settings' *Sitting* (ADR 0038, D11): the bell, whether a sitting starts
/// with it, how often it rings between, whether the screen stays on, and
/// the silent timer's length; kept in the person's sealed settings, on
/// every device.
class const SittingSettingsCard({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final settings = context.select<PracticeCubit, EnhydraSettings>(
      (cubit) => cubit.state.settings,
    );
    String interval(int minutes) =>
        minutes == 0 ? l10n.intervalNone : l10n.intervalEvery(minutes);
    final timer = settings.timerMinutes;
    return _Card(
      title: l10n.settingsSitting,
      children: [
        ListTile(
          leading: const Icon(LucideIcons.bellRing),
          title: Text(l10n.bellTitle),
          subtitle: Text(bellText(l10n, settings.bell)),
          onTap: () async {
            final picked = await _pick<Bell>(
              context,
              l10n.bellTitle,
              Bell.values,
              settings.bell,
              (bell) => bellText(l10n, bell),
            );
            if (picked case (:final value) when context.mounted) {
              await _write(context, settings.copyWith(bell: value));
            }
          },
        ),
        SwitchListTile(
          secondary: const Icon(LucideIcons.bell),
          title: Text(l10n.startBellTitle),
          value: settings.startBell,
          onChanged: (on) => _write(context, settings.copyWith(startBell: on)),
        ),
        ListTile(
          leading: const Icon(LucideIcons.repeat),
          title: Text(l10n.intervalTitle),
          subtitle: Text(interval(settings.intervalMinutes)),
          onTap: () async {
            final picked = await _pick<int>(
              context,
              l10n.intervalTitle,
              EnhydraSettings.intervalChoices,
              settings.intervalMinutes,
              interval,
            );
            if (picked case (:final value) when context.mounted) {
              await _write(context, settings.copyWith(intervalMinutes: value));
            }
          },
        ),
        SwitchListTile(
          secondary: const Icon(LucideIcons.sunMedium),
          title: ExplainedTitle(
            l10n.keepScreenOnTitle,
            help: l10n.keepScreenOnHint,
          ),
          value: settings.keepScreenOn,
          onChanged: (on) =>
              _write(context, settings.copyWith(keepScreenOn: on)),
        ),
        ListTile(
          leading: const Icon(LucideIcons.timer),
          title: Text(l10n.timerLengthTitle),
          // Under its title, as Learn's steppers stand: it needs the width.
          subtitle: Padding(
            padding: const EdgeInsets.only(top: 8),
            child: CountStepper(
              value: '$timer',
              number: timer,
              suffix: l10n.minutesUnit,
              onFewer: timer > EnhydraSettings.minTimerMinutes
                  ? () => _write(
                      context,
                      settings.copyWith(timerMinutes: timer - 1),
                    )
                  : null,
              onMore: timer < EnhydraSettings.maxTimerMinutes
                  ? () => _write(
                      context,
                      settings.copyWith(timerMinutes: timer + 1),
                    )
                  : null,
              onTyped: (minutes) => _write(
                context,
                settings.copyWith(
                  timerMinutes: minutes.clamp(
                    EnhydraSettings.minTimerMinutes,
                    EnhydraSettings.maxTimerMinutes,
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

/// Settings' *Practice* (D8, D11): whether the days in a row show.
class const PracticeSettingsCard({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final settings = context.select<PracticeCubit, EnhydraSettings>(
      (cubit) => cubit.state.settings,
    );
    return _Card(
      title: l10n.settingsPractice,
      children: [
        SwitchListTile(
          secondary: const Icon(LucideIcons.flame),
          title: ExplainedTitle(
            l10n.showStreakTitle,
            help: l10n.showStreakHint,
          ),
          value: settings.showStreak,
          onChanged: (on) => _write(context, settings.copyWith(showStreak: on)),
        ),
      ],
    );
  }
}

/// Settings' *Journal* (D14): whether Today asks for last night's dream in
/// the morning.
class const JournalSettingsCard({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final settings = context.select<PracticeCubit, EnhydraSettings>(
      (cubit) => cubit.state.settings,
    );
    return _Card(
      title: l10n.settingsJournal,
      children: [
        SwitchListTile(
          secondary: const Icon(LucideIcons.sunrise),
          title: ExplainedTitle(
            l10n.dreamPromptTitle,
            help: l10n.dreamPromptHint,
          ),
          value: settings.dreamPrompt,
          onChanged: (on) =>
              _write(context, settings.copyWith(dreamPrompt: on)),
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
Future<void> _write(BuildContext context, EnhydraSettings settings) async {
  final l10n = AppLocalizations.of(context);
  final messenger = ScaffoldMessenger.of(context);
  try {
    await context.read<PracticeCubit>().writeSettings(settings);
  } on KeysMissing {
    messenger.showSnackBar(SnackBar(content: Text(l10n.keysMissing)));
  }
}

/// Asks for one of [values], [current] ticked; none where it was closed.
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
