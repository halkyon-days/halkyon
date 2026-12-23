import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_taygete_flutter/src/feature/equipment/model/plate_maths.dart';

void main() {
  // A home's plates, in grams by weight: two of each but four 1.25 kg.
  const home = {20000: 2, 10000: 2, 5000: 2, 2500: 2, 1250: 4};

  group('a load (ADR 0034, D3)', () {
    test('the same on both sides, heaviest inside, the plates a side may '
        'take only as often as the place has them twice', () {
      final load = loadFor(60000, bar: 20000, plates: home)!;

      expect(load.side, [20000]);
      expect(load.grams, 60000);
      expect(load.short, 0);

      expect(loadFor(77500, bar: 20000, plates: home)!.side, [
        20000,
        5000,
        2500,
        1250,
      ]);
    });

    test('never heavier than the target: the heaviest load below it, and '
        'how far below', () {
      final load = loadFor(61000, bar: 20000, plates: home)!;

      expect(load.grams, 60000);
      expect(load.short, 1000);
    });

    test('of loads that weigh the same, the one of fewest plates', () {
      // 2 × 1.25 kg or one 2.5 kg a side make 25 kg alike.
      expect(loadFor(25000, bar: 20000, plates: home)!.side, [2500]);
    });

    test('the bar alone where the target is below its first plates; '
        'nothing below the bar', () {
      expect(loadFor(21000, bar: 20000, plates: home)!.side, isEmpty);
      expect(loadFor(15000, bar: 20000, plates: home), isNull);
    });

    test('a pair of dumbbells takes four of a plate, two handles of two '
        'sides', () {
      // Four 1.25 kg, two of everything else: only 1.25 kg go on a pair.
      final pair = loadFor(10000, bar: 2000, plates: home, implements: 2)!;

      expect(pair.side, [1250]);
      expect(pair.grams, 4500);
    });

    test('everything the place has, where the target is beyond it', () {
      final load = loadFor(500000, bar: 20000, plates: home)!;

      expect(load.side, [20000, 10000, 5000, 2500, 1250, 1250]);
      expect(load.grams, 20000 + 2 * 40000);
    });
  });

  group('moves between loads', () {
    test('the inner plates stay as long as the next load starts with them; '
        'the rest come off from the outside, and the next go on', () {
      final change = movesBetween([20000, 5000, 2500], [20000, 10000]);

      expect(change.off, [2500, 5000]);
      expect(change.on, [10000]);
      expect(change.count, 3);
    });

    test('a series takes, of the loads weighing what each set asks, those '
        'that make the fewest moves over the whole series', () {
      const plates = {10000: 2, 5000: 4, 2500: 2};
      // 40 kg is 10 kg a side, or 5 + 5; 50 kg only 10 + 5. From 10, 50 kg
      // adds one plate a side; from 5 + 5 it would change all of them.
      final series = loadSeries(
        [30000, 40000, 50000],
        bar: 20000,
        plates: plates,
      );

      expect(
        [for (final step in series) step.load?.side],
        [
          [5000],
          [10000],
          [10000, 5000],
        ],
      );
      expect(series[2].change!.off, isEmpty);
      expect(series[2].change!.on, [5000]);
    });

    test('a series keeps an inner plate rather than the fewest plates, where '
        'that saves moves', () {
      const plates = {10000: 2, 5000: 4};
      // 40 kg alone is 10 kg a side; after 30 kg (5 kg a side), 5 + 5
      // takes one move where 10 takes two.
      final series = loadSeries([30000, 40000], bar: 20000, plates: plates);

      expect(series[1].load!.side, [5000, 5000]);
      expect(series[1].change!.count, 1);
    });

    test('a target below the bar has no load in a series, and the next '
        'starts from the bar', () {
      final series = loadSeries([15000, 30000], bar: 20000, plates: home);

      expect(series.first.load, isNull);
      expect(series[1].change!.on, [5000]);
    });
  });
}
