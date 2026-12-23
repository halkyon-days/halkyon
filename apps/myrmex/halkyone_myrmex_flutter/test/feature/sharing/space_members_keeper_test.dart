import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_app/testing.dart';
import 'package:halkyone_myrmex_flutter/src/feature/sharing/data/space_members_keeper.dart';

/// Each shared space's members kept on the device after every sync (ADR
/// 0052, D7): what names an assignee, and the person's own membership,
/// which they complete and assign tasks by, offline too.
void main() {
  late FakeSharedKeysServer keyServer;
  late FakeSharedSpaceServer server;
  late SpaceFaces faces;
  late Set<String> memberOf;

  setUp(() async {
    keyServer = FakeSharedKeysServer();
    server = FakeSharedSpaceServer(keyServer)
      ..addPerson('alice', handle: 'alice', keys: _keys(1))
      ..addPerson('bob', handle: 'bob', keys: _keys(2));
    faces = SpaceFaces(MemorySpaceFaceStore());
    await faces.open();
    memberOf = {};
  });

  SpaceMembersKeeper keeperOf(
    SharedSpaceGateway gateway, {
    SharedKeysGateway? keys,
  }) => SpaceMembersKeeper.onModule(
    gateway,
    faces,
    () async => memberOf,
    keys: keys,
  );

  test("keeps every shared space's members after a sync, the person's own "
      'membership among them', () async {
    final alice = server.as('alice');
    final space = await alice.create('project');
    await alice.invite(space, 'bob', SpaceRole.editor);
    await server.joinAll('bob');
    memberOf.add(space);
    final syncs = StreamController<void>.broadcast();
    addTearDown(syncs.close);
    final keeper = keeperOf(server.as('bob'))..keepUpOn(syncs.stream);
    addTearDown(keeper.dispose);

    syncs.add(null);
    await pumpEventQueue();
    await keeper.idle;

    expect(faces.of(space).map((face) => face.handle), ['alice', 'bob']);
    final bob = faces.of(space).singleWhere((face) => face.you);
    expect(bob.handle, 'bob');
    expect(bob.role, SpaceRole.editor);
    expect(keeper.meIn(space), bob.member);
    expect(keeper.meIn('another'), isNull);
  });

  test("keeps each member's account, by the members' keys, so that a "
      "comment's writer shows by their face (D8)", () async {
    final alice = server.as('alice');
    final space = await alice.create('project');
    await alice.invite(space, 'bob', SpaceRole.editor);
    await server.joinAll('bob');
    memberOf.add(space);

    await keeperOf(alice, keys: keyServer.as('alice')).refresh();

    expect(faces.byAccount(space, 'bob')?.handle, 'bob');
    expect(faces.byAccount(space, 'alice')?.you, isTrue);
  });

  test('runs what needs the members after each reading, the members kept '
      'by then (D10)', () async {
    final alice = server.as('alice');
    final space = await alice.create('project');
    memberOf.add(space);
    final syncs = StreamController<void>.broadcast();
    addTearDown(syncs.close);
    final seen = <String?>[];
    final keeper = keeperOf(alice);
    keeper.keepUpOn(
      syncs.stream,
      then: () async => seen.add(keeper.meIn(space)),
    );
    addTearDown(keeper.dispose);
    await keeper.idle;
    syncs.add(null);
    await pumpEventQueue();
    await keeper.idle;

    expect(seen, hasLength(2));
    expect(seen.first, isNotNull);
  });

  test('keeps what it had where the instance is out of reach', () async {
    final alice = server.as('alice');
    final space = await alice.create('project');
    memberOf.add(space);
    await keeperOf(alice).refresh();
    final kept = faces.of(space);

    await keeperOf(_Unreachable()).refresh();

    expect(faces.of(space), kept);
    expect(kept, isNotEmpty);
  });
}

/// Public keys made of [seed], which nothing here opens with.
PublicKeys _keys(int seed) => (
  encryption: Uint8List(32)..fillRange(0, 32, seed),
  signing: Uint8List(32)..fillRange(0, 32, seed),
);

class _Unreachable() extends Fake implements SharedSpaceGateway {
  @override
  Future<List<SpaceMember>> members(String space) =>
      Future.error(const SocketExceptionLike());
}

class const SocketExceptionLike() implements Exception;
