import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/feature/home/model/study_activity.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// The streak's flame: copper, lit while the streak lasts.
const streakFlameColor = Color(0xFFC44800);

/// The streak in the app bar: a flame and the days, opening the streak
/// sheet.
class const StreakChip({
  /// The streak, in days.
  required final int streak,

  /// The current week, to show in the sheet.
  required final List<WeekDay> week,

  /// Today.
  required final DateTime today,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final lit = streak > 0;
    return Center(
      child: Tooltip(
        message: AppLocalizations.of(context).homeStreakTooltip,
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: ticked(
            () => showAdaptiveSheet<void>(
              context,
              builder: (context) =>
                  _StreakSheet(streak: streak, week: week, today: today),
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  LucideIcons.flame,
                  size: 20,
                  color: lit
                      ? streakFlameColor
                      : theme.colorScheme.onSurfaceVariant,
                ),
                const SizedBox(width: 4),
                Text(
                  '$streak',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The streak at large: a big flame, the days below it, what keeps it going, this week's days as round marks over their initials, and a word
/// on what to do today in a box below. No title: the flame says it; a close
/// button on the top end.
class const _StreakSheet({
  required final int streak,
  required final List<WeekDay> week,
  required final DateTime today,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final studiedToday = week.any(
      (day) => day.state == DayState.studied && day.day == today,
    );
    // A width of its own, as a dialog on wide windows would be as wide as
    // the window (the developer's list of 17 Dec 2026), centred in a sheet.
    return Center(
      widthFactor: 1,
      heightFactor: 1,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: _maxWidth),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: IconButton(
                    tooltip: MaterialLocalizations.of(context)
                        .closeButtonTooltip,
                    icon: const Icon(LucideIcons.x),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ),
                Icon(
                  LucideIcons.flame,
                  size: 88,
                  color: streak > 0
                      ? streakFlameColor
                      : colors.onSurfaceVariant,
                ),
                const SizedBox(height: 8),
                Text(
                  l10n.streakDays(streak),
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  streak == 0 ? l10n.streakStart : l10n.streakGrow,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    for (final day in week)
                      _StreakDay(day: day, today: day.day == today),
                  ],
                ),
                const SizedBox(height: 20),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: colors.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    streak == 0
                        ? l10n.streakFirstDay
                        : studiedToday
                        ? l10n.streakComeBack
                        : l10n.streakKeepAlive,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.titleSmall,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  static const _maxWidth = 440.0;
}

/// A day of the streak's week: a round mark over the weekday's initial, a
/// flame where studied, a snowflake where rested, a cross where missed; a
/// ring with a flame for today not studied yet, a plain ring for a day to
/// come; nothing before the person's first activity.
class const _StreakDay({required final WeekDay day, required final bool today})
    extends StatelessWidget {
  static const _size = 34.0;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final locale = Localizations.localeOf(context).toLanguageTag();
    Widget circle({Color? color, Border? border, Widget? child}) => Container(
      width: _size,
      height: _size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: color,
        border: border,
        shape: BoxShape.circle,
      ),
      child: child,
    );
    final mark = switch (day.state) {
      DayState.studied => circle(
        color: streakFlameColor.withValues(alpha: 0.15),
        child: const Icon(LucideIcons.flame, size: 18, color: streakFlameColor),
      ),
      DayState.rested => circle(
        color: colors.tertiaryContainer,
        child: Icon(
          LucideIcons.snowflake,
          size: 18,
          color: colors.onTertiaryContainer,
        ),
      ),
      DayState.today => circle(
        border: Border.all(color: colors.primary, width: 2),
        child: Icon(LucideIcons.flame, size: 16, color: colors.primary),
      ),
      DayState.upcoming => circle(
        border: Border.all(color: colors.outlineVariant),
      ),
      DayState.missed => circle(
        color: colors.surfaceContainerHighest,
        child: Icon(LucideIcons.x, size: 16, color: colors.onSurfaceVariant),
      ),
      DayState.notStarted => circle(),
    };
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        mark,
        const SizedBox(height: 6),
        Text(
          DateFormat('EEEEE', locale).format(day.day),
          style: theme.textTheme.labelMedium?.copyWith(
            color: today ? colors.primary : colors.onSurfaceVariant,
            fontWeight: today ? FontWeight.w700 : null,
          ),
        ),
      ],
    );
  }
}
