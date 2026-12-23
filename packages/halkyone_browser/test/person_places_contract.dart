import 'package:halkyone_browser/halkyone_browser.dart';
import 'package:halkyone_core/halkyone_core.dart';
import 'package:test/test.dart';

/// The databases deleted, as [BrowserPersonPlaces] asks; those named in
/// [stillOpen] can't be deleted, as an open database can't.
class RecordedDatabases() implements BrowserDatabases {
  final deleted = <String>[];
  final stillOpen = <String>{};

  @override
  Future<void> delete(String name) async {
    if (stillOpen.contains(name)) {
      throw StateError('$name is open');
    }
    deleted.add(name);
  }
}

/// What every shelf [newShelf] makes holds a person's place to: the same
/// rules as the folders on a device (halkyone_app's `PersonFolders`).
void personPlacesContract(Future<DocumentShelf> Function() newShelf) {
  late DocumentShelf root;
  late RecordedDatabases databases;
  late BrowserPersonPlaces places;

  setUp(() async {
    root = await newShelf();
    databases = RecordedDatabases();
    places = BrowserPersonPlaces(root, databases);
  });

  test("a person's place is their shelf under people/ and their database "
      'beside it', () async {
    final place = await places.openOnly('person-1');

    expect(place.database, 'people/person-1/sync.sqlite');
    await place.shelf.document('sync_pending.json').write('{}');
    expect(
      await root
          .shelf('people')
          .shelf('person-1')
          .document('sync_pending.json')
          .read(),
      '{}',
    );
  });

  test("opening a person's place wipes everyone else's, their documents and "
      'their databases', () async {
    await places.openOnly('person-1');
    await places.openOnly('person-2');
    final kept = await places.openOnly('person-3');
    await kept.shelf.document('look.json').write('{}');

    await places.openOnly('person-3');

    expect(await root.shelf('people').shelves(), ['person-3']);
    expect(databases.deleted, [
      'people/person-1/sync.sqlite',
      'people/person-2/sync.sqlite',
    ]);
    expect(
      await kept.shelf.document('look.json').read(),
      '{}',
      reason: "the person's own data stays",
    );
  });

  test('a place is listed from the start, so a person whose documents are '
      'all gone still has their database wiped', () async {
    await places.openOnly('person-1');

    await places.openOnly('person-2');

    expect(databases.deleted, ['people/person-1/sync.sqlite']);
  });

  test("a database that can't be deleted now keeps its place, and goes next "
      'time', () async {
    await places.openOnly('person-1');
    databases.stillOpen.add('people/person-1/sync.sqlite');

    await places.openOnly('person-2');
    expect(
      await root.shelf('people').shelves(),
      unorderedEquals(['person-1', 'person-2']),
    );

    databases.stillOpen.clear();
    await places.openOnly('person-2');
    expect(await root.shelf('people').shelves(), ['person-2']);
    expect(databases.deleted, ['people/person-1/sync.sqlite']);
  });

  test("another instance's people are on its own shelf, their databases "
      'named under its prefix, apart from the first', () async {
    final instance = root.shelf('instances').shelf('other.example.org');
    final others = BrowserPersonPlaces(
      instance,
      databases,
      prefix: 'instances/other.example.org/',
    );
    await places.openOnly('person-1');

    final place = await others.openOnly('person-2');

    expect(
      place.database,
      'instances/other.example.org/people/person-2/sync.sqlite',
    );
    expect(await instance.shelf('people').shelves(), ['person-2']);
    expect(await root.shelf('people').shelves(), [
      'person-1',
    ], reason: "one instance's person opening wipes nobody of another");
    await others.openOnly('person-3');
    expect(databases.deleted, [
      'instances/other.example.org/people/person-2/sync.sqlite',
    ]);
  });

  test('wiping all of them deletes every place and its database', () async {
    await places.openOnly('person-1');
    databases.stillOpen.add('people/person-1/sync.sqlite');
    await places.openOnly('person-2');

    databases.stillOpen.clear();
    await places.wipeAll();

    expect(await root.shelf('people').shelves(), isEmpty);
    expect(
      databases.deleted,
      unorderedEquals([
        'people/person-1/sync.sqlite',
        'people/person-2/sync.sqlite',
      ]),
    );
  });

  test("a database that can't be deleted keeps its place when all are "
      'wiped, and says so', () async {
    await places.openOnly('person-1');
    databases.stillOpen.add('people/person-1/sync.sqlite');

    await expectLater(places.wipeAll(), throwsStateError);

    expect(await root.shelf('people').shelves(), ['person-1']);
  });

  test("deleting a person's database deletes it alone, their documents "
      "staying (Halkyon's ADR 0047, D18)", () async {
    final place = await places.openOnly('person-1');
    await place.shelf.document('look.json').write('{}');

    await place.deleteDatabase();

    expect(databases.deleted, ['people/person-1/sync.sqlite']);
    expect(await place.shelf.document('look.json').read(), '{}');
  });

  test('an id that is no name of a shelf is refused', () {
    for (final id in ['', '..', 'a/b']) {
      expect(
        () => places.openOnly(id),
        throwsA(isA<ArgumentError>()),
        reason: id,
      );
    }
  });
}
