import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/core/widget/home_card.dart';
import 'package:halkyone_halkyon_flutter/src/feature/home/model/study_activity.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// [date] as its weekday in full and its day of the month with the month
/// short, in [locale]'s words and order: "Thursday, Oct 8", "Donnerstag,
/// 8. Okt.".
String weekdayAndDate(String locale, DateTime date) =>
    '${DateFormat.EEEE(locale).format(date)}, '
    '${DateFormat.MMMd(locale).format(date)}';

/// The week of [selected] day: on top the day named, making it a rest day
/// when it is today or to come and not studied (a chip, on a phone a
/// snowflake toggle for the room; decided 2026-10-07), and going a day back
/// or on and back to today; below, Monday to Sunday as boxes with how each
/// stands.
class const WeekOverview({
  /// The day picked.
  required final DateTime selected,

  /// Today.
  required final DateTime today,

  /// The week's days.
  required final List<WeekDay> week,

  /// How many cards fall due on each day.
  required final Map<DateTime, int> due,

  /// The days the person rests.
  required final Set<DateTime> restDays,

  /// Picks a day.
  required final ValueChanged<DateTime> onSelect,

  /// Rests on the day picked, or not any more.
  required final VoidCallback onToggleRestDay,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final beside = context.windowSize.isAtLeastMedium;
    final picked = week.where((day) => day.day == selected).firstOrNull;
    final canRest =
        !selected.isBefore(today) && picked?.state != DayState.studied;
    final resting = restDays.contains(selected);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Home's header, its title the day picked, in from the card's
        // edge as every widget's.
        Padding(
          padding: const EdgeInsetsDirectional.only(start: 12),
          child: HomeCardHeader(
            title: weekdayAndDate(locale, selected),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (canRest && beside)
                  Padding(
                    padding: const EdgeInsets.only(left: 8, right: 4),
                    child: FilterChip(
                      showCheckmark: false,
                      avatar: const Icon(LucideIcons.snowflake, size: 16),
                      label: Text(l10n.weekRestDay),
                      selected: resting,
                      onSelected: (_) => onToggleRestDay(),
                    ),
                  )
                else if (canRest)
                  IconButton(
                    tooltip: l10n.weekRestDay,
                    isSelected: resting,
                    icon: const Icon(LucideIcons.snowflake),
                    style: resting
                        ? IconButton.styleFrom(
                            backgroundColor:
                                theme.colorScheme.secondaryContainer,
                            foregroundColor:
                                theme.colorScheme.onSecondaryContainer,
                          )
                        : null,
                    onPressed: onToggleRestDay,
                  ),
                if (selected != today)
                  Padding(
                    padding: const EdgeInsets.only(right: 4),
                    child: TextButton(
                      onPressed: () => onSelect(today),
                      child: Text(l10n.weekToday),
                    ),
                  ),
                IconButton(
                  tooltip: l10n.weekPreviousDay,
                  icon: const Icon(LucideIcons.chevronLeft),
                  onPressed: () => onSelect(addDays(selected, -1)),
                ),
                IconButton(
                  tooltip: l10n.weekNextDay,
                  icon: const Icon(LucideIcons.chevronRight),
                  onPressed: () => onSelect(addDays(selected, 1)),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        // Each day puts its mark beside its date only with the room for
        // both, whatever the window: on a desktop the week sits in a card.
        LayoutBuilder(
          builder: (context, constraints) {
            final markBeside =
                constraints.maxWidth / week.length >= _roomForMarkBeside;
            return Row(
              children: [
                for (final day in week)
                  Expanded(
                    child: _Day(
                      day: day,
                      today: day.day == today,
                      selected: day.day == selected,
                      due: due[day.day] ?? 0,
                      beside: markBeside,
                      onTap: () => onSelect(day.day),
                    ),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }
}

/// How wide a day's box must be for its mark to sit beside its weekday and
/// date: the mark, the longest weekday and the padding, with room to spare.
const _roomForMarkBeside = 88.0;

/// A day as an outlined box: its weekday and date, and its mark beside
/// them where the box has the room, below them otherwise. The day picked has a
/// primary outline, today a tint.
class const _Day({
  required final WeekDay day,
  required final bool today,
  required final bool selected,
  required final int due,
  required final bool beside,
  required final VoidCallback onTap,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final info = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: beside
          ? CrossAxisAlignment.start
          : CrossAxisAlignment.center,
      children: [
        Text(
          DateFormat.E(locale).format(day.day),
          style: theme.textTheme.labelSmall?.copyWith(
            color: today ? colors.primary : colors.onSurfaceVariant,
            fontWeight: today ? FontWeight.w700 : null,
          ),
        ),
        Text(
          '${day.day.day}',
          style: theme.textTheme.titleSmall?.copyWith(
            color: today ? colors.primary : colors.onSurface,
            fontWeight: selected || today ? FontWeight.w700 : null,
          ),
        ),
      ],
    );
    final mark = _Marker(
      key: ValueKey(
        'week-mark-${DateFormat('yyyy-MM-dd').format(day.day)}',
      ),
      day: day,
      due: due,
    );
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 3),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: EdgeInsets.symmetric(
            vertical: 8,
            horizontal: beside ? 8 : 2,
          ),
          decoration: BoxDecoration(
            color: today ? colors.primary.withValues(alpha: 0.08) : null,
            border: Border.all(
              color: selected ? colors.primary : colors.outlineVariant,
              width: selected ? 1.8 : 1,
            ),
            borderRadius: BorderRadius.circular(12),
          ),
          child: beside
              ? Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Flexible(child: info),
                    mark,
                  ],
                )
              : Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [info, const SizedBox(height: 6), mark],
                ),
        ),
      ),
    );
  }
}

/// How a day stands, as a small round mark: a check for studied, a
/// snowflake for rested, a cross for missed, a dashed ring for today; a day
/// to come shows how many cards fall due, or a faint dashed ring; a day
/// before the person's first activity shows nothing.
class const _Marker({
  required final WeekDay day,
  required final int due,
  super.key,
}) extends StatelessWidget {
  static const _size = 24.0;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    Widget solid(Color color, Widget child) => Container(
      width: _size,
      height: _size,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      child: child,
    );
    Widget dashed(Color color, {double width = 1.5}) => SizedBox(
      width: _size,
      height: _size,
      child: CustomPaint(
        painter: _DashedCircle(color: color, strokeWidth: width),
      ),
    );
    return switch (day.state) {
      DayState.studied => solid(
        colors.primary.withValues(alpha: 0.15),
        Icon(LucideIcons.check, size: 14, color: colors.primary),
      ),
      DayState.rested => solid(
        colors.tertiaryContainer,
        Icon(
          LucideIcons.snowflake,
          size: 14,
          color: colors.onTertiaryContainer,
        ),
      ),
      DayState.missed => solid(
        colors.surfaceContainerHighest,
        Icon(LucideIcons.x, size: 14, color: colors.onSurfaceVariant),
      ),
      DayState.notStarted => const SizedBox.square(dimension: _size),
      DayState.today => dashed(colors.primary, width: 2),
      DayState.upcoming when due > 0 => solid(
        colors.secondaryContainer,
        Text(
          due > 99 ? '99+' : '$due',
          style: theme.textTheme.labelSmall?.copyWith(
            color: colors.onSecondaryContainer,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      DayState.upcoming => dashed(colors.outlineVariant),
    };
  }
}

/// A dashed circle: twelve dashes, a little more line than gap.
class const _DashedCircle({
  required final Color color,
  required final double strokeWidth,
}) extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;
    final rect = Rect.fromCircle(
      center: size.center(Offset.zero),
      radius: (size.shortestSide - strokeWidth) / 2,
    );
    const dashes = 12;
    const sweep = 2 * 3.141592653589793 / dashes;
    for (var i = 0; i < dashes; i++) {
      canvas.drawArc(rect, i * sweep, sweep * 0.55, false, paint);
    }
  }

  @override
  bool shouldRepaint(_DashedCircle oldDelegate) =>
      oldDelegate.color != color || oldDelegate.strokeWidth != strokeWidth;
}
