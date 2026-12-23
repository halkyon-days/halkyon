import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/core/dependencies/person_dependencies.dart';
import 'package:halkyone_halkyon_flutter/src/core/l10n/study_time.dart';
import 'package:halkyone_halkyon_flutter/src/feature/statistics/bloc/statistics_cubit.dart';
import 'package:halkyone_halkyon_flutter/src/feature/statistics/model/my_progress.dart';
import 'package:halkyone_halkyon_flutter/src/feature/statistics/model/study_statistics.dart';
import 'package:halkyone_halkyon_flutter/src/feature/statistics/widget/bar_chart.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/model/rating.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/widget/rating_row.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/widget/study_progress.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// My progress, the Profile tab's second tab (the developer's, 27 Nov
/// 2026, as Vaia's; statistics by days, weeks or months since 2026-10-12):
/// a week, a month or a year at a time, stepped back and forth, of every
/// studyset or one; the study time against the period before (a dashed
/// line), by studyset, as bars or a line; the cards learned, the days
/// studied, the ratings and the time studied ever. Two columns from
/// expanded windows on. A tap on a bar says what it holds.
class const StatisticsView({super.key}) extends StatelessWidget {
  /// From how wide the cards stand in two columns.
  static const sideBySideWidth = 840.0;

  /// How wide it grows at most, centred beyond.
  static const maxWidth = 1200.0;

  @override
  Widget build(BuildContext context) {
    final person = PersonDependencies.of(context);
    return BlocProvider(
      create: (context) =>
          StatisticsCubit(person.reviews, person.cards, person.studysets),
      child: BlocBuilder<StatisticsCubit, StatisticsState>(
        builder: (context, state) => switch (state) {
          StatisticsState(:final statistics?, :final progress?) => _Progress(
            // Each period starts with no bar picked.
            key: ValueKey((progress.range, progress.start, state.only)),
            state: state,
            statistics: statistics,
            progress: progress,
          ),
          _ => const Center(child: AppLoadingIndicator()),
        },
      ),
    );
  }
}

/// The colour [studyset] shows in, its place [index] among the top-level
/// studysets picking one for a studyset without its own.
Color progressColorOf(Studyset studyset, int index) =>
    PaletteColor.byName(studyset.content.colorName)?.background ??
    PaletteColor.values[index % PaletteColor.values.length].background;

class const _Progress({
  required final StatisticsState state,
  required final StudyStatistics statistics,
  required final MyProgress progress,
  super.key,
}) extends StatefulWidget {
  @override
  State<_Progress> createState() => _ProgressState();
}

class _ProgressState() extends State<_Progress> {
  /// The bar picked; none at first.
  int? _picked;

  /// Whether the study time shows as a line.
  var _asLine = false;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final state = widget.state;
    final progress = widget.progress;
    final colors = {
      for (final (index, studyset) in state.studysets.indexed)
        studyset.id: (
          title: studyset.content.title,
          color: progressColorOf(studyset, index),
        ),
    };
    final time = _StudyTimeCard(
      progress: progress,
      colors: colors,
      picked: _picked,
      asLine: _asLine,
      onPicked: (index) => setState(() => _picked = index),
      onLine: (line) => setState(() => _asLine = line),
    );
    final ratings = _RatingsCard(
      progress: progress,
      picked: _picked,
      onPicked: (index) => setState(() => _picked = index),
    );
    final counts = Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: _Figure(
            label: l10n.myProgressCardsLearned,
            value: '${progress.cardsLearned}',
            icon: LucideIcons.layers,
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: _Figure(
            label: l10n.myProgressLearningDays,
            value: l10n.myProgressDaysOf(
              progress.learningDays,
              progress.daysSoFar,
            ),
            icon: LucideIcons.calendarCheck,
          ),
        ),
      ],
    );
    final byStudyset = _ByStudysetCard(progress: progress, colors: colors);
    final allTime = _Totals(statistics: widget.statistics);
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: StatisticsView.maxWidth),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final wide = constraints.maxWidth >= StatisticsView.sideBySideWidth;
            return ListView(
              // Room at the end for the navigation bar and its fade.
              padding: EdgeInsets.fromLTRB(
                16,
                16,
                16,
                16 + MediaQuery.paddingOf(context).bottom,
              ),
              children: [
                _Controls(state: state, progress: progress),
                const SizedBox(height: 16),
                if (!widget.statistics.studied)
                  _Nothing(text: l10n.statisticsNothingYet)
                else if (wide)
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        flex: 3,
                        child: Column(
                          children: [
                            time,
                            const SizedBox(height: 16),
                            ratings,
                          ],
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        flex: 2,
                        child: Column(
                          children: [
                            counts,
                            const SizedBox(height: 16),
                            byStudyset,
                            const SizedBox(height: 16),
                            allTime,
                          ],
                        ),
                      ),
                    ],
                  )
                else ...[
                  time,
                  const SizedBox(height: 16),
                  counts,
                  const SizedBox(height: 16),
                  byStudyset,
                  const SizedBox(height: 16),
                  ratings,
                  const SizedBox(height: 16),
                  allTime,
                ],
              ],
            );
          },
        ),
      ),
    );
  }
}

/// Week, Month or Year; the period shown with arrows to the ones before and
/// after; and which studysets count.
class const _Controls({
  required final StatisticsState state,
  required final MyProgress progress,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    return Wrap(
      spacing: 16,
      runSpacing: 12,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        SegmentedButton<ProgressRange>(
          segments: [
            ButtonSegment(
              value: ProgressRange.week,
              label: Text(l10n.myProgressWeek),
            ),
            ButtonSegment(
              value: ProgressRange.month,
              label: Text(l10n.myProgressMonth),
            ),
            ButtonSegment(
              value: ProgressRange.year,
              label: Text(l10n.myProgressYear),
            ),
          ],
          selected: {state.range},
          showSelectedIcon: false,
          onSelectionChanged: (chosen) =>
              context.read<StatisticsCubit>().showRange(chosen.single),
        ),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              tooltip: l10n.myProgressEarlier,
              icon: const Icon(LucideIcons.chevronLeft),
              onPressed: () => context.read<StatisticsCubit>().step(1),
            ),
            Flexible(
              child: CutText(
                periodLabel(locale, progress),
                maxLines: 1,
                style: Theme.of(context).textTheme.titleSmall,
              ),
            ),
            IconButton(
              tooltip: l10n.myProgressLater,
              icon: const Icon(LucideIcons.chevronRight),
              onPressed: progress.past
                  ? () => context.read<StatisticsCubit>().step(-1)
                  : null,
            ),
          ],
        ),
        if (state.studysets.length > 1)
          DropdownMenu<String?>(
            label: Text(l10n.myProgressStudyset),
            width: 240,
            initialSelection: state.only,
            onSelected: (studyset) =>
                context.read<StatisticsCubit>().narrow(studyset),
            dropdownMenuEntries: [
              DropdownMenuEntry(
                value: null,
                label: l10n.myProgressAllStudysets,
              ),
              for (final studyset in state.studysets)
                DropdownMenuEntry(
                  value: studyset.id,
                  label: studyset.content.title,
                ),
            ],
          ),
      ],
    );
  }
}

/// The period [progress] shows by name: "23 – 29 Nov 2026", "November
/// 2026", "2026".
String periodLabel(String locale, MyProgress progress) =>
    switch (progress.range) {
      ProgressRange.week =>
        '${DateFormat.MMMd(locale).format(progress.start)} – '
            '${DateFormat.yMMMd(locale).format(progress.bars.last.start)}',
      ProgressRange.month => DateFormat.yMMMM(locale).format(progress.start),
      ProgressRange.year => DateFormat.y(locale).format(progress.start),
    };

/// A bar of [range] from [start] as its label: "Mon", "23", "Nov".
String _barLabel(String locale, ProgressRange range, DateTime start) =>
    switch (range) {
      ProgressRange.week => DateFormat.E(locale).format(start),
      ProgressRange.month => DateFormat.d(locale).format(start),
      ProgressRange.year => DateFormat.MMM(locale).format(start),
    };

/// A bar of [range] from [start] by name: "Mon, 23 Nov", "November 2026".
String _barName(String locale, ProgressRange range, DateTime start) =>
    range == ProgressRange.year
    ? DateFormat.yMMMM(locale).format(start)
    : DateFormat.MMMEd(locale).format(start);

/// The study time in all, against the period before, and a bar or a point
/// a day or month by studyset, the period before dashed.
class const _StudyTimeCard({
  required final MyProgress progress,
  required final Map<String, ({String title, Color color})> colors,
  required final int? picked,
  required final bool asLine,
  required final ValueChanged<int> onPicked,
  required final ValueChanged<bool> onLine,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    final bars = progress.bars;
    final inHours = [
      for (final bar in bars) bar.total,
      ...progress.previous,
    ].any((time) => time >= const Duration(hours: 2));
    double valueOf(Duration time) =>
        inHours ? time.inSeconds / 3600 : time.inSeconds / 60;
    final order = [for (final (id, _) in progress.byStudyset) id];
    final change = progress.change;
    final shown = switch (picked) {
      final index? =>
        '${_barName(locale, progress.range, bars[index].start)} · '
            '${studyTimeText(l10n, bars[index].total)}',
      null => null,
    };
    return SectionCard(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  l10n.statisticsStudyTime,
                  style: theme.textTheme.titleMedium,
                ),
              ),
              SegmentedButton<bool>(
                style: const ButtonStyle(
                  visualDensity: VisualDensity.compact,
                ),
                segments: [
                  ButtonSegment(
                    value: false,
                    tooltip: l10n.myProgressBars,
                    icon: const Icon(LucideIcons.chartColumn, size: 18),
                  ),
                  ButtonSegment(
                    value: true,
                    tooltip: l10n.myProgressLine,
                    icon: const Icon(LucideIcons.chartLine, size: 18),
                  ),
                ],
                selected: {asLine},
                showSelectedIcon: false,
                onSelectionChanged: (chosen) => onLine(chosen.single),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            studyTimeText(l10n, progress.total),
            style: theme.textTheme.headlineMedium?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          if (change != null)
            Text(
              l10n.myProgressVs(
                '${change >= 0 ? '+' : ''}'
                '${NumberFormat.percentPattern(locale).format(change)}',
                progress.range.name,
              ),
              style: muted?.copyWith(
                color: change >= 0 ? theme.colorScheme.primary : null,
              ),
            ),
          const SizedBox(height: 4),
          Text(
            shown ??
                (inHours
                    ? l10n.statisticsHoursInfo
                    : l10n.statisticsMinutesInfo),
            style: shown == null ? muted : theme.textTheme.labelLarge,
          ),
          const SizedBox(height: 12),
          BarChart(
            labels: [
              for (final bar in bars)
                _barLabel(locale, progress.range, bar.start),
            ],
            stacks: [
              for (final bar in bars)
                [
                  for (final id in order)
                    if (bar.time[id] case final time?)
                      (
                        value: valueOf(time),
                        color: asLine
                            ? theme.colorScheme.primary
                            : colors[id]?.color ?? theme.colorScheme.primary,
                      ),
                ],
            ],
            previous: [for (final time in progress.previous) valueOf(time)],
            asLine: asLine,
            scaleLabel: NumberFormat.decimalPattern(locale).format,
            picked: picked,
            onPicked: onPicked,
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 12,
            runSpacing: 4,
            children: [
              if (!asLine)
                for (final id in order)
                  if (colors[id] case (:final title, :final color))
                    _Key(color: color, label: title),
              _Key(
                color: theme.colorScheme.onSurfaceVariant,
                label: l10n.myProgressBefore(progress.range.name),
                dashed: true,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// A legend's entry: a dot, or a dash, in [color], and [label].
class const _Key({
  required final Color color,
  required final String label,
  final bool dashed = false,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Container(
        width: dashed ? 14 : 10,
        height: dashed ? 2 : 10,
        decoration: BoxDecoration(
          color: color,
          shape: dashed ? BoxShape.rectangle : BoxShape.circle,
        ),
      ),
      const SizedBox(width: 6),
      Flexible(
        child: CutText(
          label,
          maxLines: 1,
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ),
    ],
  );
}

/// A count in a card of its own: its [icon], [value] large, [label] below.
class const _Figure({
  required final String label,
  required final String value,
  required final IconData icon,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: theme.colorScheme.primary),
          const SizedBox(height: 8),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              maxLines: 1,
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          CutText(
            label,
            maxLines: 2,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

/// The time of each studyset in the period, the most first, each with its
/// share.
class const _ByStudysetCard({
  required final MyProgress progress,
  required final Map<String, ({String title, Color color})> colors,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final total = progress.total.inSeconds;
    return SectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l10n.myProgressByStudyset, style: theme.textTheme.titleMedium),
          const SizedBox(height: 8),
          if (progress.byStudyset.isEmpty)
            Text(
              studyTimeText(l10n, Duration.zero),
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          for (final (id, time) in progress.byStudyset)
            if (colors[id] case (:final title, :final color))
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: CutText(
                            title,
                            maxLines: 1,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          studyTimeText(l10n, time),
                          style: theme.textTheme.labelLarge,
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: total == 0 ? 0 : time.inSeconds / total,
                        minHeight: 6,
                        color: color,
                        backgroundColor:
                            theme.colorScheme.surfaceContainerHighest,
                      ),
                    ),
                  ],
                ),
              ),
        ],
      ),
    );
  }
}

/// How the cards of the period were rated, a bar a day or month.
class const _RatingsCard({
  required final MyProgress progress,
  required final int? picked,
  required final ValueChanged<int> onPicked,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final bars = progress.bars;
    final picked = this.picked;
    final ratings = <Rating, int>{
      for (final rating in Rating.values)
        rating: picked == null
            ? bars.fold(0, (sum, bar) => sum + (bar.ratings[rating] ?? 0))
            : bars[picked].ratings[rating] ?? 0,
    };
    final count = ratings.values.fold(0, (sum, each) => sum + each);
    return SectionCard(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l10n.statisticsRatings, style: theme.textTheme.titleMedium),
          const SizedBox(height: 2),
          Text(
            l10n.statisticsRatingsInfo,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            [
              if (picked != null)
                _barName(locale, progress.range, bars[picked].start),
              l10n.statisticsRated(count),
            ].join(' · '),
            style: theme.textTheme.labelLarge,
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 12,
            runSpacing: 4,
            children: [
              for (final rating in Rating.values.reversed)
                _Key(
                  color: ratingColor(context, rating),
                  label: '${ratingLabel(l10n, rating)} ${ratings[rating]}',
                ),
            ],
          ),
          const SizedBox(height: 12),
          BarChart(
            labels: [
              for (final bar in bars)
                _barLabel(locale, progress.range, bar.start),
            ],
            stacks: [
              for (final bar in bars)
                [
                  for (final rating in Rating.values)
                    (
                      value: (bar.ratings[rating] ?? 0).toDouble(),
                      color: ratingColor(context, rating),
                    ),
                ],
            ],
            scaleLabel: NumberFormat.decimalPattern(locale).format,
            picked: picked,
            onPicked: onPicked,
          ),
        ],
      ),
    );
  }
}

/// The time studied ever, per day and the most in one day, side by side
/// with lines between.
class const _Totals({required final StudyStatistics statistics})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    Widget total(String label, Duration time) => Expanded(
      child: _Total(label: label, value: studyTimeText(l10n, time)),
    );
    return SectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l10n.myProgressAllTime, style: theme.textTheme.titleMedium),
          const SizedBox(height: 12),
          IntrinsicHeight(
            child: Row(
              children: [
                total(l10n.statisticsTotal, statistics.total),
                const VerticalDivider(width: 1),
                total(l10n.statisticsPerDay, statistics.perDay),
                const VerticalDivider(width: 1),
                total(l10n.statisticsRecord, statistics.record),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class const _Total({required final String label, required final String value})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Column(
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              maxLines: 1,
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const SizedBox(height: 4),
          CutText(
            label,
            textAlign: TextAlign.center,
            maxLines: 2,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

/// What shows while nothing was studied yet.
class const _Nothing({required final String text}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 16),
      child: Column(
        children: [
          Icon(
            LucideIcons.chartColumn,
            size: 40,
            color: theme.colorScheme.onSurfaceVariant,
          ),
          const SizedBox(height: 12),
          Text(
            text,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}
