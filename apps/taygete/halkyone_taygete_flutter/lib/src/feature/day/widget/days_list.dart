import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_taygete_flutter/l10n/app_localizations.dart';
import 'package:halkyone_taygete_flutter/src/feature/day/bloc/days_cubit.dart';
import 'package:halkyone_taygete_flutter/src/feature/day/model/stored_day.dart';
import 'package:halkyone_taygete_flutter/src/feature/day/widget/day_screen.dart';
import 'package:halkyone_taygete_flutter/src/feature/day/widget/day_texts.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// The person's days as home lists them (ADR 0030, D37): newest first, each
/// with its steps and active time, and the night that ended it with its
/// sleep and Nightly Recharge. Pulling reads the band, where this phone
/// holds one.
class const DaysList({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return BlocBuilder<DaysCubit, DaysState>(
      builder: (context, state) {
        if (!state.loaded) {
          return const Center(child: AppLoadingIndicator());
        }
        final list = state.days.isEmpty
            ? ListView(
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 64),
                    child: EmptyListMessage(
                      icon: LucideIcons.calendarDays,
                      title: l10n.daysEmptyTitle,
                      hint: l10n.daysEmptyHint,
                    ),
                  ),
                ],
              )
            : ListView(
                // Room for the screen's button, and for what floats over the foot
                // (the navigation bar on a phone), the body's bottom padding.
                padding: EdgeInsets.only(
                  bottom: 88 + MediaQuery.paddingOf(context).bottom,
                ),
                children: [
                  for (final day in state.days)
                    Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(
                          maxWidth: readableContentMaxWidth,
                        ),
                        child: _DayTile(day),
                      ),
                    ),
                ],
              );
        if (!state.holdsLoop) {
          return list;
        }
        return AppRefreshIndicator(
          onRefresh: () => context.read<DaysCubit>().readBand(),
          child: list,
        );
      },
    );
  }
}

/// A day: its date, and its figures as far as the band gave them.
class const _DayTile(final StoredDay _stored) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toString();
    final theme = Theme.of(context);
    final figures = dayFigures(l10n, _stored);
    return ListTile(
      leading: const Icon(LucideIcons.calendarDays),
      title: Text(dayTitle(locale, _stored.date)),
      subtitle: figures.isEmpty
          ? null
          : Wrap(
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
      onTap: () => openDayScreen(context, _stored.date),
    );
  }
}
