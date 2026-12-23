import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_taygete_flutter/l10n/app_localizations.dart';
import 'package:halkyone_taygete_flutter/src/app/taygete_dependencies.dart';
import 'package:halkyone_taygete_flutter/src/feature/equipment/bloc/places_cubit.dart';
import 'package:halkyone_taygete_flutter/src/feature/equipment/model/equipment.dart';
import 'package:halkyone_taygete_flutter/src/feature/strength/bloc/strength_plans_cubit.dart';
import 'package:halkyone_taygete_flutter/src/feature/strength/model/exercise.dart';
import 'package:halkyone_taygete_flutter/src/feature/strength/model/strength_plan.dart';
import 'package:halkyone_taygete_flutter/src/feature/strength/widget/strength_plan_screen.dart';
import 'package:halkyone_taygete_flutter/src/feature/strength/widget/strength_session_screen.dart';
import 'package:halkyone_taygete_flutter/src/feature/strength/widget/strength_texts.dart';
import 'package:halkyone_taygete_flutter/src/feature/workout/model/workout.dart';
import 'package:halkyone_taygete_flutter/src/feature/workout/widget/workout_texts.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// The Strength card (ADR 0035, D8): Start offering the strength plans,
/// or Carry on where a session is under way on this device.
class const StrengthCard({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    // Read anew as the plans change: a session ends by saving a workout.
    context.watch<StrengthPlansCubit>();
    final kept = PersonScope.of<TaygetePerson>(context).strengthSession.read();
    return SectionCard(
      padding: EdgeInsets.zero,
      child: ListTile(
        leading: Icon(activityIcon(Activity.strength)),
        title: Text(l10n.activityStrengthCard),
        subtitle: kept == null ? null : Text(l10n.strengthCarryOn),
        trailing: FilledButton.tonal(
          onPressed: () => unawaited(
            kept == null
                ? _choose(context)
                : openStrengthSession(context, kept),
          ),
          child: Text(
            kept == null ? l10n.strengthStart : l10n.strengthCarryOnAction,
          ),
        ),
      ),
    );
  }

  /// The plans to start, or how to make one.
  Future<void> _choose(BuildContext context) async {
    final l10n = AppLocalizations.of(context);
    final plans = [
      for (final plan in context.read<StrengthPlansCubit>().state.visible)
        ?plan.content,
    ];
    final place = context.read<PlacesCubit>().state.chosen?.content;
    final chosen = await showAdaptiveSheet<StrengthPlanContent>(
      context,
      builder: (context) => SheetScaffold(
        title: l10n.strengthChoosePlan,
        body: plans.isEmpty
            ? Padding(
                padding: const EdgeInsets.all(24),
                child: Text(l10n.strengthNoPlans, textAlign: TextAlign.center),
              )
            : Column(
                children: [
                  for (final plan in plans)
                    _PlanTile(
                      plan: plan,
                      place: place,
                      onTap: () => Navigator.of(context).pop(plan),
                    ),
                ],
              ),
      ),
    );
    if (chosen != null && context.mounted) {
      await startStrengthSession(context, chosen);
    }
  }
}

/// The strength plans (ADR 0035, D8) under their heading: each with what it
/// holds and what the place chosen lacks for it (D4), opening its editor,
/// Start beside it; a new one.
class const StrengthPlansSection({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final place = context.select<PlacesCubit, PlaceContent?>(
      (cubit) => cubit.state.chosen?.content,
    );
    return BlocBuilder<StrengthPlansCubit, StrengthPlansState>(
      builder: (context, state) => Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: readableContentMaxWidth),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
                child: Text(
                  l10n.strengthPlansHeading,
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: theme.colorScheme.primary,
                  ),
                ),
              ),
              ListTile(
                leading: const Icon(LucideIcons.plus),
                title: Text(l10n.strengthPlansNew),
                subtitle: state.loaded && state.visible.isEmpty
                    ? Text(l10n.strengthPlansEmpty)
                    : null,
                onTap: () => unawaited(
                  openStrengthPlanScreen(
                    context,
                    const StrengthPlanContent(name: ''),
                  ),
                ),
              ),
              for (final plan in state.visible)
                switch (plan.content) {
                  final content? => _PlanTile(
                    plan: content,
                    place: place,
                    onTap: () => unawaited(
                      openStrengthPlanScreen(context, content, id: plan.id),
                    ),
                    trailing: IconButton(
                      tooltip: l10n.strengthStart,
                      icon: const Icon(LucideIcons.play),
                      onPressed: () =>
                          unawaited(startStrengthSession(context, content)),
                    ),
                  ),
                  null => ListTile(
                    leading: const Icon(LucideIcons.lock),
                    title: Text(l10n.strengthPlanLocked),
                  ),
                },
            ],
          ),
        ),
      ),
    );
  }
}

/// A strength plan in a list: its name, what it holds, and what [place]
/// lacks for it.
class const _PlanTile({
  required final StrengthPlanContent plan,
  required final PlaceContent? place,
  required final VoidCallback onTap,
  final Widget? trailing,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final missing = switch (place) {
      final place? => plan.missingAt(place),
      null => const <ExerciseNeed>[],
    };
    return ListTile(
      leading: Icon(activityIcon(Activity.strength)),
      title: Text(plan.name, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: Text.rich(
        TextSpan(
          children: [
            TextSpan(text: l10n.strengthSummary(plan)),
            if (missing.isNotEmpty)
              TextSpan(
                text: '\n${l10n.strengthMissing(l10n.needsList(missing))}',
                style: TextStyle(color: theme.colorScheme.error),
              ),
          ],
        ),
      ),
      trailing: trailing,
      onTap: onTap,
    );
  }
}
