import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_taygete_flutter/src/feature/equipment/model/equipment.dart';
import 'package:halkyone_taygete_flutter/src/feature/equipment/model/plate_maths.dart';
import 'package:halkyone_taygete_flutter/src/feature/strength/model/exercise.dart';
import 'package:halkyone_taygete_flutter/src/feature/strength/model/weight_up.dart';

/// How a set's weight is made up at a place (ADR 0035, D7).
void main() {
  final home = PlaceContent.home('Home');
  final gym = PlaceContent.gym('Gym');

  test("a bar's weight is the plate maths' on the place's bar", () {
    expect(
      weightUp(ExerciseLoad.barbell, 80000, home),
      const PlatedWeight(
        bar: 20000,
        implements: 1,
        load: PlateLoad(side: [20000, 10000], grams: 80000, short: 0),
      ),
    );
  });

  test('a pair of dumbbells takes a fixed pair where it has one, else two '
      'handles with plates', () {
    expect(
      weightUp(ExerciseLoad.dumbbellPair, 12000, gym),
      const FixedWeight(
        kind: EquipmentKind.fixedDumbbells,
        grams: 12000,
        short: 0,
      ),
    );
    // Home: handles of 2 kg, four of each of 2.5 and 1.25 kg: 2 + 2 × 2.5.
    expect(
      weightUp(ExerciseLoad.dumbbellPair, 7000, home),
      const PlatedWeight(
        bar: 2000,
        implements: 2,
        load: PlateLoad(side: [2500], grams: 7000, short: 0),
      ),
    );
  });

  test('a kettlebell is the nearest at or below; with none, the weight is '
      'taken as typed, not made up', () {
    expect(
      weightUp(ExerciseLoad.kettlebell, 18000, gym),
      const FixedWeight(
        kind: EquipmentKind.kettlebells,
        grams: 16000,
        short: 2000,
      ),
    );
    expect(
      weightUp(ExerciseLoad.kettlebell, 18000, home),
      const TypedWeight(18000, madeUp: false),
    );
  });

  test("a cable's stack and the body take the weight as typed", () {
    expect(
      weightUp(ExerciseLoad.cable, 35000, gym),
      const TypedWeight(35000),
    );
    expect(weightUp(ExerciseLoad.body, 10000, home), const TypedWeight(10000));
  });

  test("a bar's sets are loaded for the fewest moves over them", () {
    final series = plateSeries(ExerciseLoad.barbell, [60000, 80000], home)!;
    expect(series.map((step) => step.load?.side), [
      [20000],
      [20000, 10000],
    ]);
    expect(series.last.change, const PlateChange(off: [], on: [10000]));
    expect(plateSeries(ExerciseLoad.dumbbellPair, [7000], home), isNull);
  });

  test(
    'a place offers its weight vest to what the body lifts (ADR 0034, D7)',
    () {
      const vest = EquipmentItem(
        kind: EquipmentKind.weightVest,
        grams: 6000,
        gramsUpTo: 10000,
      );
      expect(vestAt(const PlaceContent(name: 'Home', items: [vest])), vest);
      expect(vestAt(home), isNull);
      expect(vestAt(null), isNull);
    },
  );
}
