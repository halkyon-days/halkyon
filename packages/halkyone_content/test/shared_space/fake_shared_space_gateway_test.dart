import 'package:halkyone_content/halkyone_content.dart';
import 'package:halkyone_content/testing.dart';
import 'package:test/test.dart';

/// The fake instance's shared spaces keep halkyone_base's rules (ADR 0044,
/// D2, D11), which screens are tested against: the Owner alone manages the
/// members, the Owner's role passes only by handing on, and the keys'
/// members follow.
void main() {
  late FakeSharedKeysServer keys;
  late FakeSharedSpaceServer server;
  late SharedSpaceGateway alice;
  late SharedSpaceGateway bob;
  late String space;

  Matcher refused(SpaceRefusal reason) => throwsA(
    isA<SpaceRefused>().having((r) => r.reason, 'reason', reason),
  );

  setUp(() async {
    keys = FakeSharedKeysServer();
    server = FakeSharedSpaceServer(keys)
      ..addPerson('alice', handle: 'alice')
      ..addPerson('bob', handle: 'Bob')
      ..addPerson('carol', handle: 'carol');
    alice = server.as('alice');
    bob = server.as('bob');
    space = await alice.create('studyset');
  });

  test('the Owner invites by handle, whatever its case; the invited '
      'join with the role given (ADR 0049)', () async {
    final invited = await alice.invite(space, 'bob', SpaceRole.viewer);
    expect(invited.handle, 'Bob');
    expect(invited.role, SpaceRole.viewer);
    expect(invited.invited, isTrue);
    expect(await bob.mine(), isEmpty);
    expect(keys.as('bob').keysNeeded(space), throwsA(anything));
    final invitation = (await bob.invitations()).single;
    expect(invitation.space, space);
    expect(invitation.invitedBy, 'alice');
    expect(invitation.role, SpaceRole.viewer);

    await bob.join(invitation.id);

    expect(await bob.invitations(), isEmpty);
    expect(await bob.mine(), [
      (
        id: space,
        kind: 'studyset',
        role: SpaceRole.viewer,
        isNew: true,
        sharedBy: 'alice',
      ),
    ]);
    expect(keys.as('bob').keysNeeded(space), completion(isEmpty));

    await expectLater(
      alice.invite(space, 'nobody', SpaceRole.editor),
      refused(SpaceRefusal.noSuchHandle),
    );
    await expectLater(
      alice.invite(space, 'BOB', SpaceRole.editor),
      refused(SpaceRefusal.alreadyMember),
    );
    await expectLater(
      alice.invite(space, 'carol', SpaceRole.owner),
      refused(SpaceRefusal.ownerRole),
    );
  });

  test('declining leaves nothing; only the invited answer (ADR 0049, D3, '
      'D8)', () async {
    await alice.invite(space, 'bob', SpaceRole.editor);
    final invitation = (await bob.invitations()).single.id;

    expect(await alice.invitations(), isEmpty);
    for (final other in [alice, server.as('carol')]) {
      await expectLater(
        other.join(invitation),
        refused(SpaceRefusal.notFound),
      );
      await expectLater(
        other.decline(invitation),
        refused(SpaceRefusal.notFound),
      );
    }
    await bob.decline(invitation);

    expect(await bob.invitations(), isEmpty);
    expect([for (final m in await alice.members(space)) m.handle], ['alice']);
    final again = await alice.invite(space, 'bob', SpaceRole.viewer);
    expect(await bob.invitations(), hasLength(1));
    await alice.setRole(space, again.id, SpaceRole.editor);
    expect((await bob.invitations()).single.role, SpaceRole.editor);
  });

  test('only the Owner manages the members', () async {
    await alice.invite(space, 'bob', SpaceRole.editor);
    final carol = await alice.invite(space, 'carol', SpaceRole.viewer);
    await server.joinAll('bob');
    await server.joinAll('carol');

    await expectLater(
      bob.invite(space, 'carol', SpaceRole.viewer),
      refused(SpaceRefusal.notAllowed),
    );
    await expectLater(
      bob.setRole(space, carol.id, SpaceRole.editor),
      refused(SpaceRefusal.notAllowed),
    );
    await expectLater(
      bob.remove(space, carol.id),
      refused(SpaceRefusal.notAllowed),
    );
    await expectLater(bob.delete(space), refused(SpaceRefusal.notAllowed));
    await expectLater(
      server.as('mallory').members(space),
      refused(SpaceRefusal.notFound),
    );
  });

  test(
    'the Owner hands on before leaving; the last member deletes instead',
    () async {
      final mine = (await alice.members(space)).single;
      await expectLater(alice.leave(space), refused(SpaceRefusal.lastMember));
      await expectLater(
        alice.remove(space, mine.id),
        refused(SpaceRefusal.self),
      );

      await alice.invite(space, 'bob', SpaceRole.viewer);
      await server.joinAll('bob');
      final invited = (await alice.members(space)).last;
      await expectLater(
        alice.leave(space),
        refused(SpaceRefusal.nextOwnerNeeded),
      );
      await alice.leave(space, nextOwner: invited.id);

      expect(await alice.mine(), isEmpty);
      expect((await bob.mine()).single.role, SpaceRole.owner);
    },
  );

  test('an invitation mailed admits only who proves its address, as its '
      'role; its members see it by email alone', () async {
    final invited = await alice.inviteByEmail(
      space,
      'Dana@example.org',
      SpaceRole.editor,
      'en',
    );
    expect(invited.byEmail, isTrue);
    expect(invited.handle, isNull);
    final token = server.mailed.single.token;
    await expectLater(
      bob.inviteByEmail(space, 'erin@example.org', SpaceRole.viewer, 'en'),
      refused(SpaceRefusal.notFound),
    );

    final preview = await bob.preview(token);
    expect(preview.byEmail, isTrue);
    expect(preview.role, SpaceRole.editor);
    expect(preview.inviterHandle, 'alice');

    final other = await bob.sendJoinCode('bob@example.org', language: 'en');
    await expectLater(
      bob.acceptEmailInvitation(
        token,
        request: other,
        code: server.codeFor('bob@example.org'),
      ),
      refused(SpaceRefusal.otherAddress),
    );
    final right = await bob.sendJoinCode('dana@example.org', language: 'en');
    await expectLater(
      bob.acceptEmailInvitation(token, request: right, code: 'WRONG'),
      refused(SpaceRefusal.wrongCode),
    );
    final joined = await bob.acceptEmailInvitation(
      token,
      request: right,
      code: server.codeFor('dana@example.org'),
    );
    expect(joined.role, SpaceRole.editor);
    expect(joined.isNew, isFalse);
    await expectLater(bob.preview(token), refused(SpaceRefusal.notFound));
  });

  test(
    "a space's link admits whoever opens it as a Viewer while it is on",
    () async {
      await expectLater(
        bob.setJoinLink(space, on: true),
        refused(SpaceRefusal.notFound),
      );
      final link = (await alice.setJoinLink(space, on: true))!;
      final token = joinTokenOf(link)!;
      expect((await bob.preview(token)).role, SpaceRole.viewer);
      expect((await bob.joinByLink(token)).role, SpaceRole.viewer);

      await alice.setJoinLink(space, on: false);
      await expectLater(
        server.as('carol').joinByLink(token),
        refused(SpaceRefusal.notFound),
      );
    },
  );

  test('a space shared with someone is new to them until seen', () async {
    await alice.invite(space, 'bob', SpaceRole.editor);
    await server.joinAll('bob');
    expect((await alice.mine()).single.isNew, isFalse);
    expect((await bob.mine()).single.sharedBy, 'alice');
    await bob.markSeen(space);
    expect((await bob.mine()).single.isNew, isFalse);
  });

  test('an agent may be an Editor, but is made no Owner; members see it as '
      'an agent', () async {
    server
      ..addPerson('bot', handle: 'claude_bot')
      ..agents.add('bot')
      ..agentOwners['bot'] = 'alice';

    final agent = await alice.invite(space, 'claude_bot', SpaceRole.editor);
    expect((agent.agent, agent.role), (true, SpaceRole.editor));
    await alice.setRole(space, agent.id, SpaceRole.viewer);
    await alice.setRole(space, agent.id, SpaceRole.editor);
    await expectLater(
      alice.setRole(space, agent.id, SpaceRole.owner),
      refused(SpaceRefusal.ownerRole),
    );
    await expectLater(
      alice.handOn(space, agent.id),
      refused(SpaceRefusal.agentOwner),
    );
    expect(
      [for (final member in await alice.members(space)) member.agent],
      [false, true],
    );
  });

  test('an agent invited by its owner joins at once; by anyone else, its '
      'owner answers (ADR 0049, D4)', () async {
    server
      ..addPerson('bot', handle: 'claude_bot')
      ..agents.add('bot')
      ..agentOwners['bot'] = 'bob';
    await alice.invite(space, 'claude_bot', SpaceRole.viewer);

    expect(await server.as('bot').invitations(), isEmpty);
    final invitation = (await bob.invitations()).single;
    expect(invitation.agent, 'claude_bot');
    await bob.join(invitation.id);
    expect(
      [for (final m in await alice.members(space)) (m.handle, m.invited)],
      [('alice', false), ('claude_bot', false)],
    );
    expect(await bob.mine(), isEmpty);

    final bobs = await bob.create('studyset');
    final own = await bob.invite(bobs, 'claude_bot', SpaceRole.viewer);
    expect(own.invited, isFalse);
  });

  test("members carry their profile's avatar (ADR 0049, D5)", () async {
    server.addPerson('dave', handle: 'dave', avatarUrl: 'https://a/d.png');
    await alice.invite(space, 'dave', SpaceRole.viewer);
    await server.joinAll('dave');
    expect(
      [for (final m in await alice.members(space)) m.avatarUrl],
      [null, 'https://a/d.png'],
    );
  });
}
