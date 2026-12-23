import 'package:clock/clock.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_taygete_flutter/l10n/app_localizations.dart';
import 'package:halkyone_taygete_flutter/src/feature/day/bloc/days_cubit.dart';
import 'package:halkyone_taygete_flutter/src/feature/day/model/stored_day.dart';
import 'package:halkyone_taygete_flutter/src/feature/day/widget/day_screen.dart';
import 'package:halkyone_taygete_flutter/src/feature/day/widget/day_texts.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// Today atop Home (ADR 0030, D60), while the band gave figures for it:
/// its steps, active time, last night's sleep and Nightly Recharge, as
/// Profile lists the day; tapped, the day's page. Nothing on a day without
/// figures yet, nor for someone without a Loop.
class const TodayCard({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final now = clock.now();
    final today = context.select<DaysCubit, StoredDay?>(
      (cubit) => cubit.state.days
          .where(
            (stored) =>
                stored.date.year == now.year &&
                stored.date.month == now.month &&
                stored.date.day == now.day,
          )
          .firstOrNull,
    );
    final figures = today == null ? const <String>[] : dayFigures(l10n, today);
    if (today == null || figures.isEmpty) {
      return const SizedBox.shrink();
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: SectionCard(
        padding: EdgeInsets.zero,
        child: ListTile(
          leading: const Icon(LucideIcons.calendarDays),
          title: Text(
            l10n.homeToday,
            style: theme.textTheme.titleSmall?.copyWith(
              color: theme.colorScheme.primary,
            ),
          ),
          subtitle: Wrap(
            spacing: 16,
            children: [
              for (final figure in figures)
                Text(
                  figure,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurface,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
            ],
          ),
          trailing: const Icon(LucideIcons.chevronRight),
          onTap: () => openDayScreen(context, today.date),
        ),
      ),
    );
  }
}
