import 'dart:typed_data';

import 'package:clock/clock.dart';
import 'package:halkyone_base_server/base.dart';
import 'package:serverpod/serverpod.dart';
import 'package:serverpod_auth_idp_server/core.dart';
import 'package:test/test.dart';

import '../support/fixtures.dart';
import '../support/mailbox.dart';
import '../support/password_device.dart';
import '../support/password_support.dart';
import '../test_tools/serverpod_test_tools.dart';

/// The ways into an account that has no working password yet (ADR 0017,
/// step 3): signing up with a code by mail, and a setup never finished
/// signing in with the password and a code by mail.
void main() {
  withServerpod(
    'Ways in without a working password',
    // Rate limits, codes and taken challenges write in transactions of their
    // own: these tests delete what they make instead.
    rollbackDatabase: RollbackDatabase.disabled,
    (sessionBuilder, endpoints) {
      late Session session;
      late Serverpod pod;
      late Mailbox mailbox;
      late PasswordDevice device;
      late DateTime now;

      setUp(() async {
        useBase(sessionBuilder);
        session = sessionBuilder.build();
        pod = session.serverpod;
        await deleteAll(session);
        mailbox = Mailbox();
        EmailCodes.of(pod).mailer = mailbox;
        usePasswordKeys(pod, testPasswordKeys);
        now = DateTime.utc(2026, 10, 20, 12);
        device = await PasswordDevice.make();
      });
      tearDown(() async {
        EmailCodes.of(pod).mailer = null;
        usePasswordKeys(pod, null);
        await deleteAll(sessionBuilder.build());
      });

      Future<T> atNow<T>(Future<T> Function() body) =>
          withClock(Clock(() => now), body);

      TestSessionBuilder notSignedIn() => sessionBuilder.copyWith(
        authentication: AuthenticationOverride.unauthenticated(),
      );

      /// [person], signed in on a device whose session's ID is theirs.
      TestSessionBuilder as(UuidValue person) => sessionBuilder.copyWith(
        authentication: AuthenticationOverride.authenticationInfo(
          person.uuid,
          {identified},
          authId: person.uuid,
        ),
      );

      Future<({UuidValue request, String code})> mailedCode(
        String address, {
        EmailCodePurpose purpose = EmailCodePurpose.signUp,
      }) async {
        final request = await endpoints.emailCode.sendCode(
          notSignedIn(),
          address: address,
          language: 'en',
          purpose: purpose,
        );
        return (request: request, code: mailbox.codeFor(address));
      }

      /// Signs up with [address], a code mailed there and [handle] (the
      /// address's part before the @ unless given).
      Future<AuthSuccess> signUp(
        String address, {
        PasswordDevice? with_,
        String? handle,
      }) => atNow(() async {
        final code = await mailedCode(address);
        return await endpoints.passwordSignIn.signUp(
          notSignedIn(),
          request: code.request,
          code: code.code,
          setup: (with_ ?? device).setup(),
          handle: handle ?? address.split('@').first,
        );
      });

      /// Signs in as a device would, both steps, with a code by mail where
      /// [mailedTo] names its address.
      Future<PasswordSignedIn> signIn({
        String address = 'anna@example.org',
        String? totpCode,
        String? mailedTo,
        String? wrongMailedCode,
        BigInt? privateValue,
      }) => atNow(() async {
        final mailed = mailedTo == null
            ? null
            : await mailedCode(
                mailedTo,
                purpose: EmailCodePurpose.finishSetup,
              );
        final challenge = await endpoints.passwordSignIn.begin(
          notSignedIn(),
          address: address,
        );
        final answer = device.answer(challenge, privateValue: privateValue);
        return await endpoints.passwordSignIn.complete(
          notSignedIn(),
          challenge: challenge.challenge,
          clientValue: answer.clientValue,
          clientProof: answer.clientProof,
          totpCode: totpCode,
          request: mailed?.request,
          code: wrongMailedCode ?? mailed?.code,
          instanceUrl: testInstanceUrl,
          address: address,
          language: 'en',
        );
      });

      Future<int> countOf(UuidValue person) => AccountPassword.db.count(
        session,
        where: (t) => t.authUserId.equals(person),
      );

      group('signing up with a code by mail', () {
        test('makes an address nobody has a new identified account with the '
            'password, signed in, its authenticator next', () async {
          final signedUp = await signUp('anna@example.org');
          final anna = signedUp.authUserId;

          expect(signedUp.scopeNames, contains(identified.name));
          expect(
            (await AuthUser.db.findById(session, anna))!.scopeNames,
            contains(identified.name),
          );
          expect(
            (await EmailIdentity.db.findFirstRow(
              session,
              where: (t) => t.authUserId.equals(anna),
            ))!.addressHash,
            addressHash(pod, 'anna@example.org'),
          );
          expect(await countOf(anna), 1);
          final ways = await endpoints.account.signInWays(as(anna));
          expect(ways.email, isTrue);
          expect(ways.password, isTrue);
          expect(ways.authenticator, isFalse);
          expect(ways.passwordOnly, isFalse);

          // The session it gave sets up the authenticator.
          final enrolment = await endpoints.authenticator.enrol(
            as(anna),
            name: 'Phone',
            label: 'anna@example.org',
          );
          final codes = await atNow(
            () async => await endpoints.authenticator.confirm(
              as(anna),
              authenticator: enrolment.authenticator,
              code: codeOf(enrolment, at: now),
              // The first takes the password too (the fourth reading).
              proof: device.ownerProof(
                await endpoints.password.beginChange(as(anna)),
                purpose: PasswordProofPurpose.firstAuthenticator,
                digest: authenticatorDigest(enrolment.authenticator),
              ),
            ),
          );
          expect(codes, hasLength(10));
        });

        test('gives an account with the address and no password (codes by '
            'mail before) the password, keeping its ID', () async {
          final ben = await newPersonWithAddress(session, 'ben@example.org');

          final signedUp = await signUp('ben@example.org');

          expect(signedUp.authUserId, ben);
          expect(await countOf(ben), 1);
          expect(
            (await AuthUser.db.findById(session, ben))!.scopeNames,
            contains(identified.name),
          );
          expect(await AuthUser.db.count(session), 1);
        });

        test('is refused for an address whose account has a password, '
            'finished or not, keeping it as it was', () async {
          final anna = (await signUp('anna@example.org')).authUserId;
          final before = (await AccountPassword.db.findFirstRow(
            session,
            where: (t) => t.authUserId.equals(anna),
          ))!;
          final other = await PasswordDevice.make(seed: 99);

          await expectLater(
            signUp('anna@example.org', with_: other, handle: 'anna_again'),
            refused(PasswordRefusal.passwordExists),
          );
          final after = (await AccountPassword.db.findFirstRow(
            session,
            where: (t) => t.authUserId.equals(anna),
          ))!;
          expect(
            Uint8List.sublistView(after.salt),
            Uint8List.sublistView(before.salt),
          );
          expect(await AuthUser.db.count(session), 1);
        });

        test('is refused for a wrong code, a setup out of range, and where '
            'the instance has no keys, making nobody', () async {
          final code = await mailedCode('anna@example.org');
          await expectLater(
            endpoints.passwordSignIn.signUp(
              notSignedIn(),
              request: code.request,
              code: 'WRONGCOD',
              setup: device.setup(),
              handle: 'anna',
            ),
            refusedAsEmail(EmailSignInRefusal.wrongCode),
          );
          final short = device.setup().copyWith(
            salt: ByteData(8),
          );
          await expectLater(
            endpoints.passwordSignIn.signUp(
              notSignedIn(),
              request: code.request,
              code: code.code,
              setup: short,
              handle: 'anna',
            ),
            refused(PasswordRefusal.invalidSetup),
          );
          usePasswordKeys(pod, null);
          await expectLater(
            endpoints.passwordSignIn.signUp(
              notSignedIn(),
              request: code.request,
              code: code.code,
              setup: device.setup(),
              handle: 'anna',
            ),
            refused(PasswordRefusal.unavailable),
          );
          expect(await AuthUser.db.count(session), 0);
          expect(await AccountPassword.db.count(session), 0);
        });
      });

      group('a handle at sign-up (ADR 0020, D26, D29)', () {
        Matcher refusedAsProfile(ProfileRefusal reason) => throwsA(
          isA<ProfileRefusedException>().having(
            (error) => error.reason,
            'reason',
            reason,
          ),
        );

        Future<PublicProfile?> profileOf(UuidValue person) =>
            PublicProfile.db.findFirstRow(
              session,
              where: (t) => t.authUserId.equals(person),
            );

        Future<ProfileRefusal?> check(UuidValue request, String handle) =>
            endpoints.passwordSignIn.checkHandle(
              notSignedIn(),
              request: request,
              handle: handle,
            );

        test('gives a new account the handle, its profile private until its '
            'person goes public', () async {
          final anna = (await signUp(
            'anna@example.org',
            handle: 'Anna_M',
          )).authUserId;

          final profile = (await profileOf(anna))!;
          expect(profile.handle, 'Anna_M');
          expect(profile.handleKey, 'anna_m');
          expect(profile.displayName, isEmpty);
          expect((await endpoints.account.signInWays(as(anna))).handle, isTrue);
          await expectLater(
            endpoints.profiles.byHandle(as(anna), 'anna_m'),
            throwsA(isA<ProfileNotFoundException>()),
          );
        });

        test('is checked for the code request while the code travels, as '
            'saving a profile checks it', () async {
          await signUp('anna@example.org', handle: 'anna');
          final ben = await mailedCode('ben@example.org');

          expect(await check(ben.request, 'ben'), isNull);
          expect(await check(ben.request, 'ANNA'), ProfileRefusal.handleTaken);
          expect(await check(ben.request, 'a-b'), ProfileRefusal.handleInvalid);
          expect(
            await check(ben.request, 'admin'),
            ProfileRefusal.handleReserved,
          );
          // Checking used nothing: the code still signs Ben up.
          await endpoints.passwordSignIn.signUp(
            notSignedIn(),
            request: ben.request,
            code: ben.code,
            setup: device.setup(),
            handle: 'ben',
          );
        });

        test('is checked for no request but one for a sign-up waiting: '
            'none unknown, used, past its time or for anything else, nor '
            'where the instance has no password sign-in', () async {
          final unknown = const Uuid().v7obj();
          final used = await mailedCode('anna@example.org');
          await endpoints.passwordSignIn.signUp(
            notSignedIn(),
            request: used.request,
            code: used.code,
            setup: device.setup(),
            handle: 'anna',
          );
          final other = await mailedCode(
            'ben@example.org',
            purpose: EmailCodePurpose.finishSetup,
          );
          for (final request in [unknown, used.request, other.request]) {
            await expectLater(
              check(request, 'carla'),
              refusedAsEmail(EmailSignInRefusal.codeExpired),
            );
          }
          final late_ = await atNow(() => mailedCode('carla@example.org'));
          now = now.add(emailCodeLifetime + const Duration(seconds: 1));
          await expectLater(
            atNow(() => check(late_.request, 'carla')),
            refusedAsEmail(EmailSignInRefusal.codeExpired),
          );
          final waiting = await mailedCode('dora@example.org');
          usePasswordKeys(pod, null);
          await expectLater(
            check(waiting.request, 'dora'),
            refused(PasswordRefusal.unavailable),
          );
        });

        test('answers at most 30 an hour for a request, signing up '
            'counted with them', () async {
          final code = await mailedCode('anna@example.org');
          for (var i = 0; i < 29; i++) {
            await check(code.request, 'anna$i');
          }
          await check(code.request, 'anna');

          await expectLater(
            check(code.request, 'anna'),
            refusedAsProfile(ProfileRefusal.tooManyHandleChecks),
          );
          await expectLater(
            endpoints.passwordSignIn.signUp(
              notSignedIn(),
              request: code.request,
              code: code.code,
              setup: device.setup(),
              handle: 'anna',
            ),
            refusedAsProfile(ProfileRefusal.tooManyHandleChecks),
          );
          expect(await AuthUser.db.count(session), 0);
          // Another request asks on.
          final ben = await mailedCode('ben@example.org');
          expect(await check(ben.request, 'ben'), isNull);
        });

        test('refused as saving a profile refuses it, makes nobody and leaves '
            'the code unused', () async {
          await signUp('anna@example.org', handle: 'anna');
          final ben = await mailedCode('ben@example.org');
          for (final (handle, reason) in [
            ('Anna', ProfileRefusal.handleTaken),
            ('b e n', ProfileRefusal.handleInvalid),
            ('', ProfileRefusal.handleInvalid),
            ('admin', ProfileRefusal.handleReserved),
          ]) {
            await expectLater(
              endpoints.passwordSignIn.signUp(
                notSignedIn(),
                request: ben.request,
                code: ben.code,
                setup: device.setup(),
                handle: handle,
              ),
              refusedAsProfile(reason),
              reason: handle,
            );
          }
          expect(await AuthUser.db.count(session), 1);
          expect(await EmailIdentity.db.count(session), 1);

          final signedUp = await endpoints.passwordSignIn.signUp(
            notSignedIn(),
            request: ben.request,
            code: ben.code,
            setup: device.setup(),
            handle: 'ben',
          );
          expect((await profileOf(signedUp.authUserId))!.handle, 'ben');
        });

        test('gives an account with the address and no password its first '
            'handle, and leaves the handle of one that has one', () async {
          final ben = await newPersonWithAddress(session, 'ben@example.org');
          final carl = await newPersonWithAddress(
            session,
            'carl@example.org',
            handle: 'carl',
          );

          await signUp('ben@example.org', handle: 'ben');
          await signUp('carl@example.org', handle: 'carl_new');

          expect((await profileOf(ben))!.handle, 'ben');
          expect((await profileOf(carl))!.handle, 'carl');
          expect(await PublicProfile.db.count(session), 2);
        });
      });

      group('a setup never finished', () {
        late UuidValue anna;

        setUp(() async {
          anna = (await signUp('anna@example.org')).authUserId;
        });

        test('signs in with the password and a code mailed to its address, '
            'the authenticator still to set up', () async {
          await expectLater(
            signIn(),
            refused(PasswordRefusal.setupIncomplete),
          );

          final signedIn = await signIn(mailedTo: 'anna@example.org');

          expect(signedIn.authUserId, anna);
          expect(signedIn.needsAuthenticator, isTrue);
          expect(signedIn.scopeNames, contains(identified.name));
        });

        test('is refused alike for a wrong password, and for a code to '
            'another address; a wrong code as email refuses it', () async {
          await expectLater(
            signIn(
              mailedTo: 'anna@example.org',
              privateValue: BigInt.from(4242),
            ),
            refused(PasswordRefusal.wrongCredentials),
          );
          await expectLater(
            signIn(mailedTo: 'ben@example.org'),
            refused(PasswordRefusal.wrongCredentials),
          );
          await expectLater(
            signIn(mailedTo: 'anna@example.org', wrongMailedCode: 'WRONGCOD'),
            refusedAsEmail(EmailSignInRefusal.wrongCode),
          );
        });

        test('with an account reset waiting, still signs in with the '
            'password and a code, which calls the reset off', () async {
          final code = await mailedCode(
            'anna@example.org',
            purpose: EmailCodePurpose.accountReset,
          );
          await atNow(
            () => endpoints.accountRecovery.startAccountReset(
              notSignedIn(),
              address: 'anna@example.org',
              language: 'en',
              request: code.request,
              code: code.code,
            ),
          );
          expect(
            (await endpoints.account.signInWays(as(anna))).passwordOnly,
            isFalse,
          );

          final signedIn = await signIn(mailedTo: 'anna@example.org');

          expect(signedIn.needsAuthenticator, isTrue);
          expect(
            await AccountReset.db.count(
              session,
              where: (t) => t.authUserId.equals(anna),
            ),
            0,
          );
        });

        test('takes no code by mail in place of the second factor once an '
            'authenticator was confirmed, and leaves it unused', () async {
          final enrolment = await endpoints.authenticator.enrol(
            as(anna),
            name: 'Phone',
            label: 'anna@example.org',
          );
          await atNow(
            () async => await endpoints.authenticator.confirm(
              as(anna),
              authenticator: enrolment.authenticator,
              code: codeOf(enrolment, at: now),
              // The first takes the password too (the fourth reading).
              proof: device.ownerProof(
                await endpoints.password.beginChange(as(anna)),
                purpose: PasswordProofPurpose.firstAuthenticator,
                digest: authenticatorDigest(enrolment.authenticator),
              ),
            ),
          );
          now = now.add(totpPeriod);

          await expectLater(
            signIn(mailedTo: 'anna@example.org'),
            refused(PasswordRefusal.wrongCredentials),
          );
          // The code mailed is still valid for what it was asked for.
          expect(await EmailCodeRequest.db.count(session), 1);
        });
      });
    },
  );
}
