import 'dart:typed_data';

import 'package:halkyone_base_server/base.dart';
import 'package:serverpod/serverpod.dart';
import 'package:serverpod_auth_idp_server/core.dart';
import 'package:test/test.dart';

import '../support/fixtures.dart';
import '../support/password_device.dart';
import '../test_tools/serverpod_test_tools.dart';

/// The engine as a host hands it over; what it holds isn't looked at here.
final class _Engine implements SpaceGrants {
  @override
  Future<UuidValue> create(
    Session session, {
    required UuidValue owner,
    required Transaction transaction,
  }) async => const Uuid().v7obj();

  @override
  Future<void> grant(
    Session session,
    UuidValue space,
    UuidValue person, {
    required bool writes,
    required Transaction transaction,
  }) async {}

  @override
  Future<void> revoke(
    Session session,
    UuidValue space,
    UuidValue person, {
    required Transaction transaction,
  }) async {}

  @override
  Future<void> delete(
    Session session,
    UuidValue space, {
    required Transaction transaction,
  }) async {}
}

/// A shared space's keys, each sealed on a device to one member (ADR 0044,
/// D3), and the members' public keys a device pins (D18).
void main() {
  withServerpod('Shared spaces: keys', (sessionBuilder, endpoints) {
    late Session session;
    late UuidValue alice;
    late UuidValue bob;
    late UuidValue carol;
    late UuidValue space;
    late Map<UuidValue, PasswordDevice> devices;

    /// A person with an account here, a public profile of [handle] and,
    /// unless [keys] is false, keys of their own.
    Future<UuidValue> person(String handle, {bool keys = true}) async {
      final id = (await AuthServices.instance.authUsers.create(session)).id;
      await saveProfile(session, id, handle: handle);
      if (keys) {
        final device = devices[id] = await PasswordDevice.make(
          seed: handle.codeUnitAt(0),
        );
        await givePassword(session, id, device);
      }
      return id;
    }

    TestSessionBuilder signedIn(UuidValue person) => sessionBuilder.copyWith(
      authentication: AuthenticationOverride.authenticationInfo(person.uuid, {
        identified,
      }),
    );

    final api = endpoints.sharedSpaceKeys;
    final notFound = throwsA(isA<SharedSpaceNotFoundException>());

    /// A key "sealed" to [to]: what a device sends, which the instance never
    /// looks into.
    SharedSpaceSealedKey sealed(String keyId, UuidValue to, [int mark = 1]) =>
        SharedSpaceSealedKey(
          keyId: keyId,
          person: to,
          sealedKey: ByteData.sublistView(Uint8List.fromList([mark, 2, 3])),
        );

    setUp(() async {
      useBase(sessionBuilder, spaces: _Engine());
      session = sessionBuilder.build();
      devices = {};
      alice = await person('alice');
      bob = await person('bob');
      carol = await person('carol', keys: false);
      space = (await endpoints.sharedSpace.create(
        signedIn(alice),
        'studyset',
      )).id;
      await endpoints.sharedSpace.invite(
        signedIn(alice),
        space,
        'bob',
        SharedSpaceRole.editor,
      );
      await endpoints.sharedSpace.invite(
        signedIn(alice),
        space,
        'carol',
        SharedSpaceRole.viewer,
      );
      // Each joins (ADR 0049).
      for (final person in [bob, carol]) {
        for (final invitation in await endpoints.sharedSpace.invitations(
          signedIn(person),
        )) {
          await endpoints.sharedSpace.join(signedIn(person), invitation.id);
        }
      }
    });

    test('only signed-in people with an identity reach it', () async {
      await expectLater(
        api.mine(
          sessionBuilder.copyWith(
            authentication: AuthenticationOverride.unauthenticated(),
          ),
          space,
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
          space,
        ),
        throwsA(isA<ServerpodInsufficientAccessException>()),
      );
    });

    test("the members' public keys, by person, of those who have "
        'keys, each with their membership, as the members list names it '
        "(Myrmex's ADR 0052, D8)", () async {
      final keys = await api.memberKeys(signedIn(carol), space);
      final memberships = {
        for (final member in await endpoints.sharedSpace.members(
          signedIn(carol),
          space,
        ))
          member.handle: member.id,
      };

      expect(
        [for (final k in keys) (k.person, k.handle, k.member)],
        [
          (alice, 'alice', memberships['alice']),
          (bob, 'bob', memberships['bob']),
        ],
      );
      expect(
        Uint8List.sublistView(keys.first.encryption),
        devices[alice]!.encryptionPublicKey,
      );
      expect(
        Uint8List.sublistView(keys.first.signing),
        devices[alice]!.signingPublicKey,
      );
    });

    test('a key sealed to each member is theirs alone, naming who sealed it; '
        'the first one stays', () async {
      await api.seal(signedIn(alice), space, [
        sealed('k1', alice),
        sealed('k1', bob),
      ]);
      await api.seal(signedIn(bob), space, [sealed('k1', bob, 9)]);

      final bobs = await api.mine(signedIn(bob), space);
      expect([for (final k in bobs) (k.keyId, k.person)], [('k1', alice)]);
      expect(Uint8List.sublistView(bobs.single.sealedKey).first, 1);
      expect(await api.mine(signedIn(carol), space), isEmpty);
    });

    test(
      'those who write are told who lacks a key they hold, once that '
      'member has keys; a Viewer is told nothing and seals nothing',
      () async {
        await api.seal(signedIn(alice), space, [
          sealed('k1', alice),
          sealed('k1', bob),
        ]);
        expect(await api.keysNeeded(signedIn(alice), space), isEmpty);

        await givePassword(session, carol, await PasswordDevice.make(seed: 99));
        for (final writer in [alice, bob]) {
          expect(
            [
              for (final need in await api.keysNeeded(signedIn(writer), space))
                (need.keyId, need.person),
            ],
            [('k1', carol)],
          );
        }
        expect(await api.keysNeeded(signedIn(carol), space), isEmpty);
        await expectLater(
          api.seal(signedIn(carol), space, [sealed('k1', carol)]),
          throwsA(
            isA<SharedSpaceRefusedException>().having(
              (e) => e.reason,
              'reason',
              SharedSpaceRefusal.notAllowed,
            ),
          ),
        );

        await api.seal(signedIn(bob), space, [sealed('k1', carol)]);
        expect(await api.keysNeeded(signedIn(alice), space), isEmpty);
        expect((await api.mine(signedIn(carol), space)).single.person, bob);
      },
    );

    test('nothing is sealed to someone outside the space', () async {
      final dave = await person('dave');
      await expectLater(
        api.seal(signedIn(alice), space, [sealed('k1', dave)]),
        notFound,
      );
      expect(await SharedSpaceKey.db.count(session), 0);
    });

    test('someone invited is neither asked a key for nor sealed one until '
        'they join (ADR 0049, D1)', () async {
      await api.seal(signedIn(alice), space, [
        sealed('k1', alice),
        sealed('k1', bob),
      ]);
      final dave = await person('dave');
      await endpoints.sharedSpace.invite(
        signedIn(alice),
        space,
        'dave',
        SharedSpaceRole.editor,
      );

      expect(await api.keysNeeded(signedIn(alice), space), isEmpty);
      await expectLater(
        api.seal(signedIn(alice), space, [sealed('k1', dave)]),
        notFound,
      );
      await expectLater(api.mine(signedIn(dave), space), notFound);
      await expectLater(api.memberKeys(signedIn(dave), space), notFound);

      await endpoints.sharedSpace.join(
        signedIn(dave),
        (await endpoints.sharedSpace.invitations(signedIn(dave))).single.id,
      );
      expect(
        [
          for (final need in await api.keysNeeded(signedIn(alice), space))
            need.person,
        ],
        [dave],
      );
    });

    test("a space is unknown to whoever isn't in it, as one that doesn't "
        'exist', () async {
      final dave = await person('dave');
      for (final asked in [space, const Uuid().v7obj()]) {
        await expectLater(api.memberKeys(signedIn(dave), asked), notFound);
        await expectLater(api.keysNeeded(signedIn(dave), asked), notFound);
        await expectLater(api.mine(signedIn(dave), asked), notFound);
        await expectLater(
          api.seal(signedIn(dave), asked, [sealed('k1', dave)]),
          notFound,
        );
      }
    });

    test('the keys sealed to a member go with their membership', () async {
      await api.seal(signedIn(alice), space, [
        sealed('k1', alice),
        sealed('k1', bob),
      ]);
      final bobsMembership = (await endpoints.sharedSpace.members(
        signedIn(alice),
        space,
      )).singleWhere((member) => member.handle == 'bob').id;

      await endpoints.sharedSpace.remove(
        signedIn(alice),
        space,
        bobsMembership,
      );

      expect(
        [
          for (final key in await SharedSpaceKey.db.find(session))
            key.recipientId,
        ],
        [alice],
      );
    });

    /// The membership ID of [handle] in the space, as its Owner sees it.
    Future<UuidValue> membershipOf(String handle) async =>
        (await endpoints.sharedSpace.members(
          signedIn(alice),
          space,
        )).singleWhere((member) => member.handle == handle).id;

    test(
      'a space whose member went is due a new key, which its writers are '
      'told; the first key the space never had ends it (D22, D33, D34)',
      () async {
        await api.seal(signedIn(alice), space, [
          sealed('k1', alice),
          sealed('k1', bob),
        ]);
        expect(await api.rollDue(signedIn(alice), space), isFalse);

        await endpoints.sharedSpace.remove(
          signedIn(alice),
          space,
          await membershipOf('carol'),
        );
        expect(await api.rollDue(signedIn(alice), space), isTrue);
        expect(await api.rollDue(signedIn(bob), space), isTrue);

        // A key the space has already, sealed to someone else, ends nothing.
        await api.seal(signedIn(bob), space, [sealed('k1', bob)]);
        expect(await api.rollDue(signedIn(alice), space), isTrue);

        await api.seal(signedIn(bob), space, [
          sealed('k2', alice),
          sealed('k2', bob),
        ]);
        expect(await api.rollDue(signedIn(alice), space), isFalse);
        expect(await api.rollDue(signedIn(bob), space), isFalse);
      },
    );

    test('a member leaving makes it due; a new role does not', () async {
      await endpoints.sharedSpace.setRole(
        signedIn(alice),
        space,
        await membershipOf('bob'),
        SharedSpaceRole.viewer,
      );
      expect(await api.rollDue(signedIn(alice), space), isFalse);

      await endpoints.sharedSpace.leave(signedIn(carol), space);
      expect(await api.rollDue(signedIn(alice), space), isTrue);
    });

    test('a Viewer, who seals no key, is never told to roll one', () async {
      await endpoints.sharedSpace.remove(
        signedIn(alice),
        space,
        await membershipOf('bob'),
      );
      expect(await api.rollDue(signedIn(alice), space), isTrue);
      expect(await api.rollDue(signedIn(carol), space), isFalse);
    });

    test('whoever is outside the space learns nothing of it', () async {
      final mallory = await person('mallory');
      await expectLater(api.rollDue(signedIn(mallory), space), notFound);
      await endpoints.sharedSpace.remove(
        signedIn(alice),
        space,
        await membershipOf('bob'),
      );
      await expectLater(api.rollDue(signedIn(bob), space), notFound);
    });
  });
}
