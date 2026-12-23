import 'package:equatable/equatable.dart';
import 'package:halkyone_taygete_flutter/src/feature/equipment/model/equipment.dart';

/// What an exercise needs at a place (ADR 0035, D1), each met by some of
/// its equipment.
enum ExerciseNeed() {
  barbell,
  ezBar,
  trapBar,

  /// A pair of dumbbells or one: fixed dumbbells, or handles with plates.
  dumbbells,
  kettlebell,
  bench,
  rack,
  pullUpBar,
  dipBars,
  cableMachine,
  bands;

  /// Whether [place] has what this needs.
  bool metBy(PlaceContent place) {
    bool has(EquipmentKind kind) => place.items.any(
      (item) =>
          item.kind == kind &&
          (item.kind.byWeight ? item.weights.isNotEmpty : item.count > 0),
    );
    bool plated(EquipmentKind kind) => has(kind) && place.plates.isNotEmpty;
    return switch (this) {
      barbell => plated(EquipmentKind.barbell),
      ezBar => plated(EquipmentKind.ezBar),
      trapBar => plated(EquipmentKind.trapBar),
      dumbbells =>
        has(EquipmentKind.fixedDumbbells) ||
            plated(EquipmentKind.dumbbellHandle),
      kettlebell => has(EquipmentKind.kettlebells),
      bench => has(EquipmentKind.bench),
      rack => has(EquipmentKind.rack),
      pullUpBar => has(EquipmentKind.pullUpBar),
      dipBars => has(EquipmentKind.dipBars),
      cableMachine => has(EquipmentKind.cableMachine),
      bands => has(EquipmentKind.bands),
    };
  }
}

/// What an exercise's weight is made up of (ADR 0035, D7).
enum ExerciseLoad() {
  barbell,
  ezBar,
  trapBar,

  /// A dumbbell in each hand.
  dumbbellPair,

  /// One dumbbell, held in both hands or one at a time.
  dumbbell,
  kettlebell,

  /// A cable machine's stack: the weight as set on it.
  cable,

  /// A band: no weight.
  band,

  /// The body alone, or with weight added as typed.
  body;

  /// Whether a plan gives it a weight.
  bool get weighted => this != band && this != body;
}

/// How an exercise moves, by which a swap is found (ADR 0035, D4).
enum MovementPattern() {
  squat,
  lunge,
  hinge,
  horizontalPush,
  verticalPush,
  horizontalPull,
  verticalPull,
  curl,
  extension,
  raise,
  calf,
  core,
  carry,
}

/// An exercise (ADR 0035, D1): one of the catalogue's, by its [id] (whose
/// name is the app's text), or the person's own, by its [name]; what it
/// [needs], what it is loaded with, how it moves, and whether it is held
/// for a time rather than counted.
final class const Exercise({
  final String? id,
  final String? name,
  final List<ExerciseNeed> needs = const [],
  required final ExerciseLoad load,
  required final MovementPattern pattern,
  final bool timed = false,
}) with Equatable {
  /// Whether it is the catalogue's.
  bool get catalogued => id != null;

  /// What [place] lacks for it; nothing where it can be done there.
  List<ExerciseNeed> missingAt(PlaceContent place) => [
    for (final need in needs)
      if (!need.metBy(place)) need,
  ];

  @override
  List<Object?> get props => [id, name, needs, load, pattern, timed];
}
