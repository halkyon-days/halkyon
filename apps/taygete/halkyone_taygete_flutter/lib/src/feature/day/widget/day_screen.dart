import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_taygete_flutter/l10n/app_localizations.dart';
import 'package:halkyone_taygete_flutter/src/app/taygete_dependencies.dart';
import 'package:halkyone_taygete_flutter/src/app/taygete_paths.dart';
import 'package:halkyone_taygete_flutter/src/feature/day/bloc/day_cubit.dart';
import 'package:halkyone_taygete_flutter/src/feature/day/model/day.dart';
import 'package:halkyone_taygete_flutter/src/feature/day/widget/day_texts.dart';
import 'package:halkyone_taygete_flutter/src/feature/day/widget/night_chart.dart';
import 'package:halkyone_taygete_flutter/src/feature/workout/widget/workout_chart.dart';
import 'package:halkyone_taygete_flutter/src/feature/workout/widget/workout_texts.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

/// Opens the page of the day [date], over the tabs (the developer's review
/// of 3 Nov 2026; in Profile until then, D60).
Future<void> openDayScreen(BuildContext context, DateTime date) =>
    context.push(TaygetePaths.day(date));

/// The page of the day [date], as the router builds it.
Widget dayPage(BuildContext context, DateTime date) {
  final taygete = PersonScope.of<TaygetePerson>(context);
  return BlocProvider(
    create: (context) => DayCubit(taygete.days, date)..open(),
    child: DayScreen(date: date),
  );
}

/// A day's page (ADR 0030, D37), a screen of its own over the tabs with the
/// way back at its top left, grouped in cards (D64): its figures and its
/// time in each class, its heart rate as a chart, the night that ended it
/// with its phases and rating, its Nightly Recharge, Polar's explanation of
/// it behind a question mark, and its skin temperature.
class const DayScreen({required final DateTime date, super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toString();
    final theme = Theme.of(context);
    return TopGradient(
      background: theme.colorScheme.surfaceContainerLow,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          systemOverlayStyle: TopGradient.overlayStyle(context),
          title: Text(dayTitle(locale, date)),
        ),
        body: BlocBuilder<DayCubit, DayState>(
          builder: (context, state) {
            if (!state.loaded) {
              return const Center(child: AppLoadingIndicator());
            }
            final day = state.day;
            final night = state.night;
            final recharge = day?.recharge?.known;
            final sections = [
              if (day != null)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _Figures(day),
                    if (day.times.isNotEmpty) ...[
                      const SizedBox(height: 16),
                      _Times(day),
                    ],
                  ],
                ),
              if (state.heart.any((run) => run.mean != null))
                _Heart(state.heart),
              if (night != null) _Night(night),
              if (recharge != null && recharge != const Recharge())
                _Recharge(recharge),
              if (day != null && day.skin.length > 1) _Skin(day.skin),
            ];
            if (sections.isEmpty) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(l10n.dayNothing, textAlign: TextAlign.center),
                ),
              );
            }
            return ListView(
              padding: EdgeInsets.only(
                top: 4,
                bottom: 12 + MediaQuery.paddingOf(context).bottom,
              ),
              children: [
                for (final section in sections)
                  Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        maxWidth: readableContentMaxWidth,
                      ),
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(12, 6, 12, 6),
                        child: SectionCard(child: section),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// A section's heading, with the question mark to its explanation where
/// it has one, and its lines.
class const _Section({
  required final String title,
  required final List<Widget> children,
  final String? help,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Row(
        children: [
          Expanded(
            child: Text(title, style: Theme.of(context).textTheme.titleMedium),
          ),
          if (help case final help?) HelpButton(help, title: title),
        ],
      ),
      const SizedBox(height: 8),
      ...children,
    ],
  );
}

/// A figure's name and its value, the person's usual below it where known.
class const _Figure(
  final String _name,
  final String _value, {
  final String? usual,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: Text(_name)),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              _Line(_value),
              if (usual case final usual?)
                Text(
                  usual,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class const _Line(final String _text) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 2),
    child: Text(
      _text,
      style: const TextStyle(fontFeatures: [FontFeature.tabularFigures()]),
    ),
  );
}

class const _Figures(final DayContent _day) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toString();
    final theme = Theme.of(context);
    final day = _day;
    final goal = day.goal;
    final achieved = day.achieved;
    final figures = [
      if (day.steps case final steps?) l10n.daysSteps(steps),
      if (day.metres case final metres?)
        distanceText(l10n, locale, metres.round()),
      if (day.calories case final calories?) l10n.dayCalories(calories),
      if (goal != null && goal > 0 && achieved != null)
        l10n.dayGoal((achieved / goal * 100).round()),
    ];
    return Wrap(
      spacing: 24,
      runSpacing: 8,
      children: [
        for (final figure in figures)
          Text(
            figure,
            style: theme.textTheme.titleMedium?.copyWith(
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
      ],
    );
  }
}

/// The day's time in Polar's classes, the continuous and the intermittent
/// together.
class const _Times(final DayContent _day) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    Duration of(List<ActivityClass> kinds) => kinds.fold(
      Duration.zero,
      (sum, kind) => sum + (_day.times[kind] ?? Duration.zero),
    );
    final rows = [
      (
        l10n.dayTimeVigorous,
        of(const [
          ActivityClass.continuousVigorous,
          ActivityClass.intermittentVigorous,
        ]),
      ),
      (
        l10n.dayTimeModerate,
        of(const [
          ActivityClass.continuousModerate,
          ActivityClass.intermittentModerate,
        ]),
      ),
      (l10n.dayTimeLight, of(const [ActivityClass.light])),
      (l10n.dayTimeSedentary, of(const [ActivityClass.sedentary])),
      (l10n.dayTimeSleep, of(const [ActivityClass.sleep])),
      (l10n.dayTimeNonWear, of(const [ActivityClass.nonWear])),
    ];
    return _Section(
      title: l10n.dayTimes,
      children: [
        for (final (name, time) in rows)
          if (time > Duration.zero)
            Row(
              children: [
                Expanded(child: Text(name)),
                _Line(hoursMinutes(l10n, time)),
              ],
            ),
      ],
    );
  }
}

/// The day's 24/7 heart rate: its samples a point a minute (D65).
class const _Heart(final List<HeartRun> _runs) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return WorkoutChart(
      title: l10n.dayHeartRate,
      points: [
        for (final (at, bpm) in heartByMinute(_runs))
          (x: at.inSeconds.toDouble(), value: bpm.toDouble()),
      ],
      label: (value) => l10n.dayBpm(value.round()),
      // Each run's start is the band's time of day.
      xLabel: (seconds) => DateFormat.Hm(
        Localizations.localeOf(context).toString(),
      ).format(DateTime(2000).add(Duration(seconds: seconds.round()))),
    );
  }
}

class const _Night(final NightContent _night) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toString();
    final time = DateFormat.Hm(locale);
    final night = _night;
    final start = night.start;
    final end = night.end;
    return _Section(
      title: l10n.dayNight,
      children: [
        if ((start, end) case (final from?, final to?))
          _Line(
            l10n.dayNightSpan(
              time.format(from.toLocal()),
              time.format(to.toLocal()),
            ),
          ),
        if (night.asleep case final asleep?)
          _Line(l10n.daysAsleep(hoursMinutes(l10n, asleep))),
        if (night.rating case final rating?) _Line(ratingText(l10n, rating)),
        if (night.length case final length?
            when night.phases.isNotEmpty && length > Duration.zero)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: NightChart(phases: night.phases, length: length),
          ),
      ],
    );
  }
}

/// The night's Nightly Recharge, figures Polar has none of left out
/// ([Recharge.known]), each against the person's usual.
class const _Recharge(final Recharge _recharge) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toString();
    final recharge = _recharge;
    final usualHeart = switch (recharge.baselineRri) {
      final ms? => (60000 / ms).round(),
      _ => null,
    };
    final usualBreathing = switch (recharge.baselineBreathInterval) {
      final ms? => decimal(locale, 60000 / ms),
      _ => null,
    };
    return _Section(
      title: l10n.dayRecharge,
      help: l10n.dayRechargeHelp,
      children: [
        if (recharge.recovery case final level?)
          _Figure(l10n.dayRecovery, l10n.dayRecoveryOf(level)),
        if (recharge.ansStatus case final status?)
          _Figure(l10n.dayAns, decimal(locale, status, signed: true)),
        if (recharge.heartRate case final bpm?)
          _Figure(
            l10n.dayHeartRate,
            l10n.dayBpm(bpm),
            usual: usualHeart == null
                ? null
                : l10n.dayUsual(l10n.dayBpm(usualHeart)),
          ),
        if (recharge.rmssd case final ms?)
          _Figure(
            l10n.dayHrvName,
            l10n.dayMs(ms),
            usual: switch (recharge.baselineRmssd) {
              final usual? => l10n.dayUsual(l10n.dayMs(usual)),
              null => null,
            },
          ),
        if (recharge.breathInterval case final ms?)
          _Figure(
            l10n.dayBreathingName,
            l10n.dayPerMinute(decimal(locale, 60000 / ms)),
            usual: usualBreathing == null
                ? null
                : l10n.dayUsual(l10n.dayPerMinute(usualBreathing)),
          ),
      ],
    );
  }
}

/// Skin temperature through the day, by the time from its first sample.
class const _Skin(final List<(Duration, double)> _samples)
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toString();
    return WorkoutChart(
      title: l10n.daySkin,
      points: [
        for (final (at, celsius) in _samples)
          (x: at.inSeconds.toDouble(), value: celsius),
      ],
      label: (value) => l10n.dayCelsius(decimal(locale, value)),
    );
  }
}
