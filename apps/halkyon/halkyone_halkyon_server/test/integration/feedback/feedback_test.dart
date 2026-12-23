import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:halkyone_base_server/base.dart';
import 'package:halkyone_halkyon_server/src/asset/asset_endpoint.dart';
import 'package:halkyone_halkyon_server/src/generated/protocol.dart';
import 'package:halkyone_halkyon_server/src/publish/release_repository.dart';
import 'package:serverpod/serverpod.dart';
import 'package:serverpod_auth_idp_server/core.dart';
import 'package:serverpod_offline_sync_server/serverpod_offline_sync_server.dart';
import 'package:test/test.dart';

import '../support/auth_fixtures.dart';
import '../support/sync_database.dart';
import '../test_tools/serverpod_test_tools.dart';

void main() {
  withServerpod(
    'Reports and suggestions',
    (sessionBuilder, endpoints) {
      late Session session;
      late UuidValue alice;
      late UuidValue bob;
      late UuidValue carol;
      final people = <UuidValue>[];

      /// A person signed in with an identity, or none.
      TestSessionBuilder signedIn(UuidValue person, {bool identity = true}) =>
          sessionBuilder.copyWith(
            authentication: AuthenticationOverride.authenticationInfo(
              person.uuid,
              identity ? {identified} : {},
            ),
          );

      /// A person, with an identity unless [anonymous], and a public profile
      /// under [handle] unless null.
      Future<UuidValue> person(String? handle, {bool anonymous = false}) async {
        final id = (await AuthServices.instance.authUsers.create(
          session,
          scopes: anonymous ? const {} : {identified},
        )).id;
        people.add(id);
        if (handle != null) {
          await saveProfile(session, id, handle: handle);
        }
        return id;
      }

      setUp(() async {
        Serverpod.instance.initializeOfflineSync(syncTables: syncTables);
        useHalkyonBase(sessionBuilder);
        session = sessionBuilder.build();
        repositoriesFolder = await Directory.systemTemp.createTemp('repos-');
        alice = await person('alice');
        bob = await person('bob');
        carol = await person('carol');
      });

      tearDown(() async {
        for (final person in people) {
          await deletePerson(session, person);
        }
        people.clear();
        await repositoriesFolder.delete(recursive: true);
        repositoriesFolder = null;
      });

      ByteData json(Map<String, Object?> json) =>
          ByteData.sublistView(utf8.encode(jsonEncode(json)));

      /// Writes through [write] as [person].
      Future<T> as<T>(
        UuidValue person,
        Future<T> Function(Transaction transaction) write,
      ) => asPerson(session, person, write);

      /// Alice's Japanese, published under [license]; returns its public id.
      Future<UuidValue> japanese({String license = 'CC-BY-SA-4.0'}) async {
        final studyset = await as(alice, (transaction) async {
          final studyset = (await Studyset.db.insertRow(
            session,
            Studyset(
              payload: json({
                'schemaVersion': 5,
                'title': 'Japanese',
                'license': license,
              }),
            ),
            transaction: transaction,
          )).id!;
          final card = (await Card.db.insertRow(
            session,
            Card(studysetId: studyset, position: 'a0'),
            transaction: transaction,
          )).id!;
          await CardRevision.db.insertRow(
            session,
            CardRevision(
              cardId: card,
              parents: [],
              authorId: alice,
              payload: json({'schemaVersion': 9, 'type': 'frontBack'}),
            ),
            transaction: transaction,
          );
          return studyset;
        });
        return (await endpoints.publish.publish(
          signedIn(alice),
          studyset,
          'japanese',
          '',
        )).publicId;
      }

      /// A thread of [kind] by [writer] on [publication]; its id.
      Future<UuidValue> thread(
        UuidValue writer,
        UuidValue publication, {
        String kind = 'report',
        Map<String, Object?> payload = const {'body': 'A typo.'},
      }) => as(
        writer,
        (transaction) async => (await FeedbackThread.db.insertRow(
          session,
          FeedbackThread(
            publicationId: publication,
            kind: kind,
            payload: json({'schemaVersion': 1, ...payload}),
          ),
          transaction: transaction,
        )).id!,
      );

      Future<void> reply(UuidValue by, UuidValue threadId, String body) => as(
        by,
        (transaction) => FeedbackMessage.db.insertRow(
          session,
          FeedbackMessage(
            threadId: threadId,
            payload: json({'schemaVersion': 1, 'body': body}),
          ),
          transaction: transaction,
        ),
      );

      Future<void> decide(UuidValue by, UuidValue threadId, String decision) =>
          as(
            by,
            (transaction) => FeedbackDecision.db.insertRow(
              session,
              FeedbackDecision(threadId: threadId, decision: decision),
              transaction: transaction,
            ),
          );

      Future<List<FeedbackView>> readBy(UuidValue person, UuidValue on) =>
          endpoints.feedback.threadsOf(signedIn(person), on);

      test("a report reaches its author's inbox, new to them until read, and "
          'everyone learning it reads it with its writer', () async {
        final publication = await japanese();

        final id = await thread(bob, publication);

        final inbox = await endpoints.inbox.inbox(signedIn(alice));
        expect(inbox.single.threadId, id);
        expect(inbox.single.forMe, isTrue);
        expect(inbox.single.unseen, isTrue);
        expect(inbox.single.writer.handle, 'bob');
        expect(inbox.single.studysetTitle, 'Japanese');
        expect(
          (jsonDecode(inbox.single.payload) as Map<String, Object?>)['body'],
          'A typo.',
        );
        expect(await endpoints.inbox.unseen(signedIn(alice)), 1);
        await endpoints.inbox.markSeen(signedIn(alice), id);
        expect(await endpoints.inbox.unseen(signedIn(alice)), 0);
        // Public: Carol reads it too, and so does an anonymous person.
        expect((await readBy(carol, publication)).single.mine, isFalse);
        final anonymous = await person(null, anonymous: true);
        expect(
          await endpoints.feedback.threadsOf(
            signedIn(anonymous, identity: false),
            publication,
          ),
          hasLength(1),
        );
      });

      test('replies count from the writer and the author alone; a reply of '
          "the author's is new to the writer", () async {
        final publication = await japanese();
        final id = await thread(bob, publication);

        await reply(alice, id, 'Fixed in v2.');
        await reply(bob, id, 'Thanks!');
        await reply(carol, id, 'Me too.');

        final view = (await readBy(carol, publication)).single;
        expect([for (final m in view.messages) m.by.handle], ['alice', 'bob']);
        expect(view.messages.first.fromAuthor, isTrue);
        final mine = (await endpoints.inbox.inbox(signedIn(bob))).single;
        expect((mine.mine, mine.unseen), (true, true));
      });

      test('decisions count from the author alone: closed stays readable, '
          'hidden shows to the writer and the author', () async {
        final publication = await japanese();
        final id = await thread(bob, publication);

        await decide(bob, id, 'closed');
        expect((await readBy(carol, publication)).single.status, 'open');
        await decide(alice, id, 'closed');
        expect((await readBy(carol, publication)).single.status, 'closed');
        await decide(alice, id, 'hidden');

        expect(await readBy(carol, publication), isEmpty);
        expect((await readBy(bob, publication)).single.hidden, isTrue);
        expect(await readBy(alice, publication), hasLength(1));
        await decide(alice, id, 'shown');
        expect(await readBy(carol, publication), hasLength(1));
      });

      test('only people with an identity and a public profile write, and '
          'no suggestion under "no derivatives"', () async {
        final publication = await japanese(license: 'CC-BY-ND-4.0');
        final anonymous = await person('anon', anonymous: true);
        final unnamed = await person(null);

        await thread(anonymous, publication);
        await thread(unnamed, publication);
        await thread(bob, publication, kind: 'suggestion');
        await thread(bob, publication);

        final threads = await readBy(carol, publication);
        expect([for (final t in threads) t.kind], ['report']);
      });

      test(
        'a blocked person writes for themselves alone, until unblocked',
        () async {
          final publication = await japanese();
          await thread(bob, publication);

          await endpoints.inbox.block(signedIn(alice), 'BOB');

          expect(await endpoints.inbox.blockedPeople(signedIn(alice)), ['bob']);
          expect(await readBy(carol, publication), isEmpty);
          expect(await endpoints.inbox.inbox(signedIn(alice)), isEmpty);
          expect(await readBy(bob, publication), hasLength(1));
          await endpoints.inbox.unblock(signedIn(alice), 'bob');
          expect(await readBy(carol, publication), hasLength(1));
          await expectLater(
            endpoints.inbox.block(signedIn(alice), 'nobody'),
            throwsA(isA<NotFoundException>()),
          );
        },
      );

      test('blocking and unblocking count among the answers about handles '
          '(30 an hour), as whose a handle is tells that an account has '
          'it', () async {
        // Her handle, new as her profile was made, counted one.
        for (var i = 1; i < handleChecksPerAsker; i++) {
          await countHandleCheck(session, asker: alice.uuid, network: null);
        }

        for (final call in [
          () => endpoints.inbox.block(signedIn(alice), 'bob'),
          () => endpoints.inbox.unblock(signedIn(alice), 'bob'),
        ]) {
          await expectLater(
            call(),
            throwsA(
              isA<ProfileRefusedException>().having(
                (error) => error.reason,
                'reason',
                ProfileRefusal.tooManyHandleChecks,
              ),
            ),
          );
        }
        expect(await endpoints.inbox.blockedPeople(signedIn(alice)), isEmpty);
        await endpoints.inbox.block(signedIn(bob), 'alice');
      });

      test("a suggestion's files go to the author alone", () async {
        final publication = await japanese();
        final image = utf8.encode('an image');
        final hash = sha256.convert(image).toString();
        await session.storage.storeFile(
          storageId: assetStorage,
          path: assetPath(bob, hash),
          byteData: ByteData.sublistView(Uint8List.fromList(image)),
        );
        final id = await thread(
          bob,
          publication,
          kind: 'suggestion',
          payload: {
            'files': [
              {'sha256': hash, 'mimeType': 'image/png'},
            ],
          },
        );

        expect(
          Uint8List.sublistView(
            await endpoints.inbox.file(signedIn(alice), id, hash),
          ),
          image,
        );
        for (final (who, sha) in [
          (carol, hash),
          (alice, '0' * 64),
          (alice, '../$hash'),
        ]) {
          await expectLater(
            endpoints.inbox.file(signedIn(who), id, sha),
            throwsA(isA<NotFoundException>()),
            reason: '$who $sha',
          );
        }
      });

      test('the next release credits the writers of the suggestions accepted '
          'since the last', () async {
        final publication = await japanese();
        final accepted = await thread(bob, publication, kind: 'suggestion');
        final declined = await thread(carol, publication, kind: 'suggestion');
        await decide(alice, accepted, 'accepted');
        await decide(alice, declined, 'declined');
        // Something to release.
        final studysetId = (await PublishedStudyset.db.findFirstRow(
          session,
          where: (t) => t.publicId.equals(publication),
        ))!.studysetId;
        await as(
          alice,
          (transaction) => Card.db.insertRow(
            session,
            Card(studysetId: studysetId, position: 'a1'),
            transaction: transaction,
          ),
        );
        await as(alice, (transaction) async {
          final card = (await Card.db.find(
            session,
            where: (t) => t.position.equals('a1'),
            transaction: transaction,
          )).single;
          await CardRevision.db.insertRow(
            session,
            CardRevision(
              cardId: card.id!,
              parents: [],
              authorId: alice,
              payload: json({'schemaVersion': 9, 'type': 'frontBack'}),
            ),
            transaction: transaction,
          );
        });

        await endpoints.publish.publish(
          signedIn(alice),
          studysetId,
          'japanese',
          '',
        );

        final log = await Process.run('git', [
          '--git-dir',
          repositoryOf(publication).directory.path,
          'log',
          '-1',
          '--format=%B',
          'v2',
        ]);
        expect('${log.stdout}', contains('Co-authored-by: bob <bob@'));
        expect('${log.stdout}', isNot(contains('carol')));
      });

      test('the inbox needs an identity; reading needs signing in', () async {
        final publication = await japanese();
        final anonymous = signedIn(alice, identity: false);

        await expectLater(
          endpoints.inbox.inbox(anonymous),
          throwsA(isA<ServerpodInsufficientAccessException>()),
        );
        await expectLater(
          endpoints.inbox.block(anonymous, 'bob'),
          throwsA(isA<ServerpodInsufficientAccessException>()),
        );
        await expectLater(
          endpoints.feedback.threadsOf(
            sessionBuilder.copyWith(
              authentication: AuthenticationOverride.unauthenticated(),
            ),
            publication,
          ),
          throwsA(isA<ServerpodUnauthenticatedException>()),
        );
      });

      test('deleting a person deletes whom they blocked and what they '
          'read', () async {
        final publication = await japanese();
        final id = await thread(bob, publication);
        await endpoints.inbox.block(signedIn(alice), 'carol');
        await endpoints.inbox.markSeen(signedIn(alice), id);

        await deletePerson(session, alice);
        people.remove(alice);

        expect(await FeedbackBlock.db.count(session), 0);
        expect(await FeedbackSeen.db.count(session), 0);
      });
    },
    databaseInterceptor: syncDatabaseInterceptor,
    rollbackDatabase: RollbackDatabase.disabled,
  );
}
