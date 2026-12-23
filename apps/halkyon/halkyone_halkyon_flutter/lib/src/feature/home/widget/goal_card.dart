import 'dart:math' as math;

import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/core/widget/home_card.dart';
import 'package:halkyone_halkyon_flutter/src/feature/home/model/study_goal.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// The study goal, under its name with a pencil to change it: a ring of how
/// far the period got, with what is still to go; without a goal, an
/// invitation to set one.
/// Tapping opens the goal's sheet.
class const GoalCard({
  /// The goal; null without one.
  required final StudyGoal? goal,

  /// How many cards were rated in its period.
  required final int progress,

  /// Called with the goal set, or null once removed.
  required final ValueChanged<StudyGoal?> onChanged,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final goal = this.goal;
    final small = theme.textTheme.bodySmall?.copyWith(
      color: colors.onSurfaceVariant,
    );
    Future<void> edit() async {
      final result = await showAdaptiveSheet<_GoalResult>(
        context,
        builder: (context) => _GoalSheet(initial: goal),
      );
      if (result != null) {
        onChanged(result.goal);
      }
    }

    if (goal == null) {
      return HomeCard(
        title: l10n.goalSetTitle,
        icon: LucideIcons.target,
        trailing: const Icon(LucideIcons.chevronRight),
        onTap: edit,
        child: Text(l10n.goalEmptySubtitle, style: small),
      );
    }
    return HomeCard(
      title: goal.period == GoalPeriod.day
          ? l10n.goalDailyHeadline
          : l10n.goalWeeklyHeadline,
      trailing: Icon(LucideIcons.pencil, size: 18, color: colors.outline),
      onTap: edit,
      child: Row(
        children: [
          _Ring(progress: progress, target: goal.target),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  goal.period == GoalPeriod.day
                      ? l10n.goalProgressToday(progress, goal.target)
                      : l10n.goalProgressThisWeek(progress, goal.target),
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 2),
                if (progress >= goal.target)
                  Row(
                    children: [
                      Icon(
                        LucideIcons.circleCheck,
                        size: 16,
                        color: colors.primary,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        l10n.goalMet,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colors.primary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  )
                else
                  Text(
                    l10n.goalRemaining(goal.target - progress),
                    style: small,
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// How far the period got, as a ring with the count inside.
class const _Ring({required final int progress, required final int target})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SizedBox.square(
      dimension: 56,
      child: Stack(
        alignment: Alignment.center,
        children: [
          SizedBox.expand(
            child: CircularProgressIndicator(
              value: math.min(1, progress / target),
              strokeWidth: 5,
              backgroundColor: theme.colorScheme.surfaceContainerHighest,
              color: theme.colorScheme.primary,
            ),
          ),
          Text(
            '$progress',
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

/// What the goal sheet ends with: the goal set, or null once removed.
typedef _GoalResult = ({StudyGoal? goal});

/// Setting the study goal: a day or a week, and how many cards; saving
/// across the sheet's width, and removing an existing one below it.
class const _GoalSheet({required final StudyGoal? initial})
    extends StatefulWidget {
  @override
  State<_GoalSheet> createState() => _GoalSheetState();
}

class _GoalSheetState() extends State<_GoalSheet> {
  late var _period = widget.initial?.period ?? GoalPeriod.day;
  late var _target = widget.initial?.target ?? StudyGoal.defaultTarget;

  void _setTarget(int target) => setState(
    () => _target = target.clamp(StudyGoal.minTarget, StudyGoal.maxTarget),
  );

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final daily = _period == GoalPeriod.day;
    return SheetScaffold(
      title: widget.initial == null ? l10n.goalSetTitle : l10n.goalEditTitle,
      footer: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          FilledButton(
            onPressed: () => Navigator.of(
              context,
            ).pop((goal: StudyGoal(period: _period, target: _target))),
            child: Text(l10n.goalSave),
          ),
          if (widget.initial != null) ...[
            const SizedBox(height: 8),
            TextButton(
              onPressed: () => Navigator.of(context).pop((goal: null)),
              style: TextButton.styleFrom(
                foregroundColor: theme.colorScheme.error,
              ),
              child: Text(l10n.goalRemove),
            ),
          ],
        ],
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 4),
          Text(
            daily ? l10n.goalDescriptionDaily : l10n.goalDescriptionWeekly,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 20),
          Text(l10n.goalPeriod, style: theme.textTheme.titleSmall),
          const SizedBox(height: 8),
          SegmentedButton<GoalPeriod>(
            segments: [
              ButtonSegment(
                value: GoalPeriod.day,
                label: Text(l10n.goalPerDay),
              ),
              ButtonSegment(
                value: GoalPeriod.week,
                label: Text(l10n.goalPerWeek),
              ),
            ],
            selected: {_period},
            onSelectionChanged: (selection) =>
                setState(() => _period = selection.single),
          ),
          const SizedBox(height: 20),
          Text(
            daily ? l10n.goalCardsPerDay : l10n.goalCardsPerWeek,
            style: theme.textTheme.titleSmall,
          ),
          const SizedBox(height: 8),
          // In steps of 5, as the study options count (decided 2026-10-11);
          // any number in between is typed.
          CountStepper(
            value: '$_target',
            number: _target,
            style: theme.textTheme.titleMedium,
            onFewer: canStepDown(_target, _step)
                ? () => _setTarget(stepDown(_target, _step))
                : null,
            onMore: _target < StudyGoal.maxTarget
                ? () => _setTarget(
                    stepUp(_target, _step, max: StudyGoal.maxTarget),
                  )
                : null,
            onTyped: (typed) => _setTarget(
              typed.clamp(StudyGoal.minTarget, StudyGoal.maxTarget),
            ),
          ),
        ],
      ),
    );
  }
}

/// How far the goal moves at a step.
const _step = 5;
