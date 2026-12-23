import 'dart:typed_data';

import 'package:halkyone_myrmex_server/src/generated/protocol.dart';
import 'package:halkyone_myrmex_server/src/myrmex_base.dart';
import 'package:halkyone_myrmex_server/src/myrmex_data.dart';
import 'package:serverpod/serverpod.dart';
import 'package:serverpod_offline_sync_server/serverpod_offline_sync_server.dart';
import 'package:test/test.dart';

import '../test_tools/serverpod_test_tools.dart';

void main() {
  withServerpod(
    "A person's projects",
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

      test("Todo deletes a person's data with them (ADR 0014's hook)", () {
        expect(myrmexBase().deletePersonData, contains(deleteMyrmexData));
      });

      test(
        'deleting a person deletes their space with every key, project, '
        'section, task, label, filter, comment, settings, attachment and own '
        "setting in it, and nobody else's",
        () async {
          for (final person in [alice, bob]) {
            await _projectOf(session, person);
          }
          for (final table in _tables) {
            expect(await rowsOf(alice, table), 1, reason: table);
          }

          await session.db.transaction(
            (transaction) => deleteMyrmexData(session, alice, transaction),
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

/// Every synced table of Todo's.
const _tables = [
  'content_key',
  'project',
  'section',
  'task',
  'label',
  'saved_filter',
  'task_comment',
  'todo_settings',
  'attachment',
  'own_setting',
];

/// A key, a project, a section, a task, a label, a filter and the settings in
/// [person]'s personal space, written as their device
/// would through the sync engine (payloads stand in for sealed ones: the
/// server never reads them).
Future<void> _projectOf(Session session, UuidValue person) =>
    _syncDatabases[session]!.transactionForUser(person, (transaction) async {
      final sealed = ByteData.sublistView(Uint8List.fromList([1, 2, 3]));
      await ContentKey.db.insertRow(
        session,
        ContentKey(dataKeyId: 'todo1.0.key', sealedKey: sealed),
        transaction: transaction,
      );
      await Project.db.insertRow(
        session,
        Project(keyId: 'todo1.0.key', payload: sealed, nonce: sealed),
        transaction: transaction,
      );
      await Section.db.insertRow(
        session,
        Section(keyId: 'todo1.0.key', payload: sealed, nonce: sealed),
        transaction: transaction,
      );
      await Task.db.insertRow(
        session,
        Task(keyId: 'todo1.0.key', payload: sealed, nonce: sealed),
        transaction: transaction,
      );
      await Label.db.insertRow(
        session,
        Label(keyId: 'todo1.0.key', payload: sealed, nonce: sealed),
        transaction: transaction,
      );
      await SavedFilter.db.insertRow(
        session,
        SavedFilter(keyId: 'todo1.0.key', payload: sealed, nonce: sealed),
        transaction: transaction,
      );
      await MyrmexSettings.db.insertRow(
        session,
        MyrmexSettings(keyId: 'todo1.0.key', payload: sealed, nonce: sealed),
        transaction: transaction,
      );
      await TaskComment.db.insertRow(
        session,
        TaskComment(keyId: 'todo1.0.key', payload: sealed, nonce: sealed),
        transaction: transaction,
      );
      await Attachment.db.insertRow(
        session,
        Attachment(
          sha256: '0' * 64,
          keyId: 'todo1.0.key',
          payload: sealed,
          nonce: sealed,
        ),
        transaction: transaction,
      );
      await OwnSetting.db.insertRow(
        session,
        OwnSetting(keyId: 'todo1.0.key', payload: sealed, nonce: sealed),
        transaction: transaction,
      );
    });
