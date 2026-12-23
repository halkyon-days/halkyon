import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_enhydra_client/halkyone_enhydra_client.dart';
import 'package:halkyone_enhydra_flutter/src/app/person_database.dart';
import 'package:path/path.dart' as p;
import 'package:serverpod_offline_sync_client/offline_sync.dart';

/// A person's local database, as Enhydra opens it: its migrations recorded under
/// the module's name since ADR 0056, and nothing under the earlier ones.
void main() {
  late Directory folder;
  late String path;
  final client = Client('http://localhost:1/');
  final person = UuidValue.withValidation(
    '7d444840-9dc0-11d1-b245-5ffdce74fad2',
  );

  setUp(() {
    folder = Directory.systemTemp.createTempSync('enhydra_person_database');
    path = p.join(folder.path, 'sync.sqlite');
  });
  tearDown(() => folder.deleteSync(recursive: true));

  Future<List<String>> modules(OfflineSyncDatabaseSession session) async => [
    for (final row in await session.db.unsafeQuery(
      'SELECT module FROM serverpod_migrations ORDER BY module',
    ))
      row.toColumnMap()['module'] as String,
  ];

  test("a new one opens, recorded under the module's name", () async {
    final session = await openPersonDatabase(client, path, person: person);

    expect(
      await modules(session),
      containsAll(['halkyone_enhydra', 'halkyone_base']),
    );
    await session.close();
  });

  test('one opened before opens again, unchanged', () async {
    await (await openPersonDatabase(client, path, person: person)).close();

    final session = await openPersonDatabase(client, path, person: person);

    expect(await modules(session), contains('halkyone_enhydra'));
    await session.close();
  });
}
