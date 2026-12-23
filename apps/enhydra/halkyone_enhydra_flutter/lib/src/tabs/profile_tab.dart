import 'package:clock/clock.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_enhydra_flutter/l10n/app_localizations.dart';
import 'package:halkyone_enhydra_flutter/src/feature/journal/bloc/journal_cubit.dart';
import 'package:halkyone_enhydra_flutter/src/feature/journal/model/journal.dart';
import 'package:halkyone_enhydra_flutter/src/feature/sitting/bloc/practice_cubit.dart';
import 'package:halkyone_enhydra_flutter/src/feature/sitting/model/sitting.dart';
import 'package:halkyone_enhydra_flutter/src/feature/sitting/widget/practice_widgets.dart';
import 'package:halkyone_enhydra_flutter/src/settings/settings_screen.dart';
import 'package:halkyone_enhydra_flutter/src/tabs/tab_screen.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Profile (ADR 0038, D2, D8): every Halkyon app's ([HalkyonProfile],
/// decided 2026-11-02), the person's own tab first (their account, how
/// they sign in, their public profile), then *Practice*: the minutes,
/// sittings and days in all, this week with the days in a row, the
/// journal's dreams this month and lucid ones (D14, once it holds one), and
/// every sitting kept, each to delete. The cog leads to Settings.
class const ProfileTab({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => HalkyonProfile(
    actions: const [SettingsButton()],
    tabs: [
      ScreenTab(
        label: AppLocalizations.of(context).profileTabPractice,
        body: const _Practice(),
      ),
    ],
  );
}

class const _Practice() extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final state = context.watch<PracticeCubit>().state;
    final figures = figuresOf(context, state.sittings);
    final dreams = [
      for (final stored in context.watch<JournalCubit>().state.dreams)
        stored.dream,
    ];
    final journal = journalFigures(dreams, today: dayOf(clock.now()));
    return CardColumn(
      children: [
        SectionCard(
          child: Row(
            children: [
              _Figure(value: figures.minutes, label: l10n.figuresMinutes),
              _Figure(value: figures.sittings, label: l10n.figuresSittings),
              _Figure(value: figures.days, label: l10n.figuresDays),
            ],
          ),
        ),
        const WeekCard(),
        // The journal's two figures (D14), once it holds a dream.
        if (dreams.isNotEmpty)
          SectionCard(
            padding: const EdgeInsets.only(bottom: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                CardHeading(l10n.journalFiguresTitle),
                Row(
                  children: [
                    _Figure(
                      value: journal.thisMonth,
                      label: l10n.figuresDreamsThisMonth,
                    ),
                    _Figure(value: journal.lucid, label: l10n.figuresLucid),
                  ],
                ),
              ],
            ),
          ),
        SectionCard(
          padding: const EdgeInsets.only(bottom: 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              CardHeading(l10n.historyTitle),
              if (state.sittings.isEmpty)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                  child: Text(l10n.recentNone),
                ),
              for (final stored in state.sittings)
                SittingTile(
                  stored.sitting,
                  onDelete: () async {
                    final cubit = context.read<PracticeCubit>();
                    if (await confirmDestructiveAction(
                      context,
                      title: l10n.sittingDeleteTitle,
                      message: l10n.sittingDeleteMessage,
                      confirmLabel: l10n.sittingDelete,
                    )) {
                      await cubit.delete(stored.id);
                    }
                  },
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class const _Figure({required final int value, required final String label})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Expanded(
      child: Column(
        children: [
          Text('$value', style: theme.textTheme.headlineSmall),
          Text(
            label,
            style: theme.textTheme.labelMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}
