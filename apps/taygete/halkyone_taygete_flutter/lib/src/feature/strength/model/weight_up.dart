import 'package:equatable/equatable.dart';
import 'package:halkyone_taygete_flutter/src/feature/equipment/model/equipment.dart';
import 'package:halkyone_taygete_flutter/src/feature/equipment/model/plate_maths.dart';
import 'package:halkyone_taygete_flutter/src/feature/strength/model/exercise.dart';

/// How a set's weight is made up at a place (ADR 0035, D7).
sealed class const WeightUp() with Equatable {
  /// What it weighs, each implement: what the set is done with.
  int get grams;
}

/// On a bar or handles of [bar] grams, [implements] at once, with [load]'s
/// plates.
final class const PlatedWeight({
  required final int bar,
  required final int implements,
  required final PlateLoad load,
}) extends WeightUp {
  @override
  int get grams => load.grams;

  @override
  List<Object?> get props => [bar, implements, load];
}

/// A fixed dumbbell or kettlebell of [grams], [short] of what was asked.
final class const FixedWeight({
  required final EquipmentKind kind,
  @override required final int grams,
  required final int short,
}) extends WeightUp {
  @override
  List<Object?> get props => [kind, grams, short];
}

/// Taken as asked: a cable's stack, weight added to the body, or what the
/// place has nothing to make up from ([madeUp] false).
final class const TypedWeight(
  @override final int grams, {
  final bool madeUp = true,
}) extends WeightUp {
  @override
  List<Object?> get props => [grams, madeUp];
}

/// The weight vest at [place], which what the body lifts can add
/// (ADR 0034, D7); null without one.
EquipmentItem? vestAt(PlaceContent? place) => place?.items
    .where((item) => item.kind == EquipmentKind.weightVest)
    .firstOrNull;

/// The bar or handles [load] takes plates on at [place], with the
/// implements at once; null where it has none.
({int bar, int implements})? _barFor(ExerciseLoad load, PlaceContent place) {
  final (kind, implements) = switch (load) {
    ExerciseLoad.barbell => (EquipmentKind.barbell, 1),
    ExerciseLoad.ezBar => (EquipmentKind.ezBar, 1),
    ExerciseLoad.trapBar => (EquipmentKind.trapBar, 1),
    ExerciseLoad.dumbbellPair => (EquipmentKind.dumbbellHandle, 2),
    ExerciseLoad.dumbbell => (EquipmentKind.dumbbellHandle, 1),
    _ => (null, 0),
  };
  if (kind == null || place.plates.isEmpty) {
    return null;
  }
  for (final item in place.loadable) {
    if (item.kind == kind && item.count >= implements && item.grams != null) {
      return (bar: item.grams!, implements: implements);
    }
  }
  return null;
}

/// The fixed weight of [kind] nearest at or below [grams] that [place] has
/// at least [count] of; null where none is.
FixedWeight? _fixed(
  EquipmentKind kind,
  int grams,
  PlaceContent place, {
  required int count,
}) {
  int? best;
  for (final item in place.items) {
    if (item.kind != kind) {
      continue;
    }
    for (final MapEntry(key: weight, value: held) in item.weights.entries) {
      if (held >= count && weight <= grams && (best == null || weight > best)) {
        best = weight;
      }
    }
  }
  return best == null
      ? null
      : FixedWeight(kind: kind, grams: best, short: grams - best);
}

/// How [grams] is made up for an exercise loaded with [load] at [place]
/// (ADR 0035, D7): a pair of dumbbells from a fixed pair at or below it,
/// else two handles with plates; one dumbbell or a kettlebell the nearest
/// at or below; a bar's plates by the plate maths; the rest as typed.
/// [TypedWeight] with `madeUp` false where nothing at the place makes it up.
WeightUp weightUp(ExerciseLoad load, int grams, PlaceContent place) {
  switch (load) {
    case ExerciseLoad.dumbbellPair || ExerciseLoad.dumbbell:
      final count = load == ExerciseLoad.dumbbellPair ? 2 : 1;
      final fixed = _fixed(
        EquipmentKind.fixedDumbbells,
        grams,
        place,
        count: count,
      );
      // An exact fixed pair is quicker than loading handles.
      if (fixed != null && fixed.short == 0) {
        return fixed;
      }
      if (_barFor(load, place) case final bar?) {
        final plated = loadFor(
          grams,
          bar: bar.bar,
          plates: place.plates,
          implements: bar.implements,
        );
        if (plated != null && (fixed == null || plated.grams > fixed.grams)) {
          return PlatedWeight(
            bar: bar.bar,
            implements: bar.implements,
            load: plated,
          );
        }
      }
      return fixed ?? TypedWeight(grams, madeUp: false);
    case ExerciseLoad.kettlebell:
      return _fixed(EquipmentKind.kettlebells, grams, place, count: 1) ??
          TypedWeight(grams, madeUp: false);
    case ExerciseLoad.barbell || ExerciseLoad.ezBar || ExerciseLoad.trapBar:
      final bar = _barFor(load, place);
      final plated = bar == null
          ? null
          : loadFor(grams, bar: bar.bar, plates: place.plates);
      return plated == null
          ? TypedWeight(grams, madeUp: false)
          : PlatedWeight(bar: bar!.bar, implements: 1, load: plated);
    case ExerciseLoad.cable || ExerciseLoad.band || ExerciseLoad.body:
      return TypedWeight(grams);
  }
}

/// The plates of an exercise's sets of [targets] grams on a bar at
/// [place], one after the other, making the fewest moves (ADR 0035, D7;
/// `loadSeries`); null where it isn't loaded with plates there.
List<SeriesStep>? plateSeries(
  ExerciseLoad load,
  List<int> targets,
  PlaceContent place,
) {
  if (load != ExerciseLoad.barbell &&
      load != ExerciseLoad.ezBar &&
      load != ExerciseLoad.trapBar) {
    return null;
  }
  final bar = _barFor(load, place);
  if (bar == null) {
    return null;
  }
  return loadSeries(targets, bar: bar.bar, plates: place.plates);
}
