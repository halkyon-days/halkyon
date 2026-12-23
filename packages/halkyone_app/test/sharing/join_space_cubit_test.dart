import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_app/testing.dart';

/// Joining by a link and what is new to whom (Halkyon's ADR 0044, D37 to
/// D40), against the fake instance: a link joins at once, an invitation
/// mailed only with a code to its address; a share stays new until seen.
void main() {
  late FakeSharedSpaceServer server;
  late String space;
  late int syncs;

  setUp(() async {
    server = FakeSharedSpaceServer(FakeSharedKeysServer())
      ..addPerson('owner', handle: 'owner')
      ..addPerson('person', handle: 'person');
    space = await server.as('owner').create('studyset');
    syncs = 0;
  });

  JoinSpaceCubit joining() {
    final cubit = JoinSpaceCubit(server.as('person'), () => syncs++);
    addTearDown(cubit.close);
    return cubit;
  }

  test("a space's link, pasted, is looked up and joined as a Viewer, and a "
      'sync brings it', () async {
    final link = (await server.as('owner').setJoinLink(space, on: true))!;
    final cubit = joining();

    await cubit.look('  $link  ');
    expect(cubit.state.preview!.byEmail, isFalse);
    expect(cubit.state.preview!.inviterHandle, 'owner');
    await cubit.join();

    expect(cubit.state.joined, isTrue);
    expect(syncs, 1);
    expect((await server.as('person').mine()).single.role, SpaceRole.viewer);
  });

  test('a link that holds no more is said so, and nothing joins', () async {
    final cubit = joining();
    await cubit.look('https://learn.example.org/join/gone');
    expect(cubit.state.problem, SpaceRefusal.notFound);
    expect(cubit.state.found, isFalse);
    expect(await server.as('person').mine(), isEmpty);
  });

  test(
    'an invitation mailed joins only once a code proves its address',
    () async {
      await server
          .as('owner')
          .inviteByEmail(
            space,
            'dana@example.org',
            SpaceRole.editor,
            'en',
          );
      final cubit = joining();
      await cubit.look(server.mailed.single.token);
      expect(cubit.state.preview!.byEmail, isTrue);

      await cubit.sendCode('person@example.org', language: 'en');
      await cubit.join(code: server.codeFor('person@example.org'));
      expect(cubit.state.problem, SpaceRefusal.otherAddress);
      expect(cubit.state.joined, isFalse);

      await cubit.sendCode('dana@example.org', language: 'en');
      expect(cubit.state.address, 'dana@example.org');
      await cubit.join(code: 'WRONG');
      expect(cubit.state.problem, SpaceRefusal.wrongCode);

      await cubit.join(code: server.codeFor('dana@example.org'));
      expect(cubit.state.problem, isNull);
      expect(cubit.state.joined, isTrue);
      expect((await server.as('person').mine()).single.role, SpaceRole.editor);
    },
  );

  test('a space shared with the person is new until seen, read again after '
      'each merge, and left from there', () async {
    final merges = StreamController<void>.broadcast();
    addTearDown(merges.close);
    final cubit = NewSharesCubit(server.as('person'), merges.stream);
    addTearDown(cubit.close);
    await cubit.refresh();
    expect(cubit.state, isEmpty);

    await server.as('owner').invite(space, 'person', SpaceRole.viewer);
    await server.joinAll('person');
    merges.add(null);
    await pumpEventQueue();
    expect(cubit.isNew(space), isTrue);
    expect(cubit.state.single.sharedBy, 'owner');

    await cubit.seen(space);
    expect(cubit.isNew(space), isFalse);
    await cubit.refresh();
    expect(cubit.state, isEmpty);

    final other = await server.as('owner').create('studyset');
    await server.as('owner').invite(other, 'person', SpaceRole.viewer);
    await server.joinAll('person');
    await cubit.refresh();
    expect(await cubit.leave(other), isTrue);
    expect(cubit.state, isEmpty);
    expect((await server.as('person').mine()).map((s) => s.id), [space]);
  });
}
