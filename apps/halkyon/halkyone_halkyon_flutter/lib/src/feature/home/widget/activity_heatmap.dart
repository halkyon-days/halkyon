import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/feature/home/model/study_activity.dart';
import 'package:halkyone_halkyon_flutter/src/feature/home/widget/week_overview.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

/// A year of studying as a grid, like the contribution grids of code
/// hosts: a column per week, Monday to Sunday, each day as dark as what
/// was studied on it, with the months on top and every other weekday on
/// the left. Centred when it fits, scrolling sideways otherwise, weekdays
/// and all, the latest weeks in view first. Days to come are outlined.
class const ActivityHeatmap({
  /// What was studied, by day.
  required final StudyActivity activity,

  /// Today.
  required final DateTime today,

  /// How many weeks it shows.
  final int weeks = 52,
  super.key,
}) extends StatelessWidget {
  static const _cell = 13.0;
  static const _gap = 3.0;
  static const _step = _cell + _gap;
  static const _monthsHeight = 16.0;
  static const _weekdaysWidth = 30.0;

  /// The colour of a day at heat [level].
  static Color colorOf(ThemeData theme, int level) {
    final base = theme.colorScheme.primary;
    return switch (level) {
      1 => base.withValues(alpha: 0.3),
      2 => base.withValues(alpha: 0.5),
      3 => base.withValues(alpha: 0.75),
      4 => base,
      _ => theme.colorScheme.surfaceContainerHighest,
    };
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final thisMonday = mondayOf(today);
    final mondays = [
      for (var week = weeks - 1; week >= 0; week--)
        addDays(thisMonday, -7 * week),
    ];
    var total = 0;
    for (final monday in mondays) {
      for (var day = 0; day < 7; day++) {
        final date = addDays(monday, day);
        if (!date.isAfter(today)) {
          total += activity.on(date);
        }
      }
    }
    final muted = theme.textTheme.labelSmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    final weekdays = Padding(
      padding: const EdgeInsets.only(top: _monthsHeight),
      child: Column(
        children: [
          for (var row = 0; row < 7; row++)
            SizedBox(
              width: _weekdaysWidth,
              height: _step,
              child: row.isOdd || row == 6
                  ? null
                  : Align(
                      alignment: Alignment.centerRight,
                      child: Text(
                        DateFormat.E(locale).format(addDays(thisMonday, row)),
                        style: muted,
                      ),
                    ),
            ),
        ],
      ),
    );
    final weeksGrid = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          height: _monthsHeight,
          width: weeks * _step,
          child: Stack(
            children: [
              for (final (i, monday) in mondays.indexed)
                // A month's name where its first week begins.
                if (i == 0 || monday.month != mondays[i - 1].month)
                  Positioned(
                    left: i * _step,
                    child: Text(
                      DateFormat.MMM(locale).format(monday),
                      style: muted,
                    ),
                  ),
            ],
          ),
        ),
        Row(
          children: [
            for (final monday in mondays)
              Column(
                children: [
                  for (var row = 0; row < 7; row++)
                    _cellFor(context, addDays(monday, row)),
                ],
              ),
          ],
        ),
      ],
    );
    final grid = Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [weekdays, const SizedBox(width: 6), weeksGrid],
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LayoutBuilder(
          builder: (context, constraints) =>
              _weekdaysWidth + 6 + weeks * _step <= constraints.maxWidth
              ? Center(child: grid)
              : SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  reverse: true,
                  child: grid,
                ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(child: Text(l10n.heatmapTotal(total), style: muted)),
            Text(l10n.heatmapLess, style: muted),
            const SizedBox(width: 6),
            for (var level = 0; level <= 4; level++)
              Container(
                width: 12,
                height: 12,
                margin: const EdgeInsets.symmetric(horizontal: 1.5),
                decoration: BoxDecoration(
                  color: colorOf(theme, level),
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
            const SizedBox(width: 6),
            Text(l10n.heatmapMore, style: muted),
          ],
        ),
      ],
    );
  }

  Widget _cellFor(BuildContext context, DateTime day) {
    final theme = Theme.of(context);
    final future = day.isAfter(today);
    final count = activity.on(day);
    // Centred in its slot of the grid, the gap shared on every side.
    final cell = Padding(
      padding: const EdgeInsets.all(_gap / 2),
      child: Container(
        width: _cell,
        height: _cell,
        decoration: BoxDecoration(
          color: future ? Colors.transparent : colorOf(theme, heatLevel(count)),
          borderRadius: BorderRadius.circular(3),
          border: future
              ? Border.all(
                  color: theme.colorScheme.outlineVariant.withValues(
                    alpha: 0.4,
                  ),
                )
              : null,
        ),
      ),
    );
    if (future) {
      return cell;
    }
    final locale = Localizations.localeOf(context).toLanguageTag();
    return Tooltip(
      message: AppLocalizations.of(
        context,
      ).heatmapDay(count, weekdayAndDate(locale, day)),
      waitDuration: const Duration(milliseconds: 300),
      child: cell,
    );
  }
}
