import 'dart:convert';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:halkyone_base_server/base.dart';
import 'package:halkyone_myrmex_server/src/attachment/myrmex_files.dart';
import 'package:halkyone_myrmex_server/src/generated/protocol.dart';
import 'package:halkyone_myrmex_server/src/myrmex_base.dart';
import 'package:serverpod/protocol.dart' show CloudStorageEntry;
import 'package:serverpod/serverpod.dart';
import 'package:serverpod_offline_sync_server/serverpod_offline_sync_server.dart';
import 'package:test/test.dart';

import '../support/myrmex_fixtures.dart';
import '../test_tools/serverpod_test_tools.dart';

/// Todo's files (Halkyon's ADR 0043): the module's store, which its own
/// tests hold to its rules, with Todo's attachment rows naming the files.
/// These call the module as its `files` endpoint does, on a signed-in
/// session.
void main() {
  withServerpod(
    'Attached files',
    (sessionBuilder, endpoints) {
      late Session session;
      late UuidValue alice;
      late UuidValue bob;

      /// A sealed file, as the app seals every file: `HLKF`, version 1, and
      /// what can't be looked into.
      final sealed = [...ascii.encode('HLKF'), 1, 4, 2];
      final sealedHash = sha256.convert(sealed).toString();

      /// The spaces a test made, which it deletes again with their files.
      final spaces = <UuidValue>{};

      setUp(() {
        // The test pod is built without the generated Serverpod class, which
        // sets up sync for the running server.
        Serverpod.instance.initializeOfflineSync(syncTables: syncTables);
        useMyrmexBase(sessionBuilder);
        session = sessionBuilder.build();
        alice = const Uuid().v7obj();
        bob = const Uuid().v7obj();
        spaces.addAll([alice, bob]);
      });

      tearDown(() async {
        for (final space in spaces) {
          await session.db.unsafeExecute(
            'DELETE FROM "serverpod_cloud_storage" WHERE "path" LIKE @prefix',
            parameters: QueryParameters.named({
              'prefix': '${storedFilePath(space, '')}%',
            }),
          );
          await session.db.unsafeExecute(
            'DELETE FROM "offline_sync_spaces" WHERE "uuidSpaceId" = @space',
            parameters: QueryParameters.named({'space': space.uuid}),
          );
        }
        spaces.clear();
      });

      /// [person]'s session, `identified`.
      Session signedIn(UuidValue person) => sessionBuilder
          .copyWith(
            authentication: AuthenticationOverride.authenticationInfo(
              person.uuid,
              {identified},
            ),
          )
          .build();

      /// Adds [bytes] as [person], as the app does.
      Future<bool> add(
        UuidValue person,
        List<int> bytes, {
        required bool encrypted,
      }) async {
        final hash = sha256.convert(bytes).toString();
        final description = await startFileUpload(
          signedIn(person),
          hash,
          bytes.length,
          encrypted: encrypted,
        );
        if (description != null) {
          await _upload(session, description, bytes);
        }
        return await finishFileUpload(
          signedIn(person),
          hash,
          encrypted: encrypted,
        );
      }

      final notFound = throwsA(isA<StoredFileNotFoundException>());

      test('Todo keeps files, in its own store', () {
        expect(myrmexBase().files, same(myrmexFiles));
      });

      test('keeps sealed files alone', () async {
        expect(
          await add(alice, utf8.encode('a photo'), encrypted: false),
          isFalse,
        );
        expect(await add(alice, sealed, encrypted: true), isTrue);
      });

      test("serves a file by its attachment to its space's owner, and nobody "
          'else', () async {
        final attachment = await _attachmentIn(session, alice, sealedHash);
        await add(alice, sealed, encrypted: true);

        expect(
          Uint8List.sublistView(
            await downloadFile(signedIn(alice), attachment),
          ),
          sealed,
        );
        await expectLater(downloadFile(signedIn(bob), attachment), notFound);
        await expectLater(
          downloadFile(signedIn(alice), const Uuid().v7obj()),
          notFound,
        );
      });

      test("serves a shared space's files to its members, and only them "
          '(ADR 0044)', () async {
        final carol = const Uuid().v7obj();
        spaces.add(carol);
        final syncSpaces = OfflineSyncSpaces(session);
        final shared = await syncSpaces.createFor(carol);
        spaces.add(shared);
        await syncSpaces.grant(
          user: alice,
          space: shared,
          role: OfflineSyncSpaceRole.readOnly,
        );
        final attachment = await _attachmentIn(
          session,
          carol,
          sealedHash,
          space: shared,
        );
        await session.storage.storeFile(
          storageId: fileStorage,
          path: storedFilePath(shared, sealedHash),
          byteData: ByteData.sublistView(Uint8List.fromList(sealed)),
        );

        expect(
          Uint8List.sublistView(
            await downloadFile(signedIn(alice), attachment),
          ),
          sealed,
        );
        await expectLater(downloadFile(signedIn(bob), attachment), notFound);
      });

      test('serves no deleted attachment', () async {
        final attachment = await _attachmentIn(session, alice, sealedHash);
        await add(alice, sealed, encrypted: true);

        await _deleteAttachment(session, alice, attachment);

        await expectLater(downloadFile(signedIn(alice), attachment), notFound);
      });

      test('counts and keeps the files live attachments name; prunes the '
          'rest', () async {
        final other = [...ascii.encode('HLKF'), 1, 7, 7];
        final otherHash = sha256.convert(other).toString();
        await add(alice, sealed, encrypted: true);
        await add(alice, other, encrypted: true);
        final kept = await _attachmentIn(session, alice, sealedHash);
        final gone = await _attachmentIn(session, alice, otherHash);
        await _deleteAttachment(session, alice, gone);
        final longAgo = DateTime.now().toUtc().subtract(
          const Duration(days: 8),
        );
        for (final hash in [sealedHash, otherHash]) {
          await _claimed(session, alice, hash, longAgo);
        }

        expect((await fileUsageOf(signedIn(alice))).usedBytes, sealed.length);
        expect(await pruneUnreferencedFiles(session, now: DateTime.now()), 1);
        expect(
          Uint8List.sublistView(await downloadFile(signedIn(alice), kept)),
          sealed,
        );
      });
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

/// An attachment naming the file with [hash] in [person]'s personal space,
/// or in [space], written as their device would through the sync engine
/// (the payload stands in for a sealed one: the server never reads it).
Future<UuidValue> _attachmentIn(
  Session session,
  UuidValue person,
  String hash, {
  UuidValue? space,
}) => _syncDatabases[session]!.transactionForUser(
  person,
  spaceId: space,
  (transaction) async => (await Attachment.db.insertRow(
    session,
    Attachment(sha256: hash, keyId: 'todo1.0.key', payload: ByteData(3)),
    transaction: transaction,
  )).id!,
);

/// Deletes the attachment [attachment] as [person] would through the sync
/// engine.
Future<void> _deleteAttachment(
  Session session,
  UuidValue person,
  UuidValue attachment,
) => _syncDatabases[session]!.transactionForUser(
  person,
  (transaction) => Attachment.db.deleteWhere(
    session,
    where: (t) => t.id.equals(attachment),
    transaction: transaction,
  ),
);

/// Uploads [bytes] as the upload [description] says, standing in for the
/// app's HTTP upload.
Future<void> _upload(
  Session session,
  String description,
  List<int> bytes,
) async {
  final url = Uri.parse(
    (jsonDecode(description) as Map<String, Object?>)['url']! as String,
  );
  final storage =
      Serverpod.instance.storage[url.queryParameters['storage']!]!
          as DatabaseCloudStorage;
  await storage.storeUnverifiedFile(
    session: session,
    path: url.queryParameters['path']!,
    byteData: ByteData.sublistView(Uint8List.fromList(bytes)),
  );
}

/// Makes the stored file with [hash] of [space] last claimed [at].
Future<void> _claimed(
  Session session,
  UuidValue space,
  String hash,
  DateTime at,
) => CloudStorageEntry.db.updateWhere(
  session,
  columnValues: (t) => [t.addedTime(at)],
  where: (t) =>
      t.storageId.equals(fileStorage) &
      t.path.equals(storedFilePath(space, hash)),
);
