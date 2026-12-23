import 'dart:convert';
import 'dart:typed_data';

import 'package:clock/clock.dart';
import 'package:crypto/crypto.dart';
import 'package:halkyone_base_server/base.dart';
import 'package:halkyone_halkyon_server/src/asset/asset_endpoint.dart';
import 'package:halkyone_halkyon_server/src/generated/protocol.dart';
import 'package:halkyone_sync_server/halkyone_sync_server.dart';
import 'package:serverpod/serverpod.dart';
import 'package:serverpod_auth_idp_server/core.dart';
import 'package:serverpod_offline_sync_server/serverpod_offline_sync_server.dart';
import 'package:test/test.dart';

import '../support/auth_fixtures.dart';
import '../support/sync_database.dart';
import '../test_tools/serverpod_test_tools.dart';

/// A draft's files within a shared space (Halkyon's ADR 0065, D15): the
/// pack and the files it brings are rows in its writer's own space, served
/// to the shared space's members through the draft's thread alone.
void main() {
  withServerpod(
    'Drafts in a shared space',
    (sessionBuilder, endpoints) {
      late Session session;
      late UuidValue alice;
      late UuidValue bob;
      late UuidValue carol;
      late UuidValue dave;
      late UuidValue space;
      final people = <UuidValue>[];
      final grants = SyncSpaceGrants();

      TestSessionBuilder signedIn(UuidValue person) => sessionBuilder.copyWith(
        authentication: AuthenticationOverride.authenticationInfo(
          person.uuid,
          {identified},
        ),
      );

      Future<UuidValue> person(String handle) async {
        final id = (await AuthServices.instance.authUsers.create(
          session,
          scopes: {identified},
        )).id;
        people.add(id);
        await saveProfile(session, id, handle: handle);
        return id;
      }

      /// Makes [person] a member of [space] as [role], in the engine too.
      Future<void> join(UuidValue person, SharedSpaceRole role) async {
        await SharedSpaceMember.db.insertRow(
          session,
          SharedSpaceMember(
            sharedSpaceId: space,
            authUserId: person,
            role: role,
            joinedAt: clock.now().toUtc(),
          ),
        );
        await session.db.transaction(
          (t) => grants.grant(
            session,
            space,
            person,
            writes: role != SharedSpaceRole.viewer,
            transaction: t,
          ),
        );
      }

      setUp(() async {
        Serverpod.instance.initializeOfflineSync(syncTables: syncTables);
        useHalkyonBase(sessionBuilder);
        session = sessionBuilder.build();
        alice = await person('alice');
        bob = await person('bob');
        carol = await person('carol');
        dave = await person('dave');
        // Alice's space: Bob an Editor, Carol a Viewer; Dave outside.
        space = await session.db.transaction(
          (t) => grants.create(session, owner: alice, transaction: t),
        );
        await SharedSpace.db.insertRow(
          session,
          SharedSpace(id: space, kind: 'studyset', createdAt: clock.now()),
        );
        await SharedSpaceMember.db.insertRow(
          session,
          SharedSpaceMember(
            sharedSpaceId: space,
            authUserId: alice,
            role: SharedSpaceRole.owner,
            joinedAt: clock.now().toUtc(),
          ),
        );
        await join(bob, SharedSpaceRole.editor);
        await join(carol, SharedSpaceRole.viewer);
      });

      tearDown(() async {
        for (final person in people) {
          await deletePerson(session, person);
        }
        people.clear();
        await session.db.unsafeExecute(
          'DELETE FROM "offline_sync_spaces" WHERE "uuidSpaceId" = @space',
          parameters: QueryParameters.named({'space': space.uuid}),
        );
      });

      ByteData json(Map<String, Object?> json) =>
          ByteData.sublistView(utf8.encode(jsonEncode(json)));

      Future<T> as<T>(
        UuidValue person,
        Future<T> Function(Transaction transaction) write,
      ) => asPerson(session, person, write);

      /// A key of the shared space, as its members seal with.
      String spaceKey() => 'h1.${space.uuid}.1700000000000.n0nce';

      /// A thread of [kind] by [writer] in their own space about the shared
      /// space, sealed with [keyId] where given, else readable as [payload].
      Future<UuidValue> thread(
        UuidValue writer, {
        String kind = 'space-draft',
        String? keyId,
        Map<String, Object?> payload = const {},
      }) => as(
        writer,
        (transaction) async => (await FeedbackThread.db.insertRow(
          session,
          FeedbackThread(
            publicationId: space,
            kind: kind,
            keyId: keyId,
            nonce: keyId == null ? null : ByteData(24),
            payload: json({
              'schemaVersion': 1,
              'body': 'A topic on Serverpod.',
              'target': {'kind': 'studyset', 'item': 's1', 'version': 0},
              ...payload,
            }),
          ),
          transaction: transaction,
        )).id!,
      );

      /// A file [bytes] as [owner]'s asset row in their own space, sealed
      /// with [keyId] where given, its file uploaded unless [uploaded] is
      /// false.
      Future<UuidValue> file(
        UuidValue owner,
        List<int> bytes, {
        String? keyId,
        bool uploaded = true,
      }) async {
        final hash = sha256.convert(bytes).toString();
        if (uploaded) {
          await session.storage.storeFile(
            storageId: assetStorage,
            path: assetPath(owner, hash),
            byteData: ByteData.sublistView(Uint8List.fromList(bytes)),
          );
        }
        return await as(
          owner,
          (transaction) async => (await Asset.db.insertRow(
            session,
            Asset(
              sha256: hash,
              mimeType: 'application/octet-stream',
              byteSize: bytes.length,
              keyId: keyId,
              nonce: keyId == null ? null : ByteData(24),
              payload: ByteData(0),
            ),
            transaction: transaction,
          )).id!,
        );
      }

      Future<List<int>> fetch(
        UuidValue person,
        UuidValue threadId,
        UuidValue assetId,
      ) async => Uint8List.sublistView(
        await endpoints.feedback.draftFile(signedIn(person), threadId, assetId),
      );

      final notFound = throwsA(isA<NotFoundException>());

      final pack = utf8.encode('HLKF the draft, sealed');

      test("a private studyset's members fetch a Viewer's draft sealed with "
          "the space's key from the Viewer's own space", () async {
        final asset = await file(carol, pack, keyId: spaceKey());
        final id = await thread(carol, keyId: spaceKey());

        for (final member in [alice, bob, carol]) {
          expect(await fetch(member, id, asset), pack);
        }
      });

      test('someone outside the space fetches nothing, as for a thread that '
          "doesn't exist", () async {
        final asset = await file(carol, pack, keyId: spaceKey());
        final id = await thread(carol, keyId: spaceKey());

        await expectLater(fetch(dave, id, asset), notFound);
        await expectLater(fetch(alice, const Uuid().v7obj(), asset), notFound);
        await expectLater(
          endpoints.feedback.draftFile(
            sessionBuilder.copyWith(
              authentication: AuthenticationOverride.unauthenticated(),
            ),
            id,
            asset,
          ),
          throwsA(isA<ServerpodUnauthenticatedException>()),
        );
      });

      test("a suggestion's or a report's thread serves no file", () async {
        final asset = await file(carol, pack, keyId: spaceKey());
        for (final kind in ['space-suggestion', 'space-report', 'suggestion']) {
          final id = await thread(carol, kind: kind, keyId: spaceKey());

          await expectLater(fetch(alice, id, asset), notFound);
        }
      });

      test("a file of anyone but the draft's writer is never served through "
          'it', () async {
        // Bob's own file, sealed with the space's key, through Carol's draft:
        // a member could otherwise reach another's files by naming them.
        final bobs = await file(bob, pack, keyId: spaceKey());
        final id = await thread(carol, keyId: spaceKey());

        await expectLater(fetch(alice, id, bobs), notFound);
      });

      test("in a private studyset, a file not sealed with that space's key "
          'is never served', () async {
        final other = 'h1.${const Uuid().v7()}.1700000000000.n0nce';
        final id = await thread(carol, keyId: spaceKey());
        for (final keyId in [null, other, 'c1.own-key', 'h1.${space.uuid}']) {
          final asset = await file(carol, pack, keyId: keyId);

          await expectLater(
            fetch(alice, id, asset),
            notFound,
            reason: '$keyId',
          );
        }
      });

      test('outside a private studyset, a file the readable draft names is '
          'served, and only such a file', () async {
        final named = await file(carol, pack);
        final unnamed = await file(carol, utf8.encode('her diary'));
        final id = await thread(
          carol,
          payload: {
            'draft': {
              'pack': named.uuid,
              'sha256': 'a' * 64,
              'files': <String>[],
            },
          },
        );

        expect(await fetch(alice, id, named), pack);
        await expectLater(fetch(alice, id, unnamed), notFound);
      });

      /// A reply by [by] in [threadId] naming [pack] as the draft now, as
      /// a revision is (D8), readable.
      Future<void> revise(UuidValue by, UuidValue threadId, UuidValue pack) =>
          as(
            by,
            (transaction) => FeedbackMessage.db.insertRow(
              session,
              FeedbackMessage(
                threadId: threadId,
                payload: json({
                  'schemaVersion': 1,
                  'body': 'Revised.',
                  'draft': {
                    'pack': pack.uuid,
                    'sha256': 'a' * 64,
                    'files': <String>[],
                  },
                }),
              ),
              transaction: transaction,
            ),
          );

      test("outside a private studyset, a revision's pack is served where "
          "its writer's reply names it, and never for another's", () async {
        final first = await file(carol, pack);
        final revised = await file(carol, utf8.encode('HLKF revised'));
        final hers = await file(carol, utf8.encode('named by Bob'));
        final id = await thread(
          carol,
          payload: {
            'draft': {
              'pack': first.uuid,
              'sha256': 'a' * 64,
              'files': <String>[],
            },
          },
        );
        await revise(carol, id, revised);
        // Bob, a member, naming another of Carol's files in her draft.
        await revise(bob, id, hers);

        expect(await fetch(alice, id, revised), utf8.encode('HLKF revised'));
        await expectLater(fetch(alice, id, hers), notFound);
      });

      test('a draft whose writer left the space serves nothing', () async {
        final asset = await file(carol, pack, keyId: spaceKey());
        final id = await thread(carol, keyId: spaceKey());
        await SharedSpaceMember.db.deleteWhere(
          session,
          where: (t) =>
              t.sharedSpaceId.equals(space) & t.authUserId.equals(carol),
        );

        await expectLater(fetch(alice, id, asset), notFound);
      });

      test('a file not uploaded, or one that is gone, is not found', () async {
        final waiting = await file(
          carol,
          pack,
          keyId: spaceKey(),
          uploaded: false,
        );
        final gone = await file(carol, utf8.encode('gone'), keyId: spaceKey());
        await as(
          carol,
          (transaction) => Asset.db.deleteWhere(
            session,
            where: (t) => t.id.equals(gone),
            transaction: transaction,
          ),
        );
        final id = await thread(carol, keyId: spaceKey());

        await expectLater(fetch(alice, id, waiting), notFound);
        await expectLater(fetch(alice, id, gone), notFound);
      });

      test("a draft shows among the space's threads, as its suggestions "
          'do', () async {
        final id = await thread(carol, keyId: spaceKey());

        final view = (await endpoints.feedback.threadsInSpace(
          signedIn(alice),
          space,
        )).single;
        expect(view.threadId, id);
        expect(view.kind, 'space-draft');
        expect(view.forMe, isTrue);
      });
    },
    databaseInterceptor: syncDatabaseInterceptor,
    rollbackDatabase: RollbackDatabase.disabled,
  );
}
