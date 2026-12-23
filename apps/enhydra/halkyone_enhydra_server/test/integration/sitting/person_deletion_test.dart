import 'dart:typed_data';

import 'package:halkyone_enhydra_server/src/enhydra_base.dart';
import 'package:halkyone_enhydra_server/src/enhydra_data.dart';
import 'package:halkyone_enhydra_server/src/generated/protocol.dart';
import 'package:serverpod/serverpod.dart';
import 'package:serverpod_offline_sync_server/serverpod_offline_sync_server.dart';
import 'package:test/test.dart';

import '../test_tools/serverpod_test_tools.dart';

void main() {
  withServerpod(
    "A person's sittings",
    (sessionBuilder, endpoints) {
      late Session session;
      late UuidValue alice;
      late UuidValue bob;

      setUp(() {
        // The test pod is built without the generated Serverpod class, which
        // sets up sync for the running server.
        Serverpod.instance.initializeOfflineSync(syncTables: syncTables);
        session = sessionBuilder.build();
        alice = const Uuid().v7obj();
        bob = const Uuid().v7obj();
      });

      tearDown(() async {
        for (final space in [alice, bob]) {
          await session.db.unsafeExecute(
            'DELETE FROM "offline_sync_spaces" WHERE "uuidSpaceId" = @space',
            parameters: QueryParameters.named({'space': space.uuid}),
          );
        }
      });

      /// How many rows of [table] are in [person]'s personal space, counted
      /// past the sync engine, as the operator would.
      Future<int> rowsOf(UuidValue person, String table) async {
        final result = await session.db.unsafeQuery(
          'SELECT count(*) FROM "$table" t '
          'JOIN "offline_sync_spaces" s ON s."id" = t."spaceId" '
          'WHERE s."uuidSpaceId" = @space',
          parameters: QueryParameters.named({'space': person.uuid}),
        );
        return result.first.first! as int;
      }

      test("Enhydra deletes a person's data with them (ADR 0014's hook)", () {
        expect(enhydraBase().deletePersonData, contains(deleteEnhydraData));
      });

      test(
        'deleting a person deletes their space with every key, sitting, dream, '
        "lesson done and their settings in it, and nobody else's",
        () async {
          for (final person in [alice, bob]) {
            await _sittingOf(session, person);
          }
          for (final table in _tables) {
            expect(await rowsOf(alice, table), 1, reason: table);
          }

          await session.db.transaction(
            (transaction) => deleteEnhydraData(session, alice, transaction),
          );

          // SELECT count(*) FROM "offline_sync_spaces" WHERE "uuidSpaceId" = $1
          expect(
            await OfflineSyncSpace.db.count(
              session,
              where: (t) => t.uuidSpaceId.equals(alice),
            ),
            0,
          );
          for (final table in _tables) {
            expect(await rowsOf(alice, table), 0, reason: table);
            expect(await rowsOf(bob, table), 1, reason: table);
          }
        },
      );
    },
    // The sync engine's database, as the running server has it. Writing
    // through it takes transactions of its own, outside the one a test would
    // be rolled back in, so the tests delete what they made instead.
    databaseInterceptor: (session, inner) {
      final database = offlineSyncDatabaseInterceptor(session, inner);
      if (database is OfflineSyncDatabase) {
        _syncDatabases[session] = database;
      }
      return database;
    },
    rollbackDatabase: RollbackDatabase.disabled,
  );
}

/// The sync engine's database of each session, as the test pod's own
/// database wraps it.
final _syncDatabases = Expando<OfflineSyncDatabase>();

/// Every synced table of Enhydra's.
const _tables = [
  'content_key',
  'sitting',
  'meditate_settings',
  'dream',
  'lesson_done',
];

/// A key, a sitting, the settings and a dream in [person]'s personal space,
/// written as their device would through the sync engine (payloads stand in
/// for sealed ones: the server never reads them).
Future<void> _sittingOf(Session session, UuidValue person) =>
    _syncDatabases[session]!.transactionForUser(person, (transaction) async {
      final sealed = ByteData.sublistView(Uint8List.fromList([1, 2, 3]));
      await ContentKey.db.insertRow(
        session,
        ContentKey(dataKeyId: 'meditate1.0.key', sealedKey: sealed),
        transaction: transaction,
      );
      await Sitting.db.insertRow(
        session,
        Sitting(keyId: 'meditate1.0.key', payload: sealed, nonce: sealed),
        transaction: transaction,
      );
      await EnhydraSettings.db.insertRow(
        session,
        EnhydraSettings(
          keyId: 'meditate1.0.key',
          payload: sealed,
          nonce: sealed,
        ),
        transaction: transaction,
      );
      await Dream.db.insertRow(
        session,
        Dream(keyId: 'meditate1.0.key', payload: sealed, nonce: sealed),
        transaction: transaction,
      );
      await LessonDone.db.insertRow(
        session,
        LessonDone(keyId: 'meditate1.0.key', payload: sealed, nonce: sealed),
        transaction: transaction,
      );
    });
