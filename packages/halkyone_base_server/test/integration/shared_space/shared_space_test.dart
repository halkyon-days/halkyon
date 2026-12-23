import 'dart:convert';
import 'dart:typed_data';

import 'package:halkyone_base_server/base.dart';
import 'package:serverpod/serverpod.dart';
import 'package:serverpod_auth_idp_server/core.dart';
import 'package:test/test.dart';

import '../support/fixtures.dart';
import '../test_tools/serverpod_test_tools.dart';

/// The sync engine as a host hands it over, in memory: each space's
/// members, and whether each may write.
final class _Engine implements SpaceGrants {
  final spaces = <UuidValue, Map<UuidValue, bool>>{};

  @override
  Future<UuidValue> create(
    Session session, {
    required UuidValue owner,
    required Transaction transaction,
  }) async {
    final space = const Uuid().v7obj();
    spaces[space] = {owner: true};
    return space;
  }

  @override
  Future<void> grant(
    Session session,
    UuidValue space,
    UuidValue person, {
    required bool writes,
    required Transaction transaction,
  }) async => spaces[space]![person] = writes;

  @override
  Future<void> revoke(
    Session session,
    UuidValue space,
    UuidValue person, {
    required Transaction transaction,
  }) async => spaces[space]?.remove(person);

  @override
  Future<void> delete(
    Session session,
    UuidValue space, {
    required Transaction transaction,
  }) async => spaces.remove(space);
}

/// Shared spaces (ADR 0044, D1, D2, D11, D13, D15 to D17): who may do what
/// in them, every rule refused too, and the engine kept in step.
void main() {
  withServerpod('Shared spaces', (sessionBuilder, endpoints) {
    late Session session;
    late _Engine engine;
    late UuidValue alice;
    late UuidValue bob;
    late UuidValue carol;

    /// A person with an account here and a public profile of [handle].
    Future<UuidValue> person(String handle) async {
      final id = (await AuthServices.instance.authUsers.create(session)).id;
      await saveProfile(session, id, handle: handle, displayName: handle);
      return id;
    }

    setUp(() async {
      engine = _Engine();
      useBase(sessionBuilder, spaces: engine);
      session = sessionBuilder.build();
      alice = await person('alice');
      bob = await person('bob');
      carol = await person('carol');
    });

    TestSessionBuilder signedIn(UuidValue person) => sessionBuilder.copyWith(
      authentication: AuthenticationOverride.authenticationInfo(person.uuid, {
        identified,
      }),
    );

    final api = endpoints.sharedSpace;

    Matcher refused(SharedSpaceRefusal reason) => throwsA(
      isA<SharedSpaceRefusedException>().having(
        (e) => e.reason,
        'reason',
        reason,
      ),
    );
    final notFound = throwsA(isA<SharedSpaceNotFoundException>());

    /// The members of [space] as [viewer] sees them, by handle and role.
    Future<Map<String?, SharedSpaceRole>> rolesIn(
      UuidValue space, [
      UuidValue? viewer,
    ]) async => {
      for (final member in await api.members(signedIn(viewer ?? alice), space))
        member.handle: member.role,
    };

    /// The member [handle] of [space], as its members name them.
    Future<UuidValue> memberId(UuidValue space, String handle) async =>
        (await api.members(
          signedIn(alice),
          space,
        )).singleWhere((member) => member.handle == handle).id;

    /// [person] joins every space they are invited to (ADR 0049, D1).
    Future<void> joins(UuidValue person) async {
      for (final invitation in await api.invitations(signedIn(person))) {
        await api.join(signedIn(person), invitation.id);
      }
    }

    /// A space of Alice's with Bob an Editor and Carol a Viewer, each having
    /// joined.
    Future<UuidValue> shared() async {
      final space = (await api.create(signedIn(alice), 'studyset')).id;
      await api.invite(signedIn(alice), space, 'bob', SharedSpaceRole.editor);
      await api.invite(signedIn(alice), space, 'carol', SharedSpaceRole.viewer);
      await joins(bob);
      await joins(carol);
      return space;
    }

    test('only signed-in people with an identity reach it', () async {
      await expectLater(
        api.mine(
          sessionBuilder.copyWith(
            authentication: AuthenticationOverride.unauthenticated(),
          ),
        ),
        throwsA(isA<ServerpodUnauthenticatedException>()),
      );
      await expectLater(
        api.mine(
          sessionBuilder.copyWith(
            authentication: AuthenticationOverride.authenticationInfo(
              alice.uuid,
              {},
            ),
          ),
        ),
        throwsA(isA<ServerpodInsufficientAccessException>()),
      );
    });

    test('a host without the engine keeps no shared spaces', () async {
      useBase(sessionBuilder);
      await expectLater(
        api.create(signedIn(alice), 'studyset'),
        refused(SharedSpaceRefusal.unavailable),
      );
    });

    test('its maker is its Owner, in the engine as a writer', () async {
      final made = await api.create(signedIn(alice), 'studyset');

      expect(made.role, SharedSpaceRole.owner);
      expect(made.kind, 'studyset');
      expect(engine.spaces[made.id], {alice: true});
      expect(await rolesIn(made.id), {'alice': SharedSpaceRole.owner});
      expect(
        [for (final s in await api.mine(signedIn(alice))) s.id],
        [
          made.id,
        ],
      );
      expect(await api.mine(signedIn(bob)), isEmpty);
    });

    test('someone invited by handle waits, and nothing of the space reaches '
        'them before they join (ADR 0049, D1, D2)', () async {
      final space = (await api.create(signedIn(alice), 'studyset')).id;

      final invited = await api.invite(
        signedIn(alice),
        space,
        'bob',
        SharedSpaceRole.editor,
      );

      expect(invited.invited, isTrue);
      expect(invited.joinedAt, isNull);
      expect(engine.spaces[space], {alice: true});
      expect(await api.mine(signedIn(bob)), isEmpty);
      await expectLater(api.members(signedIn(bob), space), notFound);
      final invitation = (await api.invitations(signedIn(bob))).single;
      expect(invitation.space, space);
      expect(invitation.kind, 'studyset');
      expect(invitation.role, SharedSpaceRole.editor);
      expect(invitation.invitedBy, 'alice');
      expect(invitation.inviterName, 'alice');
      expect(invitation.agent, isNull);
      expect(await api.invitations(signedIn(alice)), isEmpty);
    });

    test('joining makes them a member as invited, an Editor writing and a '
        'Viewer reading, new to them', () async {
      final space = await shared();

      expect(await rolesIn(space), {
        'alice': SharedSpaceRole.owner,
        'bob': SharedSpaceRole.editor,
        'carol': SharedSpaceRole.viewer,
      });
      expect(engine.spaces[space], {alice: true, bob: true, carol: false});
      final carols = (await api.mine(signedIn(carol))).single;
      expect(carols.role, SharedSpaceRole.viewer);
      expect(carols.isNew, isTrue);
      expect(carols.sharedBy, 'alice');
      expect(await api.invitations(signedIn(carol)), isEmpty);
      final members = await api.members(signedIn(bob), space);
      expect(
        [
          for (final m in members)
            if (m.you) m.handle,
        ],
        ['bob'],
      );
      expect(members.every((m) => !m.invited && m.joinedAt != null), isTrue);
    });

    test('declining leaves nothing behind, and they may be invited again '
        '(D3)', () async {
      final space = (await api.create(signedIn(alice), 'studyset')).id;
      await api.invite(signedIn(alice), space, 'bob', SharedSpaceRole.editor);

      await api.decline(
        signedIn(bob),
        (await api.invitations(signedIn(bob))).single.id,
      );

      expect(await api.invitations(signedIn(bob)), isEmpty);
      expect(await rolesIn(space), {'alice': SharedSpaceRole.owner});
      expect(engine.spaces[space], {alice: true});
      expect(await SharedSpaceInvitation.db.count(session), 0);
      await api.invite(signedIn(alice), space, 'bob', SharedSpaceRole.viewer);
      expect(
        (await api.invitations(signedIn(bob))).single.role,
        SharedSpaceRole.viewer,
      );
    });

    test('only the invited answer an invitation; to anyone else it does not '
        'exist (D8)', () async {
      final space = (await api.create(signedIn(alice), 'studyset')).id;
      await api.invite(signedIn(alice), space, 'bob', SharedSpaceRole.editor);
      final invitation = (await api.invitations(signedIn(bob))).single.id;
      final none = const Uuid().v7obj();

      expect(await api.invitations(signedIn(carol)), isEmpty);
      for (final asker in [alice, carol]) {
        await expectLater(api.join(signedIn(asker), invitation), notFound);
        await expectLater(api.decline(signedIn(asker), invitation), notFound);
      }
      await expectLater(api.join(signedIn(bob), none), notFound);
      await expectLater(api.decline(signedIn(bob), none), notFound);
      expect(engine.spaces[space], {alice: true});
      expect(await api.invitations(signedIn(bob)), hasLength(1));

      // Taken back, it is gone for Bob too.
      await api.remove(signedIn(alice), space, await memberId(space, 'bob'));
      expect(await api.invitations(signedIn(bob)), isEmpty);
      await expectLater(api.join(signedIn(bob), invitation), notFound);
      expect(engine.spaces[space], {alice: true});
    });

    test("members show their profile's avatar", () async {
      final space = await shared();
      final png = ByteData.sublistView(
        base64Decode(
          'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==',
        ),
      );
      final avatar = (await endpoints.profile.setAvatar(
        signedIn(bob),
        png,
      )).avatarUrl;

      final members = await api.members(signedIn(carol), space);

      expect(avatar, isNotNull);
      expect(
        {for (final m in members) m.handle: m.avatarUrl},
        {'alice': null, 'bob': avatar, 'carol': null},
      );
    });

    test('an invitation is refused for no such handle, someone already in, '
        'or as Owner; it counts as an answer about a handle', () async {
      final space = await shared();

      await expectLater(
        api.invite(signedIn(alice), space, 'nobody', SharedSpaceRole.viewer),
        refused(SharedSpaceRefusal.noSuchHandle),
      );
      await expectLater(
        api.invite(signedIn(alice), space, 'BOB', SharedSpaceRole.viewer),
        refused(SharedSpaceRefusal.alreadyMember),
      );
      final dave = await person('dave');
      await expectLater(
        api.invite(signedIn(alice), space, 'dave', SharedSpaceRole.owner),
        refused(SharedSpaceRefusal.ownerRole),
      );
      expect(engine.spaces[space]!.containsKey(dave), isFalse);

      // Each answer counts, a refused one too, until the hour's are used.
      var answers = 0;
      for (; answers <= handleChecksPerAsker; answers++) {
        try {
          await api.invite(
            signedIn(alice),
            space,
            'x$answers',
            SharedSpaceRole.viewer,
          );
        } on SharedSpaceRefusedException {
          // No such handle: counted all the same.
        } on ProfileRefusedException {
          break;
        }
      }
      expect(answers, lessThan(handleChecksPerAsker));
      await expectLater(
        api.invite(signedIn(alice), space, 'dave', SharedSpaceRole.viewer),
        throwsA(
          isA<ProfileRefusedException>().having(
            (e) => e.reason,
            'reason',
            ProfileRefusal.tooManyHandleChecks,
          ),
        ),
      );
    });

    test('someone with no account here yet is invited, and the invitation '
        'still waits for them once they sign in here (D13, D17; ADR 0049, '
        'D2)', () async {
      final space = await shared();
      final dave = const Uuid().v7obj();
      await saveProfile(session, dave, handle: 'dave', displayName: 'Dave');

      final invited = await api.invite(
        signedIn(alice),
        space,
        'dave',
        SharedSpaceRole.editor,
      );
      expect(invited.invited, isTrue);
      await issueSession(session, dave, method: 'test');

      expect(engine.spaces[space]!.containsKey(dave), isFalse);
      expect((await api.invitations(signedIn(dave))).single.space, space);
      await joins(dave);
      expect(engine.spaces[space]![dave], isTrue);
      final members = await api.members(signedIn(dave), space);
      expect(
        members.singleWhere((m) => m.handle == 'dave').invited,
        isFalse,
      );
      expect(await SharedSpaceInvitation.db.count(session), 0);
    });

    test("a space is unknown to whoever isn't in it, as one that doesn't "
        'exist', () async {
      final space = await shared();
      final dave = await person('dave');
      final none = const Uuid().v7obj();

      for (final asked in [space, none]) {
        await expectLater(api.members(signedIn(dave), asked), notFound);
        await expectLater(
          api.invite(signedIn(dave), asked, 'bob', SharedSpaceRole.viewer),
          notFound,
        );
        await expectLater(api.leave(signedIn(dave), asked), notFound);
        await expectLater(api.delete(signedIn(dave), asked), notFound);
      }
    });

    test('only the Owner manages the members, unless members may '
        'invite', () async {
      final space = await shared();
      final carolsId = await memberId(space, 'carol');
      await person('dave');

      for (final member in [bob, carol]) {
        await expectLater(
          api.invite(signedIn(member), space, 'dave', SharedSpaceRole.viewer),
          refused(SharedSpaceRefusal.notAllowed),
        );
        await expectLater(
          api.setRole(
            signedIn(member),
            space,
            carolsId,
            SharedSpaceRole.editor,
          ),
          refused(SharedSpaceRefusal.notAllowed),
        );
        await expectLater(
          api.remove(signedIn(member), space, carolsId),
          refused(SharedSpaceRefusal.notAllowed),
        );
        await expectLater(
          api.handOn(signedIn(member), space, carolsId),
          refused(SharedSpaceRefusal.notAllowed),
        );
        await expectLater(
          api.delete(signedIn(member), space),
          refused(SharedSpaceRefusal.notAllowed),
        );
      }

      await SharedSpace.db.updateWhere(
        session,
        columnValues: (t) => [t.membersInvite(true)],
        where: (t) => t.id.equals(space),
      );
      await api.invite(signedIn(carol), space, 'dave', SharedSpaceRole.viewer);
      expect((await rolesIn(space))['dave'], SharedSpaceRole.viewer);
    });

    test('the Owner changes roles and removes members; their own and the '
        "Owner's role pass only by handing on", () async {
      final space = await shared();
      final carolsId = await memberId(space, 'carol');
      final bobsId = await memberId(space, 'bob');
      final alicesId = await memberId(space, 'alice');

      await api.setRole(
        signedIn(alice),
        space,
        carolsId,
        SharedSpaceRole.editor,
      );
      expect(engine.spaces[space]![carol], isTrue);
      await api.setRole(
        signedIn(alice),
        space,
        carolsId,
        SharedSpaceRole.viewer,
      );
      expect(engine.spaces[space]![carol], isFalse);

      await expectLater(
        api.setRole(signedIn(alice), space, bobsId, SharedSpaceRole.owner),
        refused(SharedSpaceRefusal.ownerRole),
      );
      await expectLater(
        api.setRole(signedIn(alice), space, alicesId, SharedSpaceRole.viewer),
        refused(SharedSpaceRefusal.self),
      );
      await expectLater(
        api.remove(signedIn(alice), space, alicesId),
        refused(SharedSpaceRefusal.self),
      );
      await expectLater(
        api.setRole(
          signedIn(alice),
          space,
          const Uuid().v7obj(),
          SharedSpaceRole.viewer,
        ),
        notFound,
      );

      await api.remove(signedIn(alice), space, bobsId);
      expect(engine.spaces[space]!.containsKey(bob), isFalse);
      expect(await rolesIn(space), {
        'alice': SharedSpaceRole.owner,
        'carol': SharedSpaceRole.viewer,
      });
      await expectLater(api.members(signedIn(bob), space), notFound);
    });

    test('a member of another space is never named in this one', () async {
      final space = await shared();
      final other = (await api.create(signedIn(bob), 'studyset')).id;
      final bobsThere = (await api.members(
        signedIn(bob),
        other,
      )).single.id;

      await expectLater(
        api.remove(signedIn(alice), space, bobsThere),
        notFound,
      );
      expect(engine.spaces[other], {bob: true});
    });

    test('handing on makes the member the Owner and the Owner an '
        'Editor', () async {
      final space = await shared();

      await api.handOn(signedIn(alice), space, await memberId(space, 'carol'));

      expect(await rolesIn(space), {
        'alice': SharedSpaceRole.editor,
        'bob': SharedSpaceRole.editor,
        'carol': SharedSpaceRole.owner,
      });
      expect(engine.spaces[space], {alice: true, bob: true, carol: true});
    });

    test('a member leaves; the Owner only naming who takes it on, and the '
        'last member deletes it instead (D11)', () async {
      final space = await shared();

      await api.leave(signedIn(carol), space);
      expect(engine.spaces[space]!.containsKey(carol), isFalse);
      await expectLater(api.members(signedIn(carol), space), notFound);

      await expectLater(
        api.leave(signedIn(alice), space),
        refused(SharedSpaceRefusal.nextOwnerNeeded),
      );
      await api.leave(
        signedIn(alice),
        space,
        nextOwner: await memberId(space, 'bob'),
      );
      expect(await rolesIn(space, bob), {'bob': SharedSpaceRole.owner});
      expect(engine.spaces[space], {bob: true});

      await expectLater(
        api.leave(signedIn(bob), space),
        refused(SharedSpaceRefusal.lastMember),
      );
    });

    test('the Owner deletes it, from the engine too', () async {
      final space = await shared();

      await api.delete(signedIn(alice), space);

      expect(engine.spaces.containsKey(space), isFalse);
      expect(await SharedSpaceMember.db.count(session), 0);
      await expectLater(api.members(signedIn(alice), space), notFound);
    });

    test('an Owner deleting their account hands the space to the Editor who '
        'joined first, else the Viewer; with nobody else it goes '
        '(D11)', () async {
      final space = await shared();
      final viewersOnly = (await api.create(signedIn(alice), 'studyset')).id;
      await api.invite(
        signedIn(alice),
        viewersOnly,
        'carol',
        SharedSpaceRole.viewer,
      );
      final alone = (await api.create(signedIn(alice), 'studyset')).id;
      final bobs = (await api.create(signedIn(bob), 'studyset')).id;
      await api.invite(signedIn(bob), bobs, 'alice', SharedSpaceRole.editor);
      await joins(carol);
      await joins(alice);
      final dave = const Uuid().v7obj();
      await saveProfile(session, dave, handle: 'dave', displayName: 'Dave');
      await api.invite(signedIn(alice), space, 'dave', SharedSpaceRole.viewer);

      await deletePerson(session, alice);

      expect(await rolesIn(space, bob), {
        'bob': SharedSpaceRole.owner,
        'carol': SharedSpaceRole.viewer,
        'dave': SharedSpaceRole.viewer,
      });
      expect(engine.spaces[space], {bob: true, carol: false});
      expect(await rolesIn(viewersOnly, carol), {
        'carol': SharedSpaceRole.owner,
      });
      expect(engine.spaces[viewersOnly], {carol: true});
      expect(engine.spaces.containsKey(alone), isFalse);
      expect(await SharedSpace.db.findById(session, alone), isNull);
      expect(await rolesIn(bobs, bob), {'bob': SharedSpaceRole.owner});
      expect(engine.spaces[bobs], {bob: true});
    });

    test('an invitation waiting for someone goes with them', () async {
      final space = await shared();
      final dave = const Uuid().v7obj();
      await saveProfile(session, dave, handle: 'dave', displayName: 'Dave');
      await api.invite(signedIn(alice), space, 'dave', SharedSpaceRole.viewer);
      expect(await SharedSpaceInvitation.db.count(session), 1);

      await deletePerson(session, dave);

      expect(await SharedSpaceInvitation.db.count(session), 0);
    });

    test("a host asks a person's spaces and each space's members, with "
        'their roles; nobody else is named', () async {
      final space = await shared();
      final bobs = (await api.create(signedIn(bob), 'studyset')).id;

      expect(await sharedSpacesOf(session, carol), {
        space: SharedSpaceRole.viewer,
      });
      expect(await sharedSpacesOf(session, bob), {
        space: SharedSpaceRole.editor,
        bobs: SharedSpaceRole.owner,
      });
      expect(await membersOfSpaces(session, {space, bobs}), {
        space: {
          alice: SharedSpaceRole.owner,
          bob: SharedSpaceRole.editor,
          carol: SharedSpaceRole.viewer,
        },
        bobs: {bob: SharedSpaceRole.owner},
      });
      expect(await membersOfSpaces(session, {const Uuid().v7obj()}), isEmpty);
      expect(await membersOfSpaces(session, {}), isEmpty);
    });
  });
}
