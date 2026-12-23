import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_app/testing.dart';

/// A shared space's members as its Share sheet shows them (Halkyon's ADR
/// 0044, D29, D32): read with the person's role, changed through the
/// instance, each refusal said, and nothing changed by one.
void main() {
  late FakeSharedSpaceServer server;
  late String space;

  SharedKeys keysOf(FakeSharedKeysServer keys, String person) => SharedKeys(
    keys.as(person),
    KeyPins(MemoryKeyPinStore()),
    FakeContentCipher(),
    me: person,
  );

  SpaceMembersCubit cubitOf(String person) =>
      SpaceMembersCubit(server.as(person), keysOf(server.keys, person), space);

  setUp(() async {
    server = FakeSharedSpaceServer(FakeSharedKeysServer())
      ..addPerson('alice', handle: 'alice')
      ..addPerson('bob', handle: 'bob')
      ..addPerson('carol', handle: 'carol');
    space = await server.as('alice').create('studyset');
  });

  test("reads the members with the person's own role", () async {
    await server.as('alice').invite(space, 'bob', SpaceRole.viewer);
    await server.joinAll('bob');
    final cubit = cubitOf('bob');
    addTearDown(cubit.close);

    await cubit.load();

    final state = cubit.state as SpaceMembersStateReady;
    expect(state.members.map((m) => m.handle), ['alice', 'bob']);
    expect(state.yourRole, SpaceRole.viewer);
  });

  test('the Owner invites and changes roles; the list follows', () async {
    final cubit = cubitOf('alice');
    addTearDown(cubit.close);
    await cubit.load();

    expect(
      await cubit.invite(' bob ', SpaceRole.editor),
      isA<SpaceActionDone>(),
    );
    var state = cubit.state as SpaceMembersStateReady;
    final bob = state.members.singleWhere((m) => m.handle == 'bob');
    expect(bob.role, SpaceRole.editor);

    expect(
      await cubit.setRole(bob, SpaceRole.viewer),
      isA<SpaceActionDone>(),
    );
    state = cubit.state as SpaceMembersStateReady;
    expect(
      state.members.singleWhere((m) => m.handle == 'bob').role,
      SpaceRole.viewer,
    );
  });

  test('a refusal is said, and changes nothing', () async {
    final cubit = cubitOf('alice');
    addTearDown(cubit.close);
    await cubit.load();
    final before = cubit.state;

    expect(
      await cubit.invite('nobody', SpaceRole.editor),
      isA<SpaceActionRefused>().having(
        (a) => a.reason,
        'reason',
        SpaceRefusal.noSuchHandle,
      ),
    );
    expect(cubit.state, before);
  });

  test("a member who isn't the Owner manages nobody", () async {
    await server.as('alice').invite(space, 'bob', SpaceRole.editor);
    await server.joinAll('bob');
    await server.as('alice').invite(space, 'carol', SpaceRole.viewer);
    await server.joinAll('carol');
    final cubit = cubitOf('bob');
    addTearDown(cubit.close);
    await cubit.load();
    final carol = (cubit.state as SpaceMembersStateReady).members.singleWhere(
      (m) => m.handle == 'carol',
    );

    final Matcher notAllowed = isA<SpaceActionRefused>().having(
      (a) => a.reason,
      'reason',
      SpaceRefusal.notAllowed,
    );
    expect(
      await cubit.invite('carol', SpaceRole.editor),
      isA<SpaceActionRefused>(),
    );
    expect(await cubit.setRole(carol, SpaceRole.editor), notAllowed);
    expect(await cubit.remove(carol), notAllowed);
    expect(await cubit.handOn(carol), notAllowed);
    expect(await cubit.delete(), notAllowed);
    expect(
      (await server.as('alice').members(space))
          .singleWhere((m) => m.handle == 'carol')
          .role,
      SpaceRole.viewer,
    );
  });

  test('the Owner leaves only naming who takes it on', () async {
    await server.as('alice').invite(space, 'bob', SpaceRole.editor);
    await server.joinAll('bob');
    final cubit = cubitOf('alice');
    addTearDown(cubit.close);
    await cubit.load();
    final bob = (cubit.state as SpaceMembersStateReady).members.singleWhere(
      (m) => m.handle == 'bob',
    );

    expect(
      await cubit.leave(),
      isA<SpaceActionRefused>().having(
        (a) => a.reason,
        'reason',
        SpaceRefusal.nextOwnerNeeded,
      ),
    );
    expect(await cubit.leave(nextOwner: bob), isA<SpaceActionDone>());
    expect(await server.as('alice').mine(), isEmpty);
    expect(
      [
        for (final shared in await server.as('bob').mine())
          (shared.id, shared.role),
      ],
      [(space, SpaceRole.owner)],
    );
  });

  test('a space out of reach is said so', () async {
    final cubit = SpaceMembersCubit(
      server.as('mallory'),
      keysOf(server.keys, 'mallory'),
      space,
    );
    addTearDown(cubit.close);

    await cubit.load();

    expect(cubit.state, isA<SpaceMembersStateFailed>());
  });
}
