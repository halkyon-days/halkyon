import 'dart:typed_data';

import 'package:halkyone_base_server/base.dart';
import 'package:halkyone_halkyon_server/src/asset/asset_endpoint.dart';
import 'package:serverpod/serverpod.dart';
import 'package:serverpod_auth_idp_server/core.dart';
import 'package:test/test.dart';

import '../support/auth_fixtures.dart';
import '../test_tools/serverpod_test_tools.dart';

void main() {
  // The account endpoint, its refusals and the order of a deletion are
  // halkyone_base's, tested there (ADR 0014); here, that Learn's own data of a
  // person goes with them, through the hook Learn configures, and nobody
  // else's.
  withServerpod('Deleting an account', (sessionBuilder, _) {
    late Session session;
    late UuidValue anna;
    late UuidValue annasStudyset;
    late UuidValue ben;
    late UuidValue bensStudyset;

    setUp(() async {
      useHalkyonBase(sessionBuilder);
      session = sessionBuilder.build();
      anna = await _newAnonymousPerson(session);
      await signInNewDevice(session, anna);
      annasStudyset = await _studysetOf(session, anna);
      ben = await _newAnonymousPerson(session);
      await signInNewDevice(session, ben);
      bensStudyset = await _studysetOf(session, ben);
    });

    test('deletes the person with everything they have, and nobody '
        "else's", () async {
      final annasFile = await _fileOf(session, anna);
      final bensFile = await _fileOf(session, ben);
      await FileAllowance.db.insert(session, [
        FileAllowance(authUserId: anna, maxBytes: 1),
        FileAllowance(authUserId: ben, maxBytes: 1),
      ]);

      await deletePerson(session, anna);

      expect(await AuthUser.db.findById(session, anna), isNull);
      expect(await _sessionsOf(session, anna), 0);
      expect(await _isAnonymous(session, anna), isFalse);
      expect(await _studysetExists(session, annasStudyset), isFalse);
      expect(await _fileExists(session, annasFile), isFalse);

      expect(await AuthUser.db.findById(session, ben), isNotNull);
      expect(await _sessionsOf(session, ben), 1);
      expect(await _studysetExists(session, bensStudyset), isTrue);
      expect(await _fileExists(session, bensFile), isTrue);
      expect(
        [
          for (final allowance in await FileAllowance.db.find(
            session,
            where: (t) => t.authUserId.inSet({anna, ben}),
          ))
            allowance.authUserId,
        ],
        [ben],
      );
    });
  });

  // halkyone_base's pruning, with Learn's deletion as it runs on the server.
  withServerpod('Pruning anonymous people (ADR 0020, D25)', (
    sessionBuilder,
    _,
  ) {
    late Session session;
    final now = DateTime.now().toUtc();
    DateTime daysAgo(int days) => now.subtract(Duration(days: days));

    setUp(() {
      useHalkyonBase(sessionBuilder);
      session = sessionBuilder.build();
    });

    test('deletes every anonymous account left, however lately used, and '
        'nobody identified', () async {
      final old = await _newAnonymousPerson(session, createdAt: daysAgo(100));
      final recentlyUsed = await _newAnonymousPerson(session);
      await _lastUsed(session, recentlyUsed, daysAgo(1));
      final identifiedPerson = (await AuthServices.instance.authUsers.create(
        session,
        scopes: {identified},
      )).id;
      await _lastUsed(session, identifiedPerson, daysAgo(365));

      // Others may have been left by earlier runs.
      expect(await pruneAnonymousPeople(session), greaterThanOrEqualTo(2));

      expect(await AuthUser.db.findById(session, old), isNull);
      expect(await AuthUser.db.findById(session, recentlyUsed), isNull);
      expect(await AuthUser.db.findById(session, identifiedPerson), isNotNull);
    });
  });
}

/// An anonymous account, as the app made them on its first start until
/// ADR 0020, D25, left from before.
Future<UuidValue> _newAnonymousPerson(
  Session session, {
  DateTime? createdAt,
}) async {
  final person = (await AuthServices.instance.authUsers.create(session)).id;
  await AnonymousAccount.db.insertRow(
    session,
    AnonymousAccount(authUserId: person, createdAt: createdAt),
  );
  return person;
}

/// Signs [person] in on a device last used at [at].
Future<void> _lastUsed(Session session, UuidValue person, DateTime at) async {
  final device = await signInNewDevice(session, person);
  final row = await ServerSideSession.db.findById(session, device);
  await ServerSideSession.db.updateRow(session, row!.copyWith(lastUsedAt: at));
}

/// A studyset in [person]'s personal space, written the way the sync engine
/// stores it; returns its id.
Future<UuidValue> _studysetOf(Session session, UuidValue person) async {
  // INSERT INTO "offline_sync_spaces" ("uuidSpaceId") VALUES ($1) RETURNING "id"
  final space = await session.db.unsafeQuery(
    'INSERT INTO "offline_sync_spaces" ("uuidSpaceId") '
    'VALUES (@person::uuid) RETURNING "id"',
    parameters: QueryParameters.named({'person': person.uuid}),
  );
  // INSERT INTO "studyset" ("spaceId", "payload") VALUES ($1, $2) RETURNING "id"
  final studyset = await session.db.unsafeQuery(
    'INSERT INTO "studyset" ("spaceId", "payload") '
    r"VALUES (@space, '\x7b7d'::bytea) RETURNING "
    '"id"',
    parameters: QueryParameters.named({'space': space.first.first}),
  );
  return UuidValue.withValidation(studyset.first.first.toString());
}

/// A file stored in [person]'s space, as an upload leaves it; returns its
/// path.
Future<String> _fileOf(Session session, UuidValue person) async {
  final path = assetPath(person, '0' * 64);
  await session.storage.storeFile(
    storageId: assetStorage,
    path: path,
    byteData: ByteData(1),
  );
  return path;
}

Future<bool> _fileExists(Session session, String path) =>
    session.storage.fileExists(storageId: assetStorage, path: path);

Future<bool> _studysetExists(Session session, UuidValue id) async =>
    (await session.db.unsafeQuery(
      'SELECT 1 FROM "studyset" WHERE "id" = @id::uuid',
      parameters: QueryParameters.named({'id': id.uuid}),
    )).isNotEmpty;

Future<int> _sessionsOf(Session session, UuidValue person) =>
    ServerSideSession.db.count(
      session,
      where: (t) => t.authUserId.equals(person),
    );

Future<bool> _isAnonymous(Session session, UuidValue person) async =>
    await AnonymousAccount.db.count(
      session,
      where: (t) => t.authUserId.equals(person),
    ) >
    0;
