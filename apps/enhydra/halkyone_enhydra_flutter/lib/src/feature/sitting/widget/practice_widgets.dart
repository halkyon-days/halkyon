import 'dart:async';

import 'package:clock/clock.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:halkyone_enhydra_flutter/l10n/app_localizations.dart';
import 'package:halkyone_enhydra_flutter/src/app/enhydra_paths.dart';
import 'package:halkyone_enhydra_flutter/src/feature/library/bloc/library_cubit.dart';
import 'package:halkyone_enhydra_flutter/src/feature/library/model/library.dart';
import 'package:halkyone_enhydra_flutter/src/feature/library/model/library_catalogue.dart';
import 'package:halkyone_enhydra_flutter/src/feature/practice/model/practice.dart';
import 'package:halkyone_enhydra_flutter/src/feature/practice/widget/practice_texts.dart';
import 'package:halkyone_enhydra_flutter/src/feature/sitting/bloc/practice_cubit.dart';
import 'package:halkyone_enhydra_flutter/src/feature/sitting/bloc/sitting_cubit.dart';
import 'package:halkyone_enhydra_flutter/src/feature/sitting/model/practice_figures.dart';
import 'package:halkyone_enhydra_flutter/src/feature/sitting/model/sitting.dart';
import 'package:halkyone_enhydra_flutter/src/tabs/tab_screen.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// Starts sitting [plan], over the tabs (ADR 0038, D6).
void startSitting(BuildContext context, SittingPlan plan) =>
    unawaited(context.push(EnhydraPaths.sitting, extra: plan));

/// The figures of the person's practice today, by the language's weeks.
PracticeFigures figuresOf(BuildContext context, List<StoredSitting> sittings) {
  // Material counts weekdays from Sunday (0); DateTime from Monday (1).
  final first = MaterialLocalizations.of(context).firstDayOfWeekIndex;
  return practiceFigures(
    [for (final stored in sittings) stored.sitting],
    today: dayOf(clock.now()),
    firstWeekday: first == 0 ? DateTime.sunday : first,
  );
}

/// A practice as a row: its kind's icon, title and summary, opening its
/// page in Explore.
class const PracticeTile(final Practice practice, {super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final texts = practiceTexts(l10n, practice);
    return ListTile(
      leading: _KindBadge(practice.kind),
      title: Text(texts.title, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: Text(
        '${kindText(l10n, practice.kind)} · '
        '${practice.lengths.map(l10n.minutes).join(', ')}',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      trailing: const Icon(LucideIcons.chevronRight),
      onTap: () => context.go(EnhydraPaths.practice(practice.id)),
    );
  }
}

/// A practice as a card: Explore's and Today's practice of the day.
class const PracticeCard(final Practice practice, {super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final texts = practiceTexts(l10n, practice);
    return SectionCard(
      padding: EdgeInsets.zero,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => context.go(EnhydraPaths.practice(practice.id)),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              _KindBadge(practice.kind, size: 48),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      texts.title,
                      style: theme.textTheme.titleMedium,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      texts.summary,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${kindText(l10n, practice.kind)} · '
                      '${l10n.minutes(practice.lengths.first)}',
                      style: theme.textTheme.labelMedium,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class const _KindBadge(final PracticeKind kind, {final double size = 40})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: scheme.secondaryContainer,
        shape: BoxShape.circle,
      ),
      child: Icon(
        kindIcon(kind),
        size: size / 2,
        color: scheme.onSecondaryContainer,
      ),
    );
  }
}

/// This week's days, a dot each, filled where sat on, and the days in a
/// row where the person shows them (ADR 0038, D8).
class const WeekCard({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final state = context.watch<PracticeCubit>().state;
    final figures = figuresOf(context, state.sittings);
    final weekday = DateFormat.E(Localizations.localeOf(context).toString());
    return SectionCard(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          CardHeading(l10n.todayThisWeek),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                for (final (offset, sat) in figures.week.indexed)
                  _Day(
                    label: weekday.format(
                      figures.weekStart.add(Duration(days: offset)),
                    ),
                    sat: sat,
                  ),
              ],
            ),
          ),
          if (state.settings.showStreak)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  Icon(
                    LucideIcons.flame,
                    size: 20,
                    color: theme.colorScheme.primary,
                  ),
                  const SizedBox(width: 8),
                  // Wrapping where a language's words, or a large font,
                  // don't fit on one line.
                  Flexible(child: Text(l10n.streakDays(figures.streak))),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class const _Day({required final String label, required final bool sat})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      selected: sat,
      child: Column(
        children: [
          Container(
            width: 28,
            height: 28,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: sat ? scheme.primary : null,
              border: Border.all(color: sat ? scheme.primary : scheme.outline),
            ),
            child: sat
                ? Icon(LucideIcons.check, size: 16, color: scheme.onPrimary)
                : null,
          ),
          const SizedBox(height: 4),
          Text(label, style: Theme.of(context).textTheme.labelSmall),
        ],
      ),
    );
  }
}

/// A sitting kept, as a row: what was sat, when, and for how long; with
/// [onDelete], a button deleting it.
class const SittingTile(
  final Sitting sitting, {
  final VoidCallback? onDelete,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toString();
    final when = DateFormat.MMMd(
      locale,
    ).add_Hm().format(sitting.startedOnWallClock);
    final practice = switch (sitting.practiceId) {
      final id? => practiceById(id),
      null => null,
    };
    return ListTile(
      leading: Icon(switch ((practice, libraryItemIdOf(sitting.practiceId))) {
        (final practice?, _) => kindIcon(practice.kind),
        (_, _?) => LucideIcons.headphones,
        _ => LucideIcons.timer,
      }),
      title: Text(
        sittingTitle(
          l10n,
          sitting.practiceId,
          library: context.select<LibraryCubit, LibraryCatalogue>(
            (cubit) => cubit.state.catalogue,
          ),
        ),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      subtitle: Text(l10n.sittingRow(when, sitting.satSeconds ~/ 60)),
      trailing: switch (onDelete) {
        final delete? => IconButton(
          tooltip: l10n.sittingDelete,
          icon: const Icon(LucideIcons.trash2),
          onPressed: delete,
        ),
        null => null,
      },
    );
  }
}
