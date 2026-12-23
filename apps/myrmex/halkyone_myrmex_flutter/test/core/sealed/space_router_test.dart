import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_myrmex_flutter/src/core/sealed/space_router.dart';

/// Which space each row is in on the device (ADR 0052, D15, D16): a row
/// placed before it is written goes where it was placed, once; a row kept
/// here is in the space the database stores it in, the person's own read
/// as none.
void main() {
  const me = '01a1c000-0000-7000-8000-0000000000aa';
  const shared = '01a1c000-0000-7000-8000-00000000000a';

  late _Lookup lookup;
  late SpaceRouter router;

  setUp(() {
    lookup = _Lookup();
    router = SpaceRouter(lookup, person: me);
  });

  test('a row placed is in its space before it is stored, and the engine '
      'takes the place once', () async {
    router.place('t1', shared);

    expect(await router.of('task', 't1'), shared);
    expect(router.takePlaced('t1'), shared);
    expect(router.takePlaced('t1'), isNull);
    // Stored now: the database says the same.
    lookup.stored['t1'] = shared;
    expect(await router.of('task', 't1'), shared);
  });

  test("a row stored in the person's own space is in none shared", () async {
    lookup.stored['p1'] = me;

    expect(await router.of('project', 'p1'), isNull);
  });

  test('a row stored in a shared space is in it, read once, as a row never '
      'changes its space', () async {
    lookup.stored['p1'] = shared;

    expect(await router.of('project', 'p1'), shared);
    expect(await router.of('project', 'p1'), shared);
    expect(lookup.asked, ['project/p1']);
  });

  test('a row not kept here is in no space, asked again later', () async {
    expect(await router.of('task', 'gone'), isNull);
    lookup.stored['gone'] = shared;

    expect(await router.of('task', 'gone'), shared);
  });

  test('the projects in shared spaces come from the database, and are '
      'known after', () async {
    lookup.projects['p1'] = shared;

    expect(await router.sharedProjects(), {'p1': shared});
    lookup.projects.clear();
    expect(await router.of('project', 'p1'), shared);
    expect(lookup.asked, isEmpty);
  });

  test('a row nobody placed takes no place from the engine', () {
    expect(router.takePlaced('t1'), isNull);
  });
}

/// The person's database: the space each row is stored in, by its ID.
class _Lookup() implements RowSpaceLookup {
  final stored = <String, String>{};
  final asked = <String>[];

  /// The projects in shared spaces, by their IDs.
  final projects = <String, String>{};

  @override
  Future<Map<String, String>> sharedProjects() async => {...projects};

  /// The spaces the person only views.
  final viewing = <String>{};

  @override
  Future<Set<String>> viewOnly() async => {...viewing};

  @override
  Future<String?> storedIn(String table, String id) async {
    asked.add('$table/$id');
    return stored[id];
  }
}
