import 'package:clock/clock.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_taygete_flutter/l10n/app_localizations.dart';
import 'package:halkyone_taygete_flutter/src/feature/day/widget/day_texts.dart';
import 'package:halkyone_taygete_flutter/src/feature/recording/widget/recording_texts.dart';
import 'package:halkyone_taygete_flutter/src/feature/workout/bloc/workouts_cubit.dart';
import 'package:halkyone_taygete_flutter/src/feature/workout/data/week_summary.dart';
import 'package:halkyone_taygete_flutter/src/feature/workout/model/workout.dart';
import 'package:halkyone_taygete_flutter/src/feature/workout/widget/workout_texts.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

List<WorkoutContent> _opened(WorkoutsCubit cubit) => [
  for (final workout in cubit.state.visible) ?workout.content,
];

/// The last 12 weeks' time trained as bars on Profile (ADR 0030, D60), as
/// Strava's: the week tapped, this one at first, with its time, distance and
/// workouts beneath; weeks starting on the day the person's language starts
/// them on, as Home's [weekSummary].
class const WeeksCard({super.key}) extends StatefulWidget {
  @override
  State<WeeksCard> createState() => _WeeksCardState();
}

class _WeeksCardState() extends State<WeeksCard> {
  static const double _height = 64;

  /// The week chosen, from the oldest; null for this one.
  int? _chosen;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toString();
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    // Material's index counts from Sunday, 0; DateTime's from Monday, 1.
    final sunday0 = MaterialLocalizations.of(context).firstDayOfWeekIndex;
    final weeks = context.select<WorkoutsCubit, List<WeekSummary>>(
      (cubit) => weeksBack(
        _opened(cubit),
        now: clock.now(),
        firstDay: sunday0 == 0 ? DateTime.sunday : sunday0,
      ),
    );
    final chosen = _chosen ?? weeks.length - 1;
    final week = weeks[chosen];
    final longest = weeks.fold(
      Duration.zero,
      (longest, week) => week.time > longest ? week.time : longest,
    );
    return SectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l10n.profileWeeksTitle,
            style: theme.textTheme.titleSmall?.copyWith(color: scheme.primary),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: _height,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (final (index, week) in weeks.indexed)
                  Expanded(
                    child: Semantics(
                      button: true,
                      selected: index == chosen,
                      label: l10n.profileWeekOf(
                        DateFormat.MMMd(locale).format(week.start),
                      ),
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => setState(() => _chosen = index),
                        child: Align(
                          alignment: Alignment.bottomCenter,
                          child: Container(
                            width: 12,
                            height: longest == Duration.zero
                                ? 4
                                : 4 +
                                      (_height - 4) *
                                          week.time.inSeconds /
                                          longest.inSeconds,
                            decoration: BoxDecoration(
                              color: switch ((index == chosen, week.time)) {
                                (true, _) => scheme.primary,
                                (false, Duration.zero) =>
                                  scheme.surfaceContainerHighest,
                                (false, _) => scheme.primary.withValues(
                                  alpha: 0.4,
                                ),
                              },
                              borderRadius: BorderRadius.circular(6),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Text(
            chosen == weeks.length - 1
                ? l10n.homeWeekTitle
                : l10n.profileWeekOf(
                    DateFormat.MMMd(locale).format(week.start),
                  ),
            style: theme.textTheme.labelMedium?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
          Text(
            [
              hoursMinutes(l10n, week.time),
              if (week.metres > 0) distanceText(l10n, locale, week.metres),
              l10n.profileWorkouts(week.count),
            ].join(' · '),
            style: theme.textTheme.titleMedium?.copyWith(
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

/// This calendar year on Profile (ADR 0030, D60): for each activity trained
/// in it, its workouts, time and distance, the most trained first.
class const YearCard({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toString();
    final theme = Theme.of(context);
    final year = context.select<WorkoutsCubit, YearSummary>(
      (cubit) => yearSummary(_opened(cubit), now: clock.now()),
    );
    return SectionCard(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
            child: Text(
              '${year.year}',
              style: theme.textTheme.titleSmall?.copyWith(
                color: theme.colorScheme.primary,
              ),
            ),
          ),
          if (year.activities.isEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
              child: Text(l10n.profileYearEmpty),
            ),
          for (final total in year.activities)
            ListTile(
              leading: Icon(activityIcon(total.activity)),
              title: Text(activityName(l10n, total.activity)),
              subtitle: Text(
                [
                  l10n.profileWorkouts(total.count),
                  hoursMinutes(l10n, total.time),
                  if (total.metres > 0)
                    distanceText(l10n, locale, total.metres),
                ].join(' · '),
              ),
            ),
        ],
      ),
    );
  }
}
