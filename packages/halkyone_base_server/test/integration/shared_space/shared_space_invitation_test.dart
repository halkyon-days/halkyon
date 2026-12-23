import 'package:clock/clock.dart';
import 'package:halkyone_base_server/base.dart';
import 'package:serverpod/serverpod.dart';
import 'package:serverpod_auth_idp_server/core.dart';
import 'package:test/test.dart';

import '../support/fixtures.dart';
import '../support/mailbox.dart';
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

/// Joining a shared space otherwise than by handle (ADR 0044, D37 to D40):
/// an invitation mailed to an address, which only whoever proves it takes,
/// the space's own link, and what is new to whom; every rule refused too.
void main() {
  withServerpod('Invitations by mail and by link', (sessionBuilder, endpoints) {
    late Session session;
    late Serverpod pod;
    late _Engine engine;
    late Mailbox mailbox;
    late UuidValue alice;
    late UuidValue bob;
    late UuidValue carol;
    late UuidValue dave;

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
      pod = session.serverpod;
      mailbox = Mailbox();
      EmailCodes.of(pod).mailer = mailbox;
      alice = await person('alice');
      bob = await person('bob');
      carol = await person('carol');
      dave = await person('dave');
    });
    tearDown(() => EmailCodes.of(pod).mailer = null);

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
    Matcher refusedAsEmail(EmailSignInRefusal reason) => throwsA(
      isA<EmailSignInRefusedException>().having(
        (e) => e.reason,
        'reason',
        reason,
      ),
    );
    final notFound = throwsA(isA<SharedSpaceNotFoundException>());

    /// A space of Alice's with Bob an Editor and Carol a Viewer, each having
    /// joined (ADR 0049).
    Future<UuidValue> shared() async {
      final space = (await api.create(signedIn(alice), 'studyset')).id;
      await api.invite(signedIn(alice), space, 'bob', SharedSpaceRole.editor);
      await api.invite(signedIn(alice), space, 'carol', SharedSpaceRole.viewer);
      for (final person in [bob, carol]) {
        for (final invitation in await api.invitations(signedIn(person))) {
          await api.join(signedIn(person), invitation.id);
        }
      }
      return space;
    }

    /// The token of the link mailed last.
    String mailedToken() => mailbox.invitations.last.link.pathSegments.last;

    /// A code mailed to [address] to join, and its request.
    Future<({UuidValue request, String code})> joinCode(
      UuidValue person,
      String address,
    ) async {
      final request = await endpoints.emailCode.sendCode(
        signedIn(person),
        address: address,
        language: 'en',
        purpose: EmailCodePurpose.joinSpace,
      );
      return (request: request, code: mailbox.codeFor(address));
    }

    test('an invitation mails a link naming who invites, and the instance '
        'keeps only the address hashed', () async {
      final space = await shared();
      final invited = await api.inviteByEmail(
        signedIn(alice),
        space,
        ' Dana@Example.org ',
        SharedSpaceRole.editor,
        'de',
      );

      final mail = mailbox.invitations.single;
      expect(mail.to, 'dana@example.org');
      expect(mail.inviter, 'alice (@alice)');
      expect(mail.app, testAppName);
      expect(mail.language, 'de');
      expect(mail.link.path, startsWith('/join/'));
      expect(invited.byEmail, isTrue);
      expect(invited.handle, isNull);
      expect(invited.invited, isTrue);

      final row = (await SharedSpaceEmailInvitation.db.find(session)).single;
      expect(row.addressHash, isNot(contains('example')));
      expect(row.tokenHash, isNot(mailedToken()));
      expect(
        (await api.members(signedIn(carol), space)).where((m) => m.byEmail),
        [
          isA<SharedSpaceMemberInfo>()
              .having((m) => m.role, 'role', SharedSpaceRole.editor)
              .having((m) => m.displayName, 'name', ''),
        ],
      );
    });

    test('only who may invite by handle invites by mail, never as the Owner, '
        'and only with a handle to sign it', () async {
      final space = await shared();
      Future<void> invite(UuidValue who, [SharedSpaceRole? role]) =>
          api.inviteByEmail(
            signedIn(who),
            space,
            'dana@example.org',
            role ?? SharedSpaceRole.viewer,
            'en',
          );

      await expectLater(invite(bob), refused(SharedSpaceRefusal.notAllowed));
      await expectLater(invite(dave), notFound);
      await expectLater(
        invite(alice, SharedSpaceRole.owner),
        refused(SharedSpaceRefusal.ownerRole),
      );
      final nameless = (await AuthServices.instance.authUsers.create(
        session,
      )).id;
      final theirs = (await api.create(signedIn(nameless), 'studyset')).id;
      await expectLater(
        api.inviteByEmail(
          signedIn(nameless),
          theirs,
          'dana@example.org',
          SharedSpaceRole.viewer,
          'en',
        ),
        refused(SharedSpaceRefusal.handleNeeded),
      );
      expect(mailbox.invitations, isEmpty);
      expect(await SharedSpaceEmailInvitation.db.count(session), 0);
    });

    test('whoever proves the address joins as invited, and the invitation '
        'goes', () async {
      final space = await shared();
      await api.inviteByEmail(
        signedIn(alice),
        space,
        'dana@example.org',
        SharedSpaceRole.editor,
        'en',
      );
      final token = mailedToken();

      final preview = await api.preview(signedIn(dave), token);
      expect(preview.byEmail, isTrue);
      expect(preview.kind, 'studyset');
      expect(preview.role, SharedSpaceRole.editor);
      expect(preview.inviterHandle, 'alice');
      expect(preview.lapsesAt, isNotNull);
      expect(preview.member, isFalse);

      final code = await joinCode(dave, 'dana@example.org');
      final joined = await api.acceptEmailInvitation(
        signedIn(dave),
        token,
        code.request,
        code.code,
      );
      expect(joined.id, space);
      expect(joined.role, SharedSpaceRole.editor);
      expect(engine.spaces[space]![dave], isTrue);
      expect(await SharedSpaceEmailInvitation.db.count(session), 0);
      await expectLater(api.preview(signedIn(dave), token), notFound);
      // They took it themselves: nothing new to them.
      expect(
        (await api.mine(signedIn(dave))).single.isNew,
        isFalse,
      );
    });

    test('a code proving another address, or asked for something else, '
        'admits nobody', () async {
      final space = await shared();
      await api.inviteByEmail(
        signedIn(alice),
        space,
        'dana@example.org',
        SharedSpaceRole.viewer,
        'en',
      );
      final token = mailedToken();

      final other = await joinCode(dave, 'dave@example.org');
      await expectLater(
        api.acceptEmailInvitation(
          signedIn(dave),
          token,
          other.request,
          other.code,
        ),
        refused(SharedSpaceRefusal.otherAddress),
      );
      final signUp = await endpoints.emailCode.sendCode(
        signedIn(dave),
        address: 'dana@example.org',
        language: 'en',
        purpose: EmailCodePurpose.signUp,
      );
      await expectLater(
        api.acceptEmailInvitation(
          signedIn(dave),
          token,
          signUp,
          mailbox.codeFor('dana@example.org'),
        ),
        refusedAsEmail(EmailSignInRefusal.codeExpired),
      );
      final right = await joinCode(dave, 'dana@example.org');
      await expectLater(
        api.acceptEmailInvitation(signedIn(dave), token, right.request, 'X'),
        refusedAsEmail(EmailSignInRefusal.wrongCode),
      );
      await expectLater(
        api.acceptEmailInvitation(
          signedIn(dave),
          'no such token',
          right.request,
          right.code,
        ),
        notFound,
      );
      expect(engine.spaces[space]!.containsKey(dave), isFalse);
      expect(await SharedSpaceEmailInvitation.db.count(session), 1);
    });

    test('an invitation lapses after 14 days, and is forgotten', () async {
      final space = await shared();
      final mailedAt = DateTime.utc(2026, 11, 1, 12);
      await withClock(
        Clock.fixed(mailedAt),
        () => api.inviteByEmail(
          signedIn(alice),
          space,
          'dana@example.org',
          SharedSpaceRole.viewer,
          'en',
        ),
      );
      final token = mailedToken();
      final code = await joinCode(dave, 'dana@example.org');
      final lapsed = mailedAt.add(const Duration(days: 14, minutes: 1));

      await withClock(Clock.fixed(lapsed), () async {
        await expectLater(api.preview(signedIn(dave), token), notFound);
        await expectLater(
          api.acceptEmailInvitation(
            signedIn(dave),
            token,
            code.request,
            code.code,
          ),
          notFound,
        );
        expect(
          (await api.members(signedIn(alice), space)).where((m) => m.byEmail),
          isEmpty,
        );
      });
      expect(
        await forgetLapsedSpaceInvitations(
          session,
          now: mailedAt.add(const Duration(days: 13)),
        ),
        0,
      );
      expect(await forgetLapsedSpaceInvitations(session, now: lapsed), 1);
    });

    test('inviting the address again ends the link mailed before; the Owner '
        'changes its role or takes it back', () async {
      final space = await shared();
      Future<SharedSpaceMemberInfo> invite() => api.inviteByEmail(
        signedIn(alice),
        space,
        'dana@example.org',
        SharedSpaceRole.viewer,
        'en',
      );
      await invite();
      final first = mailedToken();
      final again = await invite();
      await expectLater(api.preview(signedIn(dave), first), notFound);
      expect(await SharedSpaceEmailInvitation.db.count(session), 1);

      await expectLater(
        api.setRole(signedIn(bob), space, again.id, SharedSpaceRole.editor),
        refused(SharedSpaceRefusal.notAllowed),
      );
      await api.setRole(
        signedIn(alice),
        space,
        again.id,
        SharedSpaceRole.editor,
      );
      expect(
        (await api.preview(signedIn(dave), mailedToken())).role,
        SharedSpaceRole.editor,
      );
      await expectLater(
        api.remove(signedIn(bob), space, again.id),
        refused(SharedSpaceRefusal.notAllowed),
      );
      await api.remove(signedIn(alice), space, again.id);
      await expectLater(api.preview(signedIn(dave), mailedToken()), notFound);
    });

    test('only the Owner switches the link; who may invite reads it', () async {
      final space = await shared();
      await expectLater(
        api.setJoinLink(signedIn(bob), space, true),
        refused(SharedSpaceRefusal.notAllowed),
      );
      await expectLater(api.setJoinLink(signedIn(dave), space, true), notFound);
      expect(await api.joinLink(signedIn(alice), space), isNull);

      final link = (await api.setJoinLink(signedIn(alice), space, true))!;
      expect(Uri.parse(link).path, startsWith('/join/'));
      expect(await api.joinLink(signedIn(alice), space), link);
      await expectLater(
        api.joinLink(signedIn(carol), space),
        refused(SharedSpaceRefusal.notAllowed),
      );
      await expectLater(api.joinLink(signedIn(dave), space), notFound);
    });

    test('a link admits whoever opens it as a Viewer while it is on; switched '
        'off, it never comes back', () async {
      final space = await shared();
      final token = Uri.parse(
        (await api.setJoinLink(signedIn(alice), space, true))!,
      ).pathSegments.last;

      final preview = await api.preview(signedIn(dave), token);
      expect(preview.byEmail, isFalse);
      expect(preview.role, SharedSpaceRole.viewer);
      expect(preview.inviterHandle, 'alice');
      expect(preview.lapsesAt, isNull);
      expect((await api.preview(signedIn(bob), token)).member, isTrue);

      final joined = await api.joinByLink(signedIn(dave), token);
      expect(joined.role, SharedSpaceRole.viewer);
      expect(engine.spaces[space]![dave], isFalse);
      // A member keeps their role.
      expect(
        (await api.joinByLink(signedIn(bob), token)).role,
        SharedSpaceRole.editor,
      );

      await api.setJoinLink(signedIn(alice), space, false);
      await api.leave(signedIn(dave), space);
      await expectLater(api.joinByLink(signedIn(dave), token), notFound);
      await expectLater(api.preview(signedIn(dave), token), notFound);
      await api.setJoinLink(signedIn(alice), space, true);
      await expectLater(api.joinByLink(signedIn(dave), token), notFound);
    });

    test("a link's page says who invites and how to go on, and only that "
        "a link that holds no more doesn't", () async {
      final space = await shared();
      await api.inviteByEmail(
        signedIn(alice),
        space,
        'dana@example.org',
        SharedSpaceRole.editor,
        'en',
      );
      final mailed = await joinPage(
        session,
        mailedToken(),
        acceptLanguage: 'de-DE,de;q=0.9,en;q=0.8',
      );
      expect(mailed.status, 200);
      expect(mailed.html, contains('alice (@alice) möchte in $testAppName'));
      expect(mailed.html, contains('Die Einladung gilt bis'));
      expect(mailed.html, contains('noindex'));

      final link = Uri.parse(
        (await api.setJoinLink(signedIn(alice), space, true))!,
      ).pathSegments.last;
      final linked = await joinPage(session, link);
      expect(linked.status, 200);
      expect(linked.html, contains('alice (@alice) wants to share'));
      expect(linked.html, contains('you see what is shared'));
      expect(linked.html, isNot(contains('The invitation holds')));
      // The project every app is part of (Halkyon Days' ADR 0045, D1).
      expect(
        linked.html,
        contains('<p class="project">Part of Halkyon Days</p>'),
      );

      await api.setJoinLink(signedIn(alice), space, false);
      for (final token in [link, 'no such token']) {
        final over = await joinPage(session, token);
        expect(over.status, 404);
        expect(over.html, contains('This invitation is over'));
      }
    });

    test("a link's page offers the instance's web app, where it serves one, "
        'and only while the link holds', () async {
      final space = await shared();
      final token = Uri.parse(
        (await api.setJoinLink(signedIn(alice), space, true))!,
      ).pathSegments.last;
      const webApp = 'https://app.example.org';

      final offered = await joinPage(session, token, webApp: webApp);
      // The token in the fragment, which the browser never sends anywhere.
      expect(
        offered.html,
        contains(
          '<a href="$webApp/#/join/${Uri.encodeComponent(token)}">'
          'Open $testAppName in the browser</a>',
        ),
      );
      final german = await joinPage(
        session,
        token,
        webApp: webApp,
        acceptLanguage: 'de',
      );
      expect(german.html, contains('$testAppName im Browser öffnen</a>'));

      // No web app, no link.
      expect((await joinPage(session, token)).html, isNot(contains('<a ')));

      await api.setJoinLink(signedIn(alice), space, false);
      final over = await joinPage(session, token, webApp: webApp);
      expect(over.status, 404);
      expect(over.html, isNot(contains(webApp)));
    });

    test('a space shared with someone is new to them until they have seen '
        'it, with who shared it', () async {
      final space = await shared();
      expect((await api.mine(signedIn(alice))).single.isNew, isFalse);

      final bobs = (await api.mine(signedIn(bob))).single;
      expect(bobs.isNew, isTrue);
      expect(bobs.sharedBy, 'alice');

      // Seen by someone else, or by nobody in it, changes nothing for Bob.
      await api.markSeen(signedIn(carol), space);
      await api.markSeen(signedIn(dave), space);
      expect((await api.mine(signedIn(bob))).single.isNew, isTrue);

      await api.markSeen(signedIn(bob), space);
      final seen = (await api.mine(signedIn(bob))).single;
      expect(seen.isNew, isFalse);
      expect(seen.sharedBy, isNull);
    });
  });
}
