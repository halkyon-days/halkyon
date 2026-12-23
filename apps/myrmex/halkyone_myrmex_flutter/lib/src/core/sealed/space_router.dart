import 'package:halkyone_myrmex_flutter/src/core/sealed/row_spaces.dart';

/// What [SpaceRouter] asks of the person's database.
abstract interface class RowSpaceLookup() {
  /// The space the row [id] of [table] is stored in, the person's own
  /// among them; null for a row not kept here.
  Future<String?> storedIn(String table, String id);

  /// The shared space of every project stored in one, by its ID.
  Future<Map<String, String>> sharedProjects();

  /// The shared spaces the person only views, by the engine's grants.
  Future<Set<String>> viewOnly();
}

/// [RowSpaces] on the device (ADR 0052, D15, D16), as Halkyon's
/// `SpaceRouter` but for rows whose project or task is sealed inside them:
/// a repository places a new row before writing it, and its gateway writes
/// it there (`SpaceWrites`, ADR 0084, Q6, through [takePlaced]); a
/// row kept here is in the space the database stores it in, the person's
/// own ([person], their account's ID) read as none. A row never changes
/// its space (Halkyon's ADR 0044, D14), so what was read is kept.
class SpaceRouter(
  final RowSpaceLookup _lookup, {

  /// The person, whose own space has their account's ID.
  required final String person,
}) implements RowSpaces {
  /// Rows placed and not stored yet, by their IDs.
  final _placed = <String, String>{};

  /// The shared space of each row read or placed, by its ID; null for the
  /// person's own.
  final _known = <String, String?>{};

  @override
  void place(String id, String space) => _placed[id] = space;

  /// The space the engine stores the new row [id] in: where it was placed,
  /// taken once; null for the person's own.
  String? takePlaced(String id) {
    final space = _placed.remove(id);
    if (space != null) {
      _known[id] = space;
    }
    return space;
  }

  @override
  Future<Map<String, String>> sharedProjects() async {
    final shared = await _lookup.sharedProjects();
    _known.addAll(shared);
    return shared;
  }

  /// Asked anew each time: a member's role may change between syncs.
  @override
  Future<Set<String>> viewOnly() => _lookup.viewOnly();

  @override
  Future<String?> of(String table, String id) async {
    if (_placed[id] case final space?) {
      return space;
    }
    if (_known.containsKey(id)) {
      return _known[id];
    }
    final stored = await _lookup.storedIn(table, id);
    if (stored == null) {
      // Not here (yet): asked again next time.
      return null;
    }
    return _known[id] = stored == person ? null : stored;
  }
}
