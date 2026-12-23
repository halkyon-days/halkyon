import 'dart:typed_data';

import 'package:halkyone_taygete_server/src/generated/protocol.dart';
import 'package:halkyone_taygete_server/src/taygete_base.dart';
import 'package:halkyone_taygete_server/src/taygete_data.dart';
import 'package:serverpod/serverpod.dart';
import 'package:serverpod_offline_sync_server/serverpod_offline_sync_server.dart';
import 'package:test/test.dart';

import '../test_tools/serverpod_test_tools.dart';

void main() {
  withServerpod(
    "A person's workouts",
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

      test("Taygete deletes a person's data with them (ADR 0014's hook)", () {
        expect(taygeteBase().deletePersonData, contains(deleteTaygeteData));
      });

      test(
        'deleting a person deletes their space with every key, workout, '
        "series, profile, day, day's series, night, plan, route, training "
        "place, strength plan and weight in it, and nobody else's",
        () async {
          for (final person in [alice, bob]) {
            await _workoutOf(session, person);
          }
          for (final table in [
            'content_key',
            'workout',
            'workout_series',
            'profile',
            'day',
            'day_series',
            'night',
            'plan',
            'route',
            'training_place',
            'strength_plan',
            'body_weight',
          ]) {
            expect(await rowsOf(alice, table), 1, reason: table);
          }

          await session.db.transaction(
            (transaction) => deleteTaygeteData(session, alice, transaction),
          );

          // SELECT count(*) FROM "offline_sync_spaces" WHERE "uuidSpaceId" = $1
          expect(
            await OfflineSyncSpace.db.count(
              session,
              where: (t) => t.uuidSpaceId.equals(alice),
            ),
            0,
          );
          for (final table in [
            'content_key',
            'workout',
            'workout_series',
            'profile',
            'day',
            'day_series',
            'night',
            'plan',
            'route',
            'training_place',
            'strength_plan',
            'body_weight',
          ]) {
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

/// A key, a workout, a series of it, a profile, a day, a series of it, a
/// night, a plan, a route and a training place in [person]'s personal space, written as their
/// device would through the sync engine (payloads stand in for sealed ones: the server never reads
/// them).
Future<void> _workoutOf(Session session, UuidValue person) =>
    _syncDatabases[session]!.transactionForUser(person, (transaction) async {
      final sealed = ByteData.sublistView(Uint8List.fromList([1, 2, 3]));
      await ContentKey.db.insertRow(
        session,
        ContentKey(dataKeyId: 'p1.0.key', sealedKey: sealed),
        transaction: transaction,
      );
      final workout = await Workout.db.insertRow(
        session,
        Workout(keyId: 'p1.0.key', payload: sealed, nonce: sealed),
        transaction: transaction,
      );
      await WorkoutSeries.db.insertRow(
        session,
        WorkoutSeries(
          workoutId: workout.id!,
          keyId: 'p1.0.key',
          payload: sealed,
          nonce: sealed,
        ),
        transaction: transaction,
      );
      await Profile.db.insertRow(
        session,
        Profile(keyId: 'p1.0.key', payload: sealed, nonce: sealed),
        transaction: transaction,
      );
      final day = await Day.db.insertRow(
        session,
        Day(keyId: 'p1.0.key', payload: sealed, nonce: sealed),
        transaction: transaction,
      );
      await DaySeries.db.insertRow(
        session,
        DaySeries(
          dayId: day.id!,
          keyId: 'p1.0.key',
          payload: sealed,
          nonce: sealed,
        ),
        transaction: transaction,
      );
      await Night.db.insertRow(
        session,
        Night(keyId: 'p1.0.key', payload: sealed, nonce: sealed),
        transaction: transaction,
      );
      await Plan.db.insertRow(
        session,
        Plan(keyId: 'p1.0.key', payload: sealed, nonce: sealed),
        transaction: transaction,
      );
      await SavedRoute.db.insertRow(
        session,
        SavedRoute(keyId: 'p1.0.key', payload: sealed, nonce: sealed),
        transaction: transaction,
      );
      await TrainingPlace.db.insertRow(
        session,
        TrainingPlace(keyId: 'p1.0.key', payload: sealed, nonce: sealed),
        transaction: transaction,
      );
      await StrengthPlan.db.insertRow(
        session,
        StrengthPlan(keyId: 'p1.0.key', payload: sealed, nonce: sealed),
        transaction: transaction,
      );
      await BodyWeight.db.insertRow(
        session,
        BodyWeight(keyId: 'p1.0.key', payload: sealed, nonce: sealed),
        transaction: transaction,
      );
    });
