import 'package:halkyone_base_server/base.dart';
import 'package:halkyone_myrmex_server/src/generated/protocol.dart';
import 'package:halkyone_myrmex_server/src/myrmex_base.dart';
import 'package:halkyone_sync_server/halkyone_sync_server.dart';
import 'package:serverpod/serverpod.dart';
import 'package:serverpod_offline_sync_server/serverpod_offline_sync_server.dart';
import 'package:test/test.dart';

import '../support/myrmex_fixtures.dart';
import '../test_tools/serverpod_test_tools.dart';

/// Myrmex's shared projects on halkyone_base's shared spaces (ADR 0052, step
/// 1): the module's spaces kept in step with Myrmex's sync engine, as
/// Halkyon's are (Halkyon's ADR 0044, D15), and refused to anyone outside
/// them.
void main() {
  withServerpod('Shared projects on the sync engine', (
    sessionBuilder,
    endpoints,
  ) {
    late Session session;
    late Serverpod pod;
    late OfflineSyncSpaces engine;
    late UuidValue alice;
    late UuidValue bob;
    final spaces = <UuidValue>[];

    setUp(() {
      Serverpod.instance.initializeOfflineSync(syncTables: syncTables);
      useMyrmexBase(sessionBuilder);
      session = sessionBuilder.build();
      pod = session.serverpod;
      engine = OfflineSyncSpaces(session);
      alice = const Uuid().v7obj();
      bob = const Uuid().v7obj();
    });

    tearDown(() async {
      for (final space in [...spaces, alice, bob]) {
        await session.db.unsafeExecute(
          'DELETE FROM "offline_sync_spaces" WHERE "uuidSpaceId" = @space',
          parameters: QueryParameters.named({'space': space.uuid}),
        );
      }
      spaces.clear();
    });

    /// Calls [method] of the module's `sharedSpace` endpoint as [person],
    /// through the server's own dispatch, as the app's client reaches it.
    Future<Object?> asPerson(
      UuidValue person,
      String method, [
      Map<String, Object?> parameters = const {},
    ]) {
      final connector = pod.endpoints.getConnectorByName(
        'halkyone_base.sharedSpace',
      );
      final methodConnector =
          connector!.methodConnectors[method]! as MethodConnector;
      return methodConnector.call(
        sessionBuilder
            .copyWith(
              authentication: AuthenticationOverride.authenticationInfo(
                person.uuid,
                {identified},
              ),
            )
            .build(),
        parameters,
      );
    }

    /// A project [person] shares: its space, made through the endpoint.
    Future<UuidValue> shared(UuidValue person) async {
      final info =
          (await asPerson(person, 'create', {'kind': 'project'}))!
              as SharedSpaceInfo;
      spaces.add(info.id);
      return info.id;
    }

    test('Myrmex hands its sync engine to the module', () {
      expect(myrmexBase().spaces, isA<SyncSpaceGrants>());
    });

    test('a project shared is a space its Owner writes in, in the module and '
        'in the engine', () async {
      final space = await shared(alice);

      expect(
        await engine.roleOf(user: alice, space: space),
        OfflineSyncSpaceRole.readWrite,
      );
      final [owner] =
          (await asPerson(alice, 'members', {'space': space}))!
              as List<SharedSpaceMemberInfo>;
      expect(owner.role, SharedSpaceRole.owner);
    });

    test('someone outside a shared project finds nothing of it, may invite '
        'nobody to it, and has no grant in the engine', () async {
      final space = await shared(alice);

      await expectLater(
        asPerson(bob, 'members', {'space': space}),
        throwsA(isA<SharedSpaceNotFoundException>()),
      );
      await expectLater(
        asPerson(bob, 'invite', {
          'space': space,
          'handle': 'carol',
          'role': SharedSpaceRole.editor,
        }),
        throwsA(isA<Exception>()),
      );
      expect(await engine.roleOf(user: bob, space: space), isNull);
    });

    test('an Owner who goes hands a shared project on, in the engine too, '
        'and their own space goes as before', () async {
      final space = await shared(alice);
      await SharedSpaceMember.db.insertRow(
        session,
        SharedSpaceMember(
          sharedSpaceId: space,
          authUserId: bob,
          role: SharedSpaceRole.viewer,
          joinedAt: DateTime.now().toUtc().add(const Duration(seconds: 1)),
        ),
      );
      await session.db.transaction(
        (t) => SyncSpaceGrants().grant(
          session,
          space,
          bob,
          writes: false,
          transaction: t,
        ),
      );

      await deletePerson(session, alice);

      expect(await engine.members(space), {
        bob: OfflineSyncSpaceRole.readWrite,
      });
      expect(
        await OfflineSyncSpace.db.count(
          session,
          where: (t) => t.uuidSpaceId.equals(alice),
        ),
        0,
      );
    });
  });
}
