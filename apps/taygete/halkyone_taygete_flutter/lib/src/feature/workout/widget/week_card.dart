import 'package:clock/clock.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_taygete_flutter/l10n/app_localizations.dart';
import 'package:halkyone_taygete_flutter/src/feature/day/widget/day_texts.dart';
import 'package:halkyone_taygete_flutter/src/feature/workout/bloc/workouts_cubit.dart';
import 'package:halkyone_taygete_flutter/src/feature/workout/data/week_summary.dart';
import 'package:halkyone_taygete_flutter/src/feature/workout/widget/workout_texts.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

/// This week above Home's workouts (ADR 0030, D60), as Strava's: the time
/// trained, the distance and the workouts, and a strip of its seven days,
/// each as tall as the time trained on it, from the day the person's weeks
/// start on in their language.
class const WeekCard({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toString();
    final theme = Theme.of(context);
    // Material's index counts from Sunday, 0; DateTime's from Monday, 1.
    final sunday0 = MaterialLocalizations.of(context).firstDayOfWeekIndex;
    final workouts = context.select<WorkoutsCubit, WeekSummary>(
      (cubit) => weekSummary(
        [
          for (final workout in cubit.state.visible) ?workout.content,
        ],
        now: clock.now(),
        firstDay: sunday0 == 0 ? DateTime.sunday : sunday0,
      ),
    );
    final time = workouts.time;
    // Nothing to sum up before the first workout, which Home's message is
    // about.
    if (context.select<WorkoutsCubit, bool>(
      (cubit) => cubit.state.visible.isEmpty,
    )) {
      return const SizedBox.shrink();
    }
    return SectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l10n.homeWeekTitle,
            style: theme.textTheme.titleSmall?.copyWith(
              color: theme.colorScheme.primary,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              _Figure(
                label: l10n.homeWeekTime,
                value: hoursMinutes(l10n, time),
              ),
              _Figure(
                label: l10n.homeWeekDistance,
                value: distanceText(l10n, locale, workouts.metres),
              ),
              _Figure(
                label: l10n.homeWeekWorkouts,
                value: '${workouts.count}',
              ),
            ],
          ),
          const SizedBox(height: 16),
          _DayStrip(workouts),
        ],
      ),
    );
  }
}

class const _Figure({required final String label, required final String value})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: theme.textTheme.labelMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          Text(
            value,
            style: theme.textTheme.titleLarge?.copyWith(
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

/// The week's days, a bar each as tall as the time trained on it against
/// the longest, its weekday's letter below, today's marked.
class const _DayStrip(final WeekSummary week) extends StatelessWidget {
  static const double _height = 40;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final letter = DateFormat.EEEEE(
      Localizations.localeOf(context).toString(),
    );
    final longest = week.longestDay.inSeconds;
    return Row(
      children: [
        for (final (index, day) in week.days.indexed)
          Expanded(
            child: Column(
              children: [
                SizedBox(
                  height: _height,
                  child: Align(
                    alignment: Alignment.bottomCenter,
                    child: Container(
                      width: 12,
                      height: longest == 0 || day.time == Duration.zero
                          ? 4
                          : 4 + (_height - 4) * day.time.inSeconds / longest,
                      decoration: BoxDecoration(
                        color: day.time == Duration.zero
                            ? scheme.surfaceContainerHighest
                            : scheme.primary,
                        borderRadius: BorderRadius.circular(6),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  letter.format(
                    week.start.add(Duration(days: index, hours: 12)),
                  ),
                  style: theme.textTheme.labelMedium?.copyWith(
                    fontWeight: index == week.today ? FontWeight.w700 : null,
                    color: index == week.today
                        ? scheme.primary
                        : scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
