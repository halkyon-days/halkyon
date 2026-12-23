import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:path/path.dart' as p;

void main() {
  late Directory root;
  late PersonFolders folders;

  setUp(() async {
    root = await Directory.systemTemp.createTemp('people_');
    folders = PersonFolders(root);
  });
  tearDown(() => root.delete(recursive: true));

  Future<void> write(String person) async {
    final folder = await Directory('${root.path}/$person').create();
    await File('${folder.path}/sync.sqlite').writeAsString(person);
  }

  Future<List<String>> people() async => [
    for (final entry in root.listSync())
      entry.uri.pathSegments.lastWhere((segment) => segment.isNotEmpty),
  ]..sort();

  test("opening a person's folder wipes everyone else's", () async {
    await write('anonymous-1');
    await write('person-1');

    final place = await folders.openOnly('person-1');

    expect(await people(), ['person-1']);
    expect(
      await File(place.database).readAsString(),
      'person-1',
      reason: "the person's own data stays",
    );
  });

  test('creates the folder of a person new to this device', () async {
    await write('anonymous-1');

    final place = await folders.openOnly('anonymous-2');

    expect(place.folder.existsSync(), isTrue);
    expect(await people(), ['anonymous-2']);
  });

  test("a person's place is their folder: the sync database, the documents "
      'and the files in it (ADR 0046, D11)', () async {
    final place = await folders.openOnly('person-1');

    expect(place.database, p.join(root.path, 'person-1', 'sync.sqlite'));
    await place.shelf.document('sync_pending.json').write('{}');
    expect(
      File('${root.path}/person-1/sync_pending.json').readAsStringSync(),
      '{}',
    );
    final hash = 'a' * 64;
    await place.files().write(hash, Uint8List.fromList([1, 2, 3]));
    expect(
      File('${root.path}/person-1/files/$hash').existsSync(),
      isTrue,
    );
  });

  test("deleting a person's database deletes it with SQLite's files beside "
      "it, and nothing else of theirs (Halkyon's ADR 0047, D18)", () async {
    final place = await folders.openOnly('person-1');
    for (final name in ['sync.sqlite', 'sync.sqlite-wal', 'sync.sqlite-shm']) {
      await File('${root.path}/person-1/$name').writeAsString(name);
    }
    await place.shelf.document('look.json').write('{}');

    await place.deleteDatabase();

    expect(File(place.database).existsSync(), isFalse);
    expect(File('${place.database}-wal').existsSync(), isFalse);
    expect(File('${place.database}-shm').existsSync(), isFalse);
    expect(await place.shelf.document('look.json').read(), '{}');
  });

  test('deleting a database that was never made does nothing', () async {
    final place = await folders.openOnly('person-1');

    await place.deleteDatabase();

    expect(place.folder.existsSync(), isTrue);
  });
}
