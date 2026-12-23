import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_halkyon_core/core/sync/fractional_position.dart';

void main() {
  test('the last position is the greatest, or none', () {
    expect(lastPosition(['a1', 'a3', 'a2']), 'a3');
    expect(lastPosition(const []), isNull);
  });

  test('a position goes between its neighbours, at the start and at the '
      'end', () {
    const others = ['a1', 'a2'];

    expect(positionAmong(others, 0).compareTo('a1'), lessThan(0));
    final between = positionAmong(others, 1);
    expect(between.compareTo('a1'), greaterThan(0));
    expect(between.compareTo('a2'), lessThan(0));
    expect(positionAmong(others, 2).compareTo('a2'), greaterThan(0));
    // Past either end, it stays at that end.
    expect(positionAmong(others, 9).compareTo('a2'), greaterThan(0));
  });

  test('after two items sharing a position, it goes after both', () {
    const others = ['a1', 'a1', 'a2'];

    final position = positionAmong(others, 1);

    expect(position.compareTo('a1'), greaterThan(0));
    expect(position.compareTo('a2'), lessThan(0));
  });

  group('placing among others', () {
    List<({String id, String position})> rows(List<String> positions) => [
      for (final (i, position) in positions.indexed)
        (id: 'r$i', position: position),
    ];

    /// The ids in the order [moved] and the others now sort in.
    List<String> order(
      List<({String id, String position})> others,
      Map<String, String> placed,
    ) {
      final all = {
        for (final other in others) other.id: other.position,
        ...placed,
      };
      return all.keys.toList()..sort(
        (a, b) => switch (all[a]!.compareTo(all[b]!)) {
          0 => a.compareTo(b),
          final order => order,
        },
      );
    }

    test('between neighbours apart, only the item moves', () {
      final others = rows(['a1', 'a2']);

      final placed = placeAmong(others, 1, 'x');

      expect(placed.keys, ['x']);
      expect(order(others, placed), ['r0', 'x', 'r1']);
    });

    test('into a run sharing one position, the run gets positions of its '
        'own around the item, in the order shown', () {
      final others = rows(['a0', 'a0', 'a0', 'a0', 'a5']);

      for (final index in [1, 2, 3]) {
        final placed = placeAmong(others, index, 'x');
        final expected = [for (final other in others) other.id]
          ..insert(index, 'x');
        expect(order(others, placed), expected, reason: 'at $index');
      }
    });

    test('before or after a run, the run stays as it is', () {
      final others = rows(['a0', 'a0', 'a0']);

      expect(placeAmong(others, 0, 'x').keys, ['x']);
      expect(placeAmong(others, 3, 'x').keys, ['x']);
    });
  });
}
