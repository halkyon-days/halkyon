import 'package:halkyone_base_server/base.dart';
import 'package:halkyone_taygete_server/src/pruning.dart';
import 'package:halkyone_taygete_server/src/taygete_base.dart';
import 'package:serverpod/protocol.dart' show FutureCallEntry;
import 'package:serverpod/serverpod.dart';
import 'package:serverpod_auth_idp_server/core.dart';
import 'package:test/test.dart';

import 'support/taygete_fixtures.dart';
import 'test_tools/serverpod_test_tools.dart';

void main() {
  withServerpod(
    "Taygete's server",
    // Signing in runs concurrent transactions (the rate limit and the new
    // account), which the test's database rollback can't wrap. So these
    // tests don't roll back; they delete what they create instead.
    rollbackDatabase: RollbackDatabase.disabled,
    (sessionBuilder, endpoints) {
      late Serverpod pod;

      setUp(() async {
        useTaygeteBase(sessionBuilder);
        pod = sessionBuilder.build().serverpod;
        await _deleteAll(sessionBuilder.build());
      });
      tearDown(() => _deleteAll(sessionBuilder.build()));

      /// Calls [method] of the module's endpoint [endpoint] as a request
      /// reaches it: through the server's own dispatch, under the name the
      /// app's client calls (`halkyone_base.<endpoint>`).
      Future<Object?> call(
        String endpoint,
        String method, [
        Map<String, Object?> parameters = const {},
      ]) {
        final connector = pod.endpoints.getConnectorByName(
          'halkyone_base.$endpoint',
        );
        final methodConnector =
            connector!.methodConnectors[method]! as MethodConnector;
        return methodConnector.call(sessionBuilder.build(), parameters);
      }

      test('its basics name the app it serves, `taygete`, so only Taygete takes it '
          'for an instance of its own', () async {
        final basics = (await call('instance', 'basics'))! as InstanceBasics;

        expect(basics.app, 'taygete');
        expect(basics.minimumAppBuild, 7);
        expect(
          basics.sourceCodeUrl,
          'https://code.halkyon.app/halkyon-days/halkyon',
        );
      });

      test('makes no account without a way in: the module signs nobody in '
          'anonymously (ADR 0020, D25)', () {
        expect(
          pod.endpoints.getConnectorByName('halkyone_base.anonymousIdp'),
          isNull,
        );
        expect(
          pod.endpoints.getConnectorByName('halkyone_base.instance'),
          isNotNull,
        );
      });

      test("is a member of the instance's register the operator names, and "
          'holds the register otherwise (ADR 0016)', () {
        expect(
          taygeteBase(
            accounts: AccountsMode.fromEnvironment(const {
              'ACCOUNT_REGISTER_URL': 'http://learn:8082',
            }),
          ).accounts,
          isA<MemberOfRegister>().having(
            (member) => member.register,
            'register',
            Uri.parse('http://learn:8082'),
          ),
        );
        expect(
          taygeteBase(accounts: AccountsMode.fromEnvironment(const {}))
              .accounts,
          isA<HoldsRegister>(),
        );
      });

      test(
        'the pruning is scheduled once, however often the server starts, '
        'and the one under its earlier name goes',
        () async {
          // INSERT INTO "serverpod_future_call" (…) VALUES (…)
          await FutureCallEntry.db.insertRow(
            sessionBuilder.build(),
            FutureCallEntry(
              name: 'PruningFutureCall.pruneAnonymousPeople',
              time: DateTime.utc(2026, 10, 25, 3, 17),
              serverId: 'default',
              identifier: 'prune-abandoned-anonymous-people',
            ),
          );
          await schedulePruning(pod);
          await schedulePruning(pod);

          final scheduled = await FutureCallEntry.db.find(
            sessionBuilder.build(),
            where: (t) => t.identifier.inSet(pruningIdentifiers.toSet()),
          );
          expect(
            scheduled.map((entry) => entry.identifier),
            unorderedEquals(pruningIdentifiers),
          );
          expect(
            await FutureCallEntry.db.count(
              sessionBuilder.build(),
              where: (t) =>
                  t.identifier.equals('prune-abandoned-anonymous-people'),
            ),
            0,
          );
        },
      );
    },
  );
}

/// Deletes every rate-limit record, every person (their sessions go with
/// them, `ON DELETE CASCADE`) and every future call.
Future<void> _deleteAll(Session session) async {
  await RateLimitedRequestAttempt.db.deleteWhere(
    session,
    where: (t) => t.id.notEquals(null),
  );
  await AuthUser.db.deleteWhere(session, where: (t) => t.id.notEquals(null));
  await FutureCallEntry.db.deleteWhere(
    session,
    where: (t) => t.id.notEquals(null),
  );
}
