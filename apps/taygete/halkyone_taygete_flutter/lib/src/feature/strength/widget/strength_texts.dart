import 'package:halkyone_taygete_flutter/l10n/app_localizations.dart';
import 'package:halkyone_taygete_flutter/src/feature/equipment/widget/equipment_texts.dart';
import 'package:halkyone_taygete_flutter/src/feature/strength/model/exercise.dart';
import 'package:halkyone_taygete_flutter/src/feature/strength/model/exercise_catalogue.dart';
import 'package:halkyone_taygete_flutter/src/feature/strength/model/strength_plan.dart';
import 'package:halkyone_taygete_flutter/src/feature/strength/model/weight_up.dart';

extension StrengthTexts on AppLocalizations {
  /// [exercise]'s name: the catalogue's in the app's language, else the
  /// person's own (or, for a catalogue's this app doesn't know yet, its id).
  String exerciseTitle(Exercise exercise) => switch (exercise) {
    Exercise(:final id?) when catalogued(id) != null => exerciseName(id),
    Exercise(:final name?) => name,
    Exercise(:final id) => id ?? exerciseName(''),
  };

  /// What a place lacks, in a line: "a rack, dip bars".
  String needsList(List<ExerciseNeed> needs) =>
      needs.map((need) => exerciseNeed(need.name)).join(', ');

  /// [set] as planned: "5 × 60 kg", "10 reps", "30 s".
  String setTarget(StrengthSet set, String locale) => switch (set) {
    StrengthSet(:final seconds?) => strengthTargetSeconds(seconds),
    StrengthSet(:final reps?, :final grams?) => strengthTarget(
      reps,
      kilograms(grams, locale),
    ),
    StrengthSet(:final reps?) => strengthTargetReps(reps),
    StrengthSet(:final grams?) => weightKg(kilograms(grams, locale)),
    _ => '',
  };

  /// [plan] in a line: how many exercises and sets.
  String strengthSummary(StrengthPlanContent plan) => strengthPlanSummary(
    plan.exercises.length,
    plan.order.length,
  );

  /// How [weight] is made up, in a line; null where it is taken as typed.
  String? weightUpText(WeightUp weight, String locale) => switch (weight) {
    PlatedWeight(:final bar, :final implements, :final load) =>
      (implements == 1 ? strengthBarAndPlates : strengthHandlesAndPlates)(
        kilograms(bar, locale),
        load.side.isEmpty ? '–' : plateList(load.side, locale),
      ),
    FixedWeight(:final grams, :final short) when short > 0 => strengthFixed(
      kilograms(grams, locale),
    ),
    FixedWeight() => null,
    TypedWeight(madeUp: false) => strengthWeightNotMadeUp,
    TypedWeight() => null,
  };
}

/// [rest] as a clock shows it: `1:30`.
String restText(Duration rest) =>
    '${rest.inMinutes}:${rest.inSeconds.remainder(60).toString().padLeft(2, '0')}';
