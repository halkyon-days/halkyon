import 'dart:math' as math;

import 'package:equatable/equatable.dart';

// Plate maths (ADR 0034, D3): what to load on a bar or a dumbbell handle for
// a weight, from the plates a place has, and the fewest moves between the
// loads of a series. Every weight is in grams, so sums are exact.

/// The plates on a bar or handle: [side], the plates of one side from the
/// inside out, heaviest first, the same on the other; weighing [grams] with
/// the bar, [short] of the target asked for.
final class const PlateLoad({
  required final List<int> side,
  required final int grams,
  required final int short,
}) with Equatable {
  @override
  List<Object?> get props => [side, grams, short];
}

/// What changes between two loads, on each side: [off], the plates taken
/// off from the outside in, then [on], those put on from the inside out.
final class const PlateChange({
  required final List<int> off,
  required final List<int> on,
}) with Equatable {
  /// How many plates move on a side.
  int get count => off.length + on.length;

  @override
  List<Object?> get props => [off, on];
}

/// One set's load in a series: the [target] asked for, the [load] chosen
/// (null for a target below the bar), and the [change] from the load
/// before, the bar alone before the first (null where there is no load).
final class const SeriesStep({
  required final int target,
  required final PlateLoad? load,
  required final PlateChange? change,
}) with Equatable {
  @override
  List<Object?> get props => [target, load, change];
}

/// The load for [target] on a bar or handle weighing [bar], from [plates]
/// (grams by count, all the place has), on [implements] bars or handles at
/// once (2 for a pair of dumbbells, each loaded as the target says): the
/// heaviest not above the target, of those the one of fewest plates; null
/// where the target is below the bar.
PlateLoad? loadFor(
  int target, {
  required int bar,
  required Map<int, int> plates,
  int implements = 1,
}) => switch (_Loads.of(target, bar, plates, implements)) {
  final loads? => loads.load(loads.sides.first),
  null => null,
};

/// The plates taken off and put on, a side, to go from the side [from] to
/// [to]: the inner plates they share stay.
PlateChange movesBetween(List<int> from, List<int> to) {
  var shared = 0;
  while (shared < from.length &&
      shared < to.length &&
      from[shared] == to[shared]) {
    shared++;
  }
  return PlateChange(
    off: from.sublist(shared).reversed.toList(),
    on: to.sublist(shared),
  );
}

/// The loads for [targets] in their order, one after the other on the same
/// bar or handles (as [loadFor]): of the loads weighing what each target
/// gets, those making the fewest plate moves over the whole series, from
/// the bar alone; of series moving as few, the one of fewer plates.
List<SeriesStep> loadSeries(
  List<int> targets, {
  required int bar,
  required Map<int, int> plates,
  int implements = 1,
}) {
  final options = [
    for (final target in targets) _Loads.of(target, bar, plates, implements),
  ];
  // The fewest moves (then plates) reaching each option of each step, and
  // the option before it on that way: a shortest path through the options.
  final costs = <List<(int, int)>>[];
  final before = <List<int>>[];
  List<List<int>> sidesBefore = const [[]];
  var costsBefore = const [(0, 0)];
  for (final loads in options) {
    final sides = loads?.sides ?? const [<int>[]];
    final step = <(int, int)>[];
    final from = <int>[];
    for (final side in sides) {
      var best = (1 << 30, 0);
      var bestFrom = 0;
      for (final (index, earlier) in sidesBefore.indexed) {
        final (moves, plates) = costsBefore[index];
        final cost = (
          moves + movesBetween(earlier, side).count,
          plates + side.length,
        );
        if (cost.$1 < best.$1 || (cost.$1 == best.$1 && cost.$2 < best.$2)) {
          best = cost;
          bestFrom = index;
        }
      }
      step.add(best);
      from.add(bestFrom);
    }
    costs.add(step);
    before.add(from);
    sidesBefore = sides;
    costsBefore = step;
  }
  if (targets.isEmpty) {
    return const [];
  }
  // Back from the cheapest last option.
  var pick = 0;
  for (final (index, cost) in costs.last.indexed) {
    final best = costs.last[pick];
    if (cost.$1 < best.$1 || (cost.$1 == best.$1 && cost.$2 < best.$2)) {
      pick = index;
    }
  }
  final picks = List.filled(targets.length, 0);
  for (var step = targets.length - 1; step >= 0; step--) {
    picks[step] = pick;
    pick = before[step][pick];
  }
  final steps = <SeriesStep>[];
  var side = const <int>[];
  for (final (index, target) in targets.indexed) {
    final loads = options[index];
    if (loads == null) {
      steps.add(SeriesStep(target: target, load: null, change: null));
      side = const [];
      continue;
    }
    final next = loads.sides[picks[index]];
    steps.add(
      SeriesStep(
        target: target,
        load: loads.load(next),
        change: movesBetween(side, next),
      ),
    );
    side = next;
  }
  return steps;
}

/// The loads of the heaviest weight not above a target: every way the
/// plates a side may take make it, fewest plates first.
final class _Loads._(
  final int target,
  final int grams,
  final List<List<int>> sides,
) {
  /// The loads for [target], or null where it is below [bar].
  static _Loads? of(
    int target,
    int bar,
    Map<int, int> plates,
    int implements,
  ) {
    if (target < bar) {
      return null;
    }
    // Heaviest first; each as often as every side of every bar can have it.
    final weights = [
      for (final MapEntry(key: weight, value: count) in plates.entries)
        if (weight > 0 && count ~/ (2 * implements) > 0) weight,
    ]..sort((a, b) => b.compareTo(a));
    final caps = [
      for (final weight in weights) plates[weight]! ~/ (2 * implements),
    ];
    // Counted in the plates' common divisor, so the table stays small.
    final unit = weights.fold(
      0,
      (gcd, weight) => gcd == 0 ? weight : gcd.gcd(weight),
    );
    final budget = unit == 0 ? 0 : (target - bar) ~/ 2 ~/ unit;
    final sizes = [for (final weight in weights) weight ~/ unit];
    // reach[i][x]: whether the plates from the i-th on make x.
    final reach = List.generate(
      weights.length + 1,
      (_) => List.filled(budget + 1, false),
    );
    reach[weights.length][0] = true;
    for (var i = weights.length - 1; i >= 0; i--) {
      for (var x = 0; x <= budget; x++) {
        for (var k = 0; k <= caps[i] && k * sizes[i] <= x; k++) {
          if (reach[i + 1][x - k * sizes[i]]) {
            reach[i][x] = true;
            break;
          }
        }
      }
    }
    var best = budget;
    while (!reach[0][best]) {
      best--;
    }
    final sides = <List<int>>[];
    void collect(int i, int left, List<int> side) {
      if (sides.length >= _maxOptions) {
        return;
      }
      if (i == weights.length) {
        sides.add(side);
        return;
      }
      for (var k = math.min(caps[i], left ~/ sizes[i]); k >= 0; k--) {
        if (reach[i + 1][left - k * sizes[i]]) {
          collect(i + 1, left - k * sizes[i], [
            ...side,
            for (var n = 0; n < k; n++) weights[i],
          ]);
        }
      }
    }

    collect(0, best, const []);
    sides.sort((a, b) => a.length.compareTo(b.length));
    return _Loads._(target, bar + 2 * best * unit, sides);
  }

  /// At most so many loads are weighed against each other for one target.
  static const _maxOptions = 64;

  PlateLoad load(List<int> side) =>
      PlateLoad(side: side, grams: grams, short: target - grams);
}
