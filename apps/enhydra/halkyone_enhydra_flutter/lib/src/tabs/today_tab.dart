import 'package:clock/clock.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_enhydra_flutter/l10n/app_localizations.dart';
import 'package:halkyone_enhydra_flutter/src/app/enhydra_dependencies.dart';
import 'package:halkyone_enhydra_flutter/src/app/enhydra_paths.dart';
import 'package:halkyone_enhydra_flutter/src/feature/journal/bloc/journal_cubit.dart';
import 'package:halkyone_enhydra_flutter/src/feature/journal/model/journal.dart';
import 'package:halkyone_enhydra_flutter/src/feature/library/bloc/library_cubit.dart';
import 'package:halkyone_enhydra_flutter/src/feature/library/model/library.dart';
import 'package:halkyone_enhydra_flutter/src/feature/library/widget/library_widgets.dart';
import 'package:halkyone_enhydra_flutter/src/feature/practice/model/practice.dart';
import 'package:halkyone_enhydra_flutter/src/feature/sitting/bloc/practice_cubit.dart';
import 'package:halkyone_enhydra_flutter/src/feature/sitting/bloc/sitting_cubit.dart';
import 'package:halkyone_enhydra_flutter/src/feature/sitting/model/sitting.dart';
import 'package:halkyone_enhydra_flutter/src/feature/sitting/widget/practice_widgets.dart';
import 'package:halkyone_enhydra_flutter/src/settings/settings_screen.dart';
import 'package:halkyone_enhydra_flutter/src/tabs/tab_screen.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// The lengths Today offers to sit now, in minutes, beside the timer's own.
const sitNowLengths = [5, 10, 20];

/// Today (ADR 0038, D9), where the app opens: a greeting by the time of
/// day; in the morning, while last night has no dream, a card to write it
/// down (D14, unless switched off in Settings); *Sit now*, the silent timer at a few lengths and the person's own;
/// the practice of the day; this week with the days in a row; the
/// favourites; and what was sat last. The cog leads to Settings.
class const TodayTab({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final state = context.watch<PracticeCubit>().state;
    final journal = context.watch<JournalCubit>().state;
    final settings = state.settings;
    final today = dayOf(clock.now());
    final lengths = {...sitNowLengths, settings.timerMinutes}.toList()..sort();
    final favourites = [
      for (final id in settings.favourites) ?practiceById(id),
    ];
    // The library's among them, while the library has them (D16).
    final library = context.watch<LibraryCubit>().state.catalogue;
    final libraryFavourites = [
      for (final id in settings.libraryFavourites) ?library.itemById(id),
    ];
    return TabScreen(
      title: l10n.shellTabToday,
      actions: const [SettingsButton()],
      body: CardColumn(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 8, 4, 0),
            child: Text(
              _greeting(l10n, clock.now().hour),
              style: theme.textTheme.headlineSmall,
            ),
          ),
          if (journal.loaded &&
              dreamPromptDue(
                now: clock.now(),
                on: settings.dreamPrompt,
                dreams: [for (final stored in journal.dreams) stored.dream],
              ))
            const _DreamPrompt(),
          SectionCard(
            padding: const EdgeInsets.only(bottom: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                CardHeading(l10n.todaySitNow),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Text(
                    l10n.todaySitNowHint,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final minutes in lengths)
                        ActionChip(
                          avatar: const Icon(LucideIcons.timer),
                          label: Text(l10n.minutes(minutes)),
                          onPressed: () => startSitting(
                            context,
                            SittingPlan(minutes: minutes),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 8, 4, 0),
            child: Text(
              l10n.todayPracticeOfDay,
              style: theme.textTheme.titleMedium,
            ),
          ),
          PracticeCard(practiceOfDay(today)),
          const WeekCard(),
          SectionCard(
            padding: const EdgeInsets.only(bottom: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                CardHeading(l10n.favouritesTitle),
                if (favourites.isEmpty && libraryFavourites.isEmpty)
                  _None(l10n.favouritesNone)
                else ...[
                  for (final practice in favourites) PracticeTile(practice),
                  for (final item in libraryFavourites) LibraryItemTile(item),
                ],
              ],
            ),
          ),
          SectionCard(
            padding: const EdgeInsets.only(bottom: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                CardHeading(l10n.recentTitle),
                if (state.sittings.isEmpty)
                  _None(l10n.recentNone)
                else
                  for (final stored in state.sittings.take(3))
                    SittingTile(stored.sitting),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// The greeting at [hour] of the wall clock.
String _greeting(AppLocalizations l10n, int hour) => switch (hour) {
  >= 5 && < 12 => l10n.greetingMorning,
  >= 12 && < 18 => l10n.greetingAfternoon,
  >= 18 && < 23 => l10n.greetingEvening,
  _ => l10n.greetingNight,
};

/// The morning's gentle card (D14): last night's dream, to write down
/// before it fades, or where the device recognises speech to tell (*Speak
/// it*, D15), the new dream opening already listening.
class const _DreamPrompt() extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final speaks = PersonScope.of<EnhydraPerson>(context).speech.supported;
    return SectionCard(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: ListTile(
        leading: const Icon(LucideIcons.sunrise),
        title: Text(l10n.todayDreamPrompt),
        subtitle: Text(l10n.todayDreamPromptHint),
        trailing: speaks
            ? TextButton.icon(
                icon: const Icon(LucideIcons.mic),
                label: Text(l10n.todayDreamSpeak),
                onPressed: () => context.push(EnhydraPaths.spokenDream),
              )
            : const Icon(LucideIcons.notebookPen),
        onTap: () => context.push(EnhydraPaths.newDream),
      ),
    );
  }
}

/// What a card says while it holds nothing.
class const _None(final String text) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
      child: Text(
        text,
        style: theme.textTheme.bodyMedium?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
}
