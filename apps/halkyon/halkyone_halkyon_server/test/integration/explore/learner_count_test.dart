import 'dart:typed_data';

import 'package:halkyone_base_server/base.dart';
import 'package:halkyone_halkyon_server/src/explore/learner_count.dart';
import 'package:halkyone_halkyon_server/src/explore/learning_count_endpoint.dart';
import 'package:halkyone_halkyon_server/src/generated/protocol.dart';
import 'package:serverpod/serverpod.dart';
import 'package:serverpod_auth_idp_server/core.dart';
import 'package:serverpod_offline_sync_server/serverpod_offline_sync_server.dart';
import 'package:test/test.dart';

import '../support/auth_fixtures.dart';
import '../support/sync_database.dart';
import '../test_tools/serverpod_test_tools.dart';

void main() {
  test('learners are shown rounded down, never fewer than 5', () {
    expect(
      [
        for (final n in [
          0,
          4,
          5,
          9,
          10,
          19,
          20,
          49,
          50,
          99,
          100,
          250,
          999,
          1000,
        ])
          learnersShown(n),
      ],
      [null, null, 5, 5, 10, 10, 20, 20, 50, 50, 100, 200, 500, 1000],
    );
  });

  withServerpod(
    'Counting learners',
    (sessionBuilder, endpoints) {
      late Session session;
      final now = DateTime.utc(2026, 10, 9, 12);
      final people = <UuidValue>[];
      late PublishedStudyset japanese;

      setUp(() async {
        Serverpod.instance.initializeOfflineSync(syncTables: syncTables);
        useHalkyonBase(sessionBuilder);
        session = sessionBuilder.build();
        japanese = await PublishedStudyset.db.insertRow(
          session,
          PublishedStudyset(
            publicId: const Uuid().v4obj(),
            studysetId: const Uuid().v7obj(),
            authUserId: const Uuid().v7obj(),
            slug: 'japanese',
            createdAt: now,
          ),
        );
      });

      tearDown(() async {
        for (final person in people) {
          await deletePerson(session, person);
        }
        people.clear();
        await PublishedStudyset.db.deleteRow(session, japanese);
      });

      TestSessionBuilder signedIn(UuidValue person, {bool anonymous = false}) =>
          sessionBuilder.copyWith(
            authentication: AuthenticationOverride.authenticationInfo(
              person.uuid,
              anonymous ? const {} : {identified},
            ),
          );

      /// A person (with an identity unless [anonymous]), counted if
      /// [counted], who studied a private copy of Japanese on [daysAgo] (a
      /// review in [mode] each), which their device [reported], and since
      /// put it in Recently deleted if [deleted]. Returns the copy.
      Future<UuidValue> learner({
        bool counted = true,
        bool anonymous = false,
        List<int> daysAgo = const [1, 2, 3],
        String mode = 'review',
        bool deleted = false,
        bool reported = true,
      }) async {
        final person = (await AuthServices.instance.authUsers.create(
          session,
          scopes: anonymous ? const {} : {identified},
        )).id;
        people.add(person);
        final studyset = await asPerson(session, person, (transaction) async {
          // A private copy: its origin is encrypted (ADR 0019).
          final studyset = (await Studyset.db.insertRow(
            session,
            Studyset(
              deletedAt: deleted ? now : null,
              keyId: 'studyset-key',
              nonce: ByteData(24),
              payload: ByteData.sublistView(Uint8List.fromList([0xff, 1, 2])),
            ),
            transaction: transaction,
          )).id!;
          final card = (await Card.db.insertRow(
            session,
            Card(studysetId: studyset, position: 'a0'),
            transaction: transaction,
          )).id!;
          for (final days in daysAgo) {
            await ReviewLog.db.insertRow(
              session,
              ReviewLog(
                cardId: card,
                rating: 3,
                reviewedAt: now.subtract(Duration(days: days)),
                durationMs: 1000,
                mode: mode,
              ),
              transaction: transaction,
            );
          }
          return studyset;
        });
        if (counted && !anonymous) {
          await endpoints.learningCount.setCounted(signedIn(person), true);
        } else if (counted) {
          // Only the endpoint is refused an anonymous person; their row is
          // made as a modified server would, and still never counts.
          await CountedLearner.db.insertRow(
            session,
            CountedLearner(authUserId: person, since: now),
          );
          await LearningCopy.db.insertRow(
            session,
            LearningCopy(
              authUserId: person,
              publicationId: japanese.publicId.uuid,
              studysetId: studyset,
            ),
          );
        }
        if (reported && !anonymous) {
          await endpoints.learningCount.reportCopies(signedIn(person), [
            CopyReport(
              publicationId: japanese.publicId.uuid,
              studysetIds: [studyset],
            ),
          ]);
        }
        return studyset;
      }

      Future<int> counted() async {
        await countLearnersOf(session, now: now);
        return (await PublishedStudyset.db.findById(
          session,
          japanese.id!,
        ))!.learners;
      }

      test('counts the people with an identity who chose to be, studying a '
          'copy their device reported on 3 days of the last 30', () async {
        await learner();
        await learner(daysAgo: [1, 1, 1, 2, 29]);

        expect(await counted(), 2);
      });

      test('leaves out who chose not to be counted, anonymous people, too '
          'little or too long ago, a copy deleted, and one never '
          'reported', () async {
        await learner(counted: false);
        await learner(anonymous: true);
        await learner(daysAgo: [1, 2]);
        await learner(daysAgo: [31, 32, 40]);
        await learner(mode: 'reset');
        await learner(deleted: true);
        await learner(reported: false);

        expect(await counted(), 0);
      });

      test("a studyset reported that isn't the reporter's own never "
          'counts', () async {
        final alices = await learner(reported: false);
        await learner(daysAgo: const []);
        final mallory = people.last;

        await endpoints.learningCount.reportCopies(signedIn(mallory), [
          CopyReport(
            publicationId: japanese.publicId.uuid,
            studysetIds: [alices],
          ),
        ]);

        expect(await counted(), 0);
      });

      test('a count goes down when learning stops, or the person no longer '
          'wants to be counted', () async {
        await learner();
        expect(await counted(), 1);

        await endpoints.learningCount.setCounted(
          signedIn(people.last),
          false,
        );
        expect(await counted(), 0);
        expect(
          await LearningCopy.db.count(
            session,
            where: (t) => t.authUserId.equals(people.last),
          ),
          0,
        );

        await learner();
        expect(await counted(), 1);
        final gone = people.last;
        await deletePerson(session, people.removeLast());
        expect(await counted(), 0);
        // Nothing of theirs stays behind, whatever the count says.
        expect(
          await CountedLearner.db.count(
            session,
            where: (t) => t.authUserId.equals(gone),
          ),
          0,
        );
        expect(
          await LearningCopy.db.count(
            session,
            where: (t) => t.authUserId.equals(gone),
          ),
          0,
        );
      });

      test("a person reports at most an hour's worth of times", () async {
        final copy = await learner();
        final person = people.last;
        final report = [
          CopyReport(
            publicationId: japanese.publicId.uuid,
            studysetIds: [copy],
          ),
        ];
        // The learner reported once already.
        for (var i = 1; i < copyReportsPerHour; i++) {
          expect(
            await endpoints.learningCount.reportCopies(
              signedIn(person),
              report,
            ),
            isTrue,
          );
        }

        expect(
          await endpoints.learningCount.reportCopies(signedIn(person), []),
          isFalse,
        );
        expect(await counted(), 1);
      });

      test('reports are kept only while the person chose to be counted, '
          'each replacing the last', () async {
        final copy = await learner(counted: false);
        final person = people.last;
        final report = [
          CopyReport(
            publicationId: japanese.publicId.uuid,
            studysetIds: [copy],
          ),
        ];

        expect(
          await endpoints.learningCount.reportCopies(signedIn(person), report),
          isFalse,
        );
        expect(
          await endpoints.learningCount.counted(signedIn(person)),
          isFalse,
        );
        await endpoints.learningCount.setCounted(signedIn(person), true);
        expect(await endpoints.learningCount.counted(signedIn(person)), isTrue);
        expect(
          await endpoints.learningCount.reportCopies(signedIn(person), report),
          isTrue,
        );
        expect(await counted(), 1);

        await endpoints.learningCount.reportCopies(signedIn(person), []);
        expect(await counted(), 0);
      });

      test('anonymous people are refused', () async {
        final person = const Uuid().v7obj();

        await expectLater(
          endpoints.learningCount.setCounted(
            signedIn(person, anonymous: true),
            true,
          ),
          throwsA(isA<ServerpodInsufficientAccessException>()),
        );
        await expectLater(
          endpoints.learningCount.reportCopies(
            signedIn(person, anonymous: true),
            [],
          ),
          throwsA(isA<ServerpodInsufficientAccessException>()),
        );
        await expectLater(
          endpoints.learningCount.counted(signedIn(person, anonymous: true)),
          throwsA(isA<ServerpodInsufficientAccessException>()),
        );
        expect(await CountedLearner.db.count(session), 0);
      });
    },
    databaseInterceptor: syncDatabaseInterceptor,
    rollbackDatabase: RollbackDatabase.disabled,
  );
}
