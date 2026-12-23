import 'package:halkyone_base_server/base.dart';
import 'package:serverpod/serverpod.dart';
import 'package:serverpod_auth_idp_server/core.dart';
import 'package:test/test.dart';

import '../support/fixtures.dart';
import '../test_tools/serverpod_test_tools.dart';

/// Pages by their address, in place of the web; a link without one can't
/// be had.
final class _Web implements LinkFetcher {
  final pages = <String, String>{};

  @override
  Future<FetchedPage?> fetch(Uri link) async => switch (pages['$link']) {
    final html? => (url: link, html: html),
    null => null,
  };
}

void main() {
  withServerpod(
    'Verified profile links',
    // Checks are counted by Serverpod's rate limiter, in transactions of
    // their own, which the test's rollback can't wrap.
    rollbackDatabase: RollbackDatabase.disabled,
    (sessionBuilder, endpoints) {
      late Session session;
      late _Web web;

      TestSessionBuilder identifiedPerson() => sessionBuilder.copyWith(
        authentication: AuthenticationOverride.authenticationInfo(
          const Uuid().v7(),
          {identified},
        ),
      );
      final alice = identifiedPerson();
      final bob = identifiedPerson();

      setUp(() {
        useBase(
          sessionBuilder,
          profilePageNote: (
            english: 'On Halkyon Test, a test app:',
            german: 'Auf Halkyon Test, einer Test-App:',
            link: Uri.parse('https://halkyon.example/test'),
          ),
        );
        session = sessionBuilder.build();
        web = _Web();
        LinkChecks.of(session.serverpod).fetcher = web;
      });
      tearDown(() async {
        await PublicProfile.db.deleteWhere(session, where: (t) => t.id > 0);
        await RateLimitedRequestAttempt.db.deleteWhere(
          session,
          where: (t) => t.id.notEquals(null),
        );
      });

      /// A page linking back to [handle]'s profile page with `rel="me"`.
      String linkingBack(String handle) =>
          '<a rel="me" href="${profilePageUrl(session.serverpod, handle)}">'
          'My profile</a>';

      Future<Profile> save(
        TestSessionBuilder person,
        String handle,
        List<String> links,
      ) => endpoints.profile.save(person, handle, 'Alice', '', links);

      Matcher refused(ProfileRefusal reason) => throwsA(
        isA<ProfileRefusedException>().having(
          (error) => error.reason,
          'reason',
          reason,
        ),
      );

      test('checking is refused when not signed in, and to an anonymous '
          'person, who has no profile', () async {
        await expectLater(
          endpoints.profile.checkLinks(
            sessionBuilder.copyWith(
              authentication: AuthenticationOverride.unauthenticated(),
            ),
          ),
          throwsA(isA<ServerpodUnauthenticatedException>()),
        );
        await expectLater(
          endpoints.profile.checkLinks(
            sessionBuilder.copyWith(
              authentication: AuthenticationOverride.authenticationInfo(
                const Uuid().v7(),
                {},
              ),
            ),
          ),
          throwsA(isA<ServerpodInsufficientAccessException>()),
        );
      });

      test('checking marks the links whose pages link back to the profile '
          "page, which others see too, beside the page's address", () async {
        await save(alice, 'Alice', [
          'https://alice.example/',
          'https://social.example/@alice',
          'https://elsewhere.example/',
        ]);
        web.pages['https://alice.example/'] = linkingBack('alice');
        web.pages['https://social.example/@alice'] =
            '<a href="${profilePageUrl(session.serverpod, 'Alice')}">me</a>';

        final checked = await endpoints.profile.checkLinks(alice);

        expect(checked.verifiedLinks, ['https://alice.example/']);
        expect(
          checked.pageUrl,
          '${profilePageUrl(session.serverpod, 'Alice')}',
        );
        expect(checked.pageUrl, endsWith('/@Alice'));
        expect(
          (await endpoints.profiles.byHandle(bob, 'alice')).verifiedLinks,
          ['https://alice.example/'],
        );
      });

      test('saving keeps the checks of the links left as they were, and drops '
          'those of links changed or removed; a new handle drops them all, as '
          'the page moved', () async {
        await save(alice, 'alice', [
          'https://alice.example/',
          'https://blog.example/',
        ]);
        web.pages['https://alice.example/'] = linkingBack('alice');
        web.pages['https://blog.example/'] = linkingBack('alice');
        await endpoints.profile.checkLinks(alice);

        final saved = await save(alice, 'alice', [
          'https://alice.example/',
          'https://blog.example/new',
        ]);
        expect(saved.verifiedLinks, ['https://alice.example/']);

        final renamed = await save(alice, 'alice2', [
          'https://alice.example/',
        ]);
        expect(renamed.verifiedLinks, isEmpty);
      });

      test('an eleventh check within the hour is refused', () async {
        await save(alice, 'alice', ['https://alice.example/']);
        for (var i = 0; i < 10; i++) {
          await endpoints.profile.checkLinks(alice);
        }

        await expectLater(
          endpoints.profile.checkLinks(alice),
          refused(ProfileRefusal.tooManyLinkChecks),
        );
      });

      group('the profile page', () {
        test("shows the profile in the visitor's language, its links marked "
            'rel="me", what anybody wrote escaped', () async {
          await endpoints.profile.save(
            alice,
            'alice',
            '<script>Alice</script>',
            'Learns Japanese & German.\nLikes tea.',
            ['https://alice.example/', 'https://blog.example/?a=1&b=2'],
          );
          web.pages['https://alice.example/'] = linkingBack('alice');
          await endpoints.profile.checkLinks(alice);

          final page = await profilePage(
            session,
            '@ALICE',
            host: profilePageUrl(session.serverpod, 'alice').host,
            acceptLanguage: 'de-CH,de;q=0.9,en;q=0.5',
          );

          expect(page.status, 200);
          expect(page.html, contains('<html lang="de">'));
          expect(page.html, contains('&lt;script&gt;Alice&lt;/script&gt;'));
          expect(page.html, isNot(contains('<script>')));
          expect(page.html, contains('Learns Japanese &amp; German.<br>'));
          expect(
            page.html,
            contains('<link rel="me" href="https://alice.example/">'),
          );
          expect(
            page.html,
            contains(
              '<a rel="me noopener" href="https://blog.example/?a=1&amp;b=2">',
            ),
          );
          expect(page.html, contains('geprüft'));
          expect(page.html, contains('alice@'));
          // The host's note at its foot, in the page's language.
          expect(
            page.html,
            contains(
              '<p class="app">Auf Halkyon Test, einer Test-App: '
              '<a href="https://halkyon.example/test">halkyon.example/test</a>'
              '</p>',
            ),
          );
          // The project every app is part of (Halkyon Days' ADR 0045, D1).
          expect(
            page.html,
            contains('<p class="project">Teil von Halkyon Days</p>'),
          );
        });

        test('says nothing of the app where the host has no note', () async {
          useBase(sessionBuilder);
          await save(alice, 'alice', const []);

          final page = await profilePage(
            session,
            '@alice',
            host: profilePageUrl(session.serverpod, 'alice').host,
          );

          expect(page.status, 200);
          expect(page.html, isNot(contains('class="app"')));
        });

        test('is not found until its person goes public (D5)', () async {
          useBase(sessionBuilder);
          await endpoints.profile.save(alice, 'alice', '', '', const []);
          final host = profilePageUrl(session.serverpod, 'alice').host;

          expect(
            (await profilePage(session, '@alice', host: host)).status,
            404,
          );

          await save(alice, 'alice', const []);
          expect(
            (await profilePage(session, '@alice', host: host)).status,
            200,
          );
        });

        test(
          'is not found for a handle nobody has, or anything else',
          () async {
            for (final segment in ['@nobody', 'alice', '@', '@a/b']) {
              final page = await profilePage(
                session,
                segment,
                host: profilePageUrl(session.serverpod, 'x').host,
              );
              expect(page.status, 404, reason: segment);
            }
          },
        );

        test(
          'asked for on another host, sends the visitor to its own address',
          () async {
            await save(alice, 'alice', const []);

            final page = await profilePage(
              session,
              '@alice',
              host: 'elsewhere.example',
            );

            expect(page.status, 308);
            expect(
              page.location,
              '${profilePageUrl(session.serverpod, 'alice')}',
            );
          },
        );
      });
    },
  );
}
