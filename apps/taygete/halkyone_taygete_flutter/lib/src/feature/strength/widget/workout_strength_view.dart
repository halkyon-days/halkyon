import 'package:halkyone_taygete_flutter/l10n/app_localizations.dart';
import 'package:halkyone_taygete_flutter/src/feature/equipment/widget/equipment_texts.dart';
import 'package:halkyone_taygete_flutter/src/feature/strength/model/strength_done.dart';
import 'package:halkyone_taygete_flutter/src/feature/strength/model/strength_plan.dart';
import 'package:halkyone_taygete_flutter/src/feature/strength/widget/strength_texts.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:material_ui/material_ui.dart';

/// What a strength workout did (ADR 0035, D3), on its page: where, how many
/// sets and how much was moved, then each exercise with its sets as done.
class const WorkoutStrengthView(final WorkoutStrength strength, {super.key})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context).toString();
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodyMedium?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          [
            if (strength.placeName case final place?)
              l10n.strengthTrainsAt(place),
            l10n.strengthWorkoutSets(strength.sets.length),
            if (strength.volumeGrams > 0)
              l10n.strengthWorkoutVolume(
                kilograms(strength.volumeGrams, locale),
              ),
          ].join(' · '),
          style: muted,
        ),
        for (final (exercise, sets) in strength.byExercise) ...[
          const SizedBox(height: 12),
          SectionCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  l10n.exerciseTitle(exercise),
                  style: theme.textTheme.titleMedium,
                ),
                const SizedBox(height: 4),
                for (final (index, set) in sets.indexed)
                  Row(
                    children: [
                      SizedBox(
                        width: 28,
                        child: Text('${index + 1}', style: muted),
                      ),
                      Text(
                        l10n.setTarget(
                          StrengthSet(
                            reps: set.reps,
                            seconds: set.seconds,
                            grams: set.grams,
                          ),
                          locale,
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}
