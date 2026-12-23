import 'package:equatable/equatable.dart';

/// What Taygete knows of a piece of equipment (ADR 0034, D2), so that plans
/// can rely on it; [own] is the person's, by name, which plans can name but
/// not reason about.
enum EquipmentKind() {
  /// A barbell, taking plates; its own weight given.
  barbell,

  /// An EZ curl bar, taking plates.
  ezBar,

  /// A trap (hex) bar, taking plates.
  trapBar,

  /// A dumbbell handle, taking plates.
  dumbbellHandle,

  /// Weight plates, by weight and count: one set a place.
  plates,

  /// Dumbbells of a fixed weight, by weight and count.
  fixedDumbbells,

  /// Kettlebells, by weight and count.
  kettlebells,

  /// A weight vest, of one weight or adjustable (ADR 0034, D7).
  weightVest,

  /// A bench.
  bench,

  /// A squat or power rack.
  rack,

  /// A pull-up bar.
  pullUpBar,

  /// Dip bars.
  dipBars,

  /// A cable machine.
  cableMachine,

  /// Resistance bands.
  bands,

  /// The person's own, by name.
  own;

  /// Whether it takes plates, with a weight of its own.
  bool get loadable => switch (this) {
    barbell || ezBar || trapBar || dumbbellHandle => true,
    _ => false,
  };

  /// Whether it is counted by weight: plates, fixed dumbbells, kettlebells.
  bool get byWeight => switch (this) {
    plates || fixedDumbbells || kettlebells => true,
    _ => false,
  };

  /// Whether a single weight of its own is written for it.
  bool get weighs => loadable || this == weightVest;

  /// A new item of this kind, as a place usually has it: a barbell of
  /// 20 kg, a handle of 2 kg, an EZ bar of 10 kg, a trap bar of 25 kg, a
  /// weight vest of 10 kg.
  EquipmentItem get usual => EquipmentItem(
    kind: this,
    grams: switch (this) {
      barbell => 20000,
      ezBar => 10000,
      trapBar => 25000,
      dumbbellHandle => 2000,
      weightVest => 10000,
      _ => null,
    },
    count: this == dumbbellHandle ? 2 : 1,
  );
}

/// A piece of equipment at a place: its [kind], its [name] (the person's
/// own's), how many there are ([count]), a loadable one's own weight
/// ([grams]; an adjustable vest's lightest, [gramsUpTo] its heaviest), and
/// what is counted by weight ([weights]: grams by count).
final class const EquipmentItem({
  required final EquipmentKind kind,
  final String? name,
  final int count = 1,
  final int? grams,
  final int? gramsUpTo,
  final Map<int, int> weights = const {},
}) with Equatable {
  EquipmentItem copyWith({
    String? name,
    int? count,
    int? grams,
    int? gramsUpTo,
    Map<int, int>? weights,
  }) => EquipmentItem(
    kind: kind,
    name: name ?? this.name,
    count: count ?? this.count,
    grams: grams ?? this.grams,
    gramsUpTo: gramsUpTo ?? this.gramsUpTo,
    weights: weights ?? this.weights,
  );

  @override
  List<Object?> get props => [kind, name, count, grams, gramsUpTo, weights];
}

/// A place the person trains at (ADR 0034): its [name] and its [items].
final class const PlaceContent({
  required final String name,
  final List<EquipmentItem> items = const [],
}) with Equatable {
  /// What a home usually has: a barbell, two dumbbell handles, plates
  /// (two each of 20, 10 and 5 kg, four each of 2.5 and 1.25 kg), a
  /// bench and a pull-up bar.
  factory home(String name) => PlaceContent(
    name: name,
    items: [
      EquipmentKind.barbell.usual,
      EquipmentKind.dumbbellHandle.usual,
      const EquipmentItem(
        kind: EquipmentKind.plates,
        weights: {20000: 2, 10000: 2, 5000: 2, 2500: 4, 1250: 4},
      ),
      EquipmentKind.bench.usual,
      EquipmentKind.pullUpBar.usual,
    ],
  );

  /// What a gym usually has: bars, plates of every common weight, fixed
  /// dumbbells from 2 to 30 kg, kettlebells, benches, racks, dip bars and
  /// cables.
  factory gym(String name) => PlaceContent(
    name: name,
    items: [
      EquipmentKind.barbell.usual.copyWith(count: 4),
      EquipmentKind.ezBar.usual,
      EquipmentKind.trapBar.usual,
      const EquipmentItem(
        kind: EquipmentKind.plates,
        weights: {
          25000: 8,
          20000: 8,
          15000: 8,
          10000: 8,
          5000: 8,
          2500: 8,
          1250: 8,
        },
      ),
      EquipmentItem(
        kind: EquipmentKind.fixedDumbbells,
        weights: {
          for (var kg = 2; kg <= 10; kg += 2) kg * 1000: 2,
          for (var kg = 12; kg <= 30; kg += 2) kg * 1000: 2,
        },
      ),
      const EquipmentItem(
        kind: EquipmentKind.kettlebells,
        weights: {8000: 1, 12000: 1, 16000: 1, 20000: 1, 24000: 1},
      ),
      EquipmentKind.bench.usual.copyWith(count: 4),
      EquipmentKind.rack.usual.copyWith(count: 2),
      EquipmentKind.pullUpBar.usual,
      EquipmentKind.dipBars.usual,
      EquipmentKind.cableMachine.usual,
    ],
  );

  /// The plates, grams by count, all the place has.
  Map<int, int> get plates => {
    for (final item in items)
      if (item.kind == EquipmentKind.plates) ...item.weights,
  };

  /// What takes plates.
  List<EquipmentItem> get loadable => [
    for (final item in items)
      if (item.kind.loadable) item,
  ];

  PlaceContent copyWith({String? name, List<EquipmentItem>? items}) =>
      PlaceContent(name: name ?? this.name, items: items ?? this.items);

  @override
  List<Object?> get props => [name, items];
}

/// A place as the person's devices keep it: its id and what it is, or
/// [content] null where it doesn't open here: shown as locked, never half.
final class const StoredPlace(final String id, final PlaceContent? content)
    with Equatable {
  @override
  List<Object?> get props => [id, content];
}
