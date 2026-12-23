import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_taygete_flutter/l10n/app_localizations.dart';
import 'package:halkyone_taygete_flutter/src/feature/recording/widget/recording_texts.dart';
import 'package:halkyone_taygete_flutter/src/feature/workout/bloc/workouts_cubit.dart';
import 'package:halkyone_taygete_flutter/src/feature/workout/model/workout.dart';
import 'package:halkyone_taygete_flutter/src/feature/workout/widget/workout_screen.dart';
import 'package:halkyone_taygete_flutter/src/feature/workout/widget/workout_texts.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// The person's workouts as home lists them (ADR 0030, D24): newest first
/// under the month each started in, those this device can't open last;
/// [empty] while there are none; [header], where given, above them, and
/// above [empty] too.
class const WorkoutsList({
  required final Widget empty,
  final Widget? header,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context).toString();
    final month = DateFormat.yMMMM(locale);
    return BlocBuilder<WorkoutsCubit, WorkoutsState>(
      builder: (context, state) {
        if (!state.loaded) {
          return const Center(child: AppLoadingIndicator());
        }
        final workouts = state.visible;
        if (workouts.isEmpty) {
          return header == null
              ? empty
              : ListView(
                  children: [
                    ?header,
                    Padding(
                      padding: const EdgeInsets.only(top: 48),
                      child: empty,
                    ),
                  ],
                );
        }
        final rows = <Widget>[];
        String? heading;
        for (final workout in workouts) {
          final content = workout.content;
          final name = content == null
              ? null
              : month.format(content.startedAt.toLocal());
          // The locked ones, last, come under no month: when they were is
          // sealed too.
          if (name != null && name != heading) {
            heading = name;
            rows.add(_MonthHeading(name));
          } else if (name == null && heading != null) {
            heading = null;
            rows.add(const Divider());
          }
          rows.add(
            content == null
                ? const _LockedTile()
                : _WorkoutTile(id: workout.id, content: content),
          );
        }
        return ListView(
          // Room for the button to record over the last row.
          // Room for the screen's button, and for what floats over the foot
          // (the navigation bar on a phone), the body's bottom padding.
          padding: EdgeInsets.only(
            bottom: 88 + MediaQuery.paddingOf(context).bottom,
          ),
          children: [
            ?header,
            for (final row in rows)
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    maxWidth: readableContentMaxWidth,
                  ),
                  child: row,
                ),
              ),
          ],
        );
      },
    );
  }
}

class const _MonthHeading(final String name) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 4),
      child: Text(
        name,
        style: theme.textTheme.titleSmall?.copyWith(
          color: theme.colorScheme.primary,
        ),
      ),
    );
  }
}

/// A workout: its icon, name, when it started, and its figures.
class const _WorkoutTile({
  required final String id,
  required final WorkoutContent content,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toString();
    final theme = Theme.of(context);
    final started = content.startedAt.toLocal();
    final when = [
      DateFormat.MMMEd(locale).format(started),
      DateFormat.Hm(locale).format(started),
      if (content.origin case final origin?)
        l10n.workoutFromList(origin.appName ?? origin.app),
    ].join(' · ');
    final metres = content.distanceMetres;
    final moving = content.movingTime;
    final figures = [
      if (metres != null) distanceText(l10n, locale, metres),
      if (moving != null) clockTime(moving),
      if ((metres, moving) case (final metres?, final moving?))
        ?paceText(l10n, locale, content.activity, metres, moving),
    ];
    return ListTile(
      leading: Icon(activityIcon(content.activity)),
      title: Text(workoutTitle(l10n, content)),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(when),
          if (figures.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Wrap(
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
            ),
        ],
      ),
      onTap: () => openWorkoutScreen(context, id),
    );
  }
}

/// A workout this device can't open: shown as locked, never half.
class const _LockedTile() extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return ListTile(
      leading: const Icon(LucideIcons.lock),
      title: Text(l10n.workoutLocked),
      subtitle: Text(l10n.workoutLockedHint),
    );
  }
}
