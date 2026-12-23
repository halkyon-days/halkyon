import 'package:fractional_indexing_dart/fractional_indexing_dart.dart';

/// The greatest of [positions], after which something new goes at the end;
/// null for none.
String? lastPosition(Iterable<String> positions) {
  String? last;
  for (final position in positions) {
    if (last == null || position.compareTo(last) > 0) {
      last = position;
    }
  }
  return last;
}

/// A position at [index] among [others], the positions of the other items
/// in order: between the one before and the one after. Two devices
/// appending at once can pick the same position; the new one then goes after
/// every item sharing the lower one.
String positionAmong(List<String> others, int index) {
  final at = index.clamp(0, others.length);
  final lower = at > 0 ? others[at - 1] : null;
  String? upper;
  for (final other in others.skip(at)) {
    if (lower == null || other.compareTo(lower) > 0) {
      upper = other;
      break;
    }
  }
  return FractionalIndexing.generateKeyBetween(lower, upper);
}

/// Where an item moved to [index] among [others] (the other items in their
/// order, with their ids) goes: its new position under [movedId], and new
/// positions for others where it needs them. Items that share a position
/// (all those from before an order existed stand at `a0`) leave no room
/// between them, so a run of them around the place gets positions of its
/// own first, in the order shown, the moved item among them.
Map<String, String> placeAmong(
  List<({String id, String position})> others,
  int index,
  String movedId,
) {
  final at = index.clamp(0, others.length);
  final lower = at > 0 ? others[at - 1].position : null;
  final next = at < others.length ? others[at].position : null;
  if (lower == null || next == null || lower != next) {
    return {
      movedId: positionAmong([for (final other in others) other.position], at),
    };
  }
  var start = at - 1;
  while (start > 0 && others[start - 1].position == lower) {
    start--;
  }
  var end = at;
  while (end < others.length && others[end].position == lower) {
    end++;
  }
  final keys = FractionalIndexing.generateNKeysBetween(
    start > 0 ? others[start - 1].position : null,
    end < others.length ? others[end].position : null,
    end - start + 1,
  );
  return {
    for (var i = start; i < at; i++) others[i].id: keys[i - start],
    movedId: keys[at - start],
    for (var i = at; i < end; i++) others[i].id: keys[i - start + 1],
  };
}

/// [items] with the one [isMoved] picks at [toIndex] among the others, as
/// a list shows a row dropped there before its new position is stored;
/// as they are when none is picked.
List<T> movedTo<T>(List<T> items, bool Function(T item) isMoved, int toIndex) {
  final from = items.indexWhere(isMoved);
  if (from < 0) {
    return items;
  }
  final moved = [...items];
  final item = moved.removeAt(from);
  return moved..insert(toIndex.clamp(0, moved.length), item);
}
