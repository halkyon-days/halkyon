import 'dart:typed_data';

import 'package:clock/clock.dart';
import 'package:halkyone_base_server/base.dart';
import 'package:halkyone_base_server/src/password/passwords.dart'
    show beginKeyProof, beginPasswordSignIn;
import 'package:halkyone_base_server/src/password/second_factor_waits.dart'
    show codeWait;
import 'package:halkyone_base_server/src/srp/srp_math.dart';
import 'package:serverpod/serverpod.dart';
import 'package:serverpod_auth_idp_server/core.dart';
import 'package:test/test.dart';

import '../support/curve25519.dart';
import '../support/fixtures.dart';
import '../support/mailbox.dart';
import '../support/password_device.dart';
import '../support/password_support.dart';
import '../test_tools/serverpod_test_tools.dart';

void main() {
  withServerpod(
    'A password and an authenticator',
    // Rate limits and taken challenges write in transactions of their own,
    // which the test's rollback can't wrap: these tests delete what they
    // make instead.
    rollbackDatabase: RollbackDatabase.disabled,
    (sessionBuilder, endpoints) {
      late Session session;
      late Serverpod pod;
      late Mailbox mailbox;
      late PasswordDevice device;

      /// The tests' time, moved on by hand.
      late DateTime now;

      /// Signs in with a code mailed to anna@example.org, as accounts did
      /// before passwords (ADR 0017), on her phone.
      late UuidValue anna;
      late UuidValue annasPhone;

      setUp(() async {
        useBase(sessionBuilder);
        session = sessionBuilder.build();
        pod = session.serverpod;
        await deleteAll(session);
        mailbox = Mailbox();
        EmailCodes.of(pod).mailer = mailbox;
        usePasswordKeys(pod, testPasswordKeys);
        now = DateTime.utc(2026, 10, 20, 12);
        anna = await newPersonWithAddress(
          session,
          'anna@example.org',
          handle: 'anna',
        );
        annasPhone = await signInNewDevice(
          session,
          anna,
          scopes: {identified},
        );
        device = await PasswordDevice.make();
      });
      tearDown(() async {
        EmailCodes.of(pod).mailer = null;
        usePasswordKeys(pod, null);
        await deleteAll(sessionBuilder.build());
      });

      /// [body] at the tests' time.
      Future<T> atNow<T>(Future<T> Function() body) =>
          withClock(Clock(() => now), body);

      /// The next TOTP step: a code of the last is used.
      void nextStep() => now = now.add(totpPeriod);

      TestSessionBuilder asAnna() => sessionBuilder.copyWith(
        authentication: AuthenticationOverride.authenticationInfo(
          anna.uuid,
          {},
          authId: annasPhone.uuid,
        ),
      );
      TestSessionBuilder notSignedIn() => sessionBuilder.copyWith(
        authentication: AuthenticationOverride.unauthenticated(),
      );

      /// Anna's proof from her phone (`OwnerProof`): her password (or
      /// [privateValue]'s) for a change's challenge, made for [purpose]
      /// with the [digest] of what it sets, and [totpCode] or
      /// [recoveryCode].
      Future<OwnerProof> ownerProof({
        required PasswordProofPurpose purpose,
        List<int> digest = const [],
        String? totpCode,
        String? recoveryCode,
        BigInt? privateValue,
      }) => atNow(
        () async => device.ownerProof(
          await endpoints.password.beginChange(asAnna()),
          purpose: purpose,
          digest: digest,
          totpCode: totpCode,
          recoveryCode: recoveryCode,
          privateValue: privateValue,
        ),
      );

      /// Anna's password alone, from [from] (her phone unless given), for a
      /// change's challenge, made for confirming [authenticator] as her
      /// first: what her first authenticator takes (the fourth reading).
      Future<OwnerProof> passwordAlone(
        UuidValue authenticator, {
        TestSessionBuilder? from,
        PasswordDevice? with_,
      }) => atNow(
        () async => (with_ ?? device).ownerProof(
          await endpoints.password.beginChange(from ?? asAnna()),
          purpose: PasswordProofPurpose.firstAuthenticator,
          digest: authenticatorDigest(authenticator),
        ),
      );

      /// A code mailed to [address], as the device asks for it: the request
      /// and the code.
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

      /// Anna's password, anna@example.org proved hers by a code mailed
      /// there (the fourth reading: a session alone sets none).
      Future<void> annaSetsPassword({PasswordDevice? with_}) async {
        final code = await mailedCode(
          'anna@example.org',
          purpose: EmailCodePurpose.firstPassword,
        );
        await endpoints.password.set(
          asAnna(),
          setup: (with_ ?? device).setup(),
          request: code.request,
          code: code.code,
        );
      }

      /// A code mailed to Anna's own address, for a password set while
      /// signed in (the fourth reading: a session alone sets none).
      Future<({UuidValue request, String code})> ownAddressCode() => mailedCode(
        'anna@example.org',
        purpose: EmailCodePurpose.firstPassword,
      );

      /// Anna's password set anew from her phone (until an authenticator is
      /// confirmed), with a code to her own address.
      Future<void> annaSetsAgain(PasswordDevice with_) async {
        final code = await ownAddressCode();
        await endpoints.password.set(
          asAnna(),
          setup: with_.setup(),
          request: code.request,
          code: code.code,
        );
      }

      /// Anna's password and a confirmed authenticator: its enrolment, and
      /// the recovery codes it brought.
      Future<({AuthenticatorEnrolment enrolment, List<String> recoveryCodes})>
      annaComplete() => atNow(() async {
        await annaSetsPassword();
        final enrolment = await endpoints.authenticator.enrol(
          asAnna(),
          name: 'Phone',
          label: 'anna@example.org',
        );
        final codes = await endpoints.authenticator.confirm(
          asAnna(),
          authenticator: enrolment.authenticator,
          code: codeOf(enrolment),
          proof: await passwordAlone(enrolment.authenticator),
        );
        nextStep();
        return (enrolment: enrolment, recoveryCodes: codes);
      });

      /// Signs in as a device would, at the tests' time: both steps.
      Future<PasswordSignedIn> signIn({
        String address = 'anna@example.org',
        String? totpCode,
        String? recoveryCode,
        BigInt? privateValue,
        PasswordDevice? with_,
      }) => atNow(() async {
        final challenge = await endpoints.passwordSignIn.begin(
          notSignedIn(),
          address: address,
        );
        final answer = (with_ ?? device).answer(
          challenge,
          privateValue: privateValue,
        );
        return await endpoints.passwordSignIn.complete(
          notSignedIn(),
          challenge: challenge.challenge,
          clientValue: answer.clientValue,
          clientProof: answer.clientProof,
          totpCode: totpCode,
          recoveryCode: recoveryCode,
          instanceUrl: testInstanceUrl,
          address: address,
          language: 'en',
        );
      });

      Future<Set<String>> scopesOf(UuidValue person) async =>
          (await AuthUser.db.findById(session, person))!.scopeNames;

      group('setting a password', () {
        test('gives someone whose address is theirs a password, keeping '
            'their ID, sessions and data', () async {
          await annaSetsPassword();

          expect(await scopesOf(anna), contains(identified.name));
          expect(
            await ServerSideSession.db.findById(session, annasPhone),
            isNotNull,
          );
          expect(
            (await EmailIdentity.db.findFirstRow(
              session,
              where: (t) => t.authUserId.equals(anna),
            ))!.addressHash,
            addressHash(pod, 'anna@example.org'),
          );
          final kept = (await AccountPassword.db.findFirstRow(
            session,
            where: (t) => t.authUserId.equals(anna),
          ))!;
          expect(
            Uint8List.sublistView(kept.verifier),
            Uint8List.sublistView(device.verifier),
          );
          final ways = await endpoints.account.signInWays(asAnna());
          expect(ways.password, isTrue);
          expect(ways.authenticator, isFalse);
        });

        test('takes, from someone whose address is theirs, a code mailed to '
            'that address for it', () async {
          await annaSetsPassword();
          await AccountPassword.db.deleteWhere(
            session,
            where: (t) => t.authUserId.equals(anna),
          );

          await annaSetsAgain(device);

          expect(
            await AccountPassword.db.count(
              session,
              where: (t) => t.authUserId.equals(anna),
            ),
            1,
          );
          expect(mailbox.codes.last.purpose, EmailCodePurpose.firstPassword);
        });

        test('is refused to a session alone where the account has an '
            'address, and for a code asked for anything else or another '
            'address (the fourth reading)', () async {
          // An account with an address and no password, as codes by mail
          // left them: whoever took its session sets nothing.
          await annaSetsPassword();
          await AccountPassword.db.deleteWhere(
            session,
            where: (t) => t.authUserId.equals(anna),
          );
          final thief = await PasswordDevice.make(seed: 99);

          await expectLater(
            endpoints.password.set(asAnna(), setup: thief.setup()),
            refused(PasswordRefusal.wrongCredentials),
          );
          final signUp = await mailedCode('anna@example.org');
          await expectLater(
            endpoints.password.set(
              asAnna(),
              setup: thief.setup(),
              request: signUp.request,
              code: signUp.code,
            ),
            refusedAsEmail(EmailSignInRefusal.codeExpired),
          );
          final theirs = await mailedCode(
            'thief@example.org',
            purpose: EmailCodePurpose.firstPassword,
          );
          await expectLater(
            endpoints.password.set(
              asAnna(),
              setup: thief.setup(),
              request: theirs.request,
              code: theirs.code,
            ),
            refusedAsEmail(EmailSignInRefusal.otherAddressLinked),
          );
          expect(await AccountPassword.db.count(session), 0);
          expect(
            (await EmailIdentity.db.findFirstRow(
              session,
              where: (t) => t.authUserId.equals(anna),
            ))!.addressHash,
            addressHash(pod, 'anna@example.org'),
          );
        });

        test('is refused to an anonymous account left from before '
            '(ADR 0020, D25): a code to any address sets nothing, and stays '
            'unused', () async {
          final ben = await newAnonymousPerson(session);
          final bensPhone = await signInNewDevice(session, ben);
          final code = await mailedCode('ben@example.org');

          await expectLater(
            endpoints.password.set(
              sessionBuilder.copyWith(
                authentication: AuthenticationOverride.authenticationInfo(
                  ben.uuid,
                  {},
                  authId: bensPhone.uuid,
                ),
              ),
              setup: device.setup(),
              request: code.request,
              code: code.code,
            ),
            refused(PasswordRefusal.wrongCredentials),
          );
          expect(
            await EmailIdentity.db.count(
              session,
              where: (t) => t.authUserId.equals(ben),
            ),
            0,
          );
          expect(await AccountPassword.db.count(session), 0);
          expect(await scopesOf(ben), isNot(contains(identified.name)));
          // The code still signs up whoever asked for it.
          final signedUp = await endpoints.passwordSignIn.signUp(
            notSignedIn(),
            request: code.request,
            code: code.code,
            setup: device.setup(),
            handle: 'ben',
          );
          expect(signedUp.authUserId, isNot(ben));
        });

        group('for an account without a handle (ADR 0020, D28)', () {
          late UuidValue ben;
          late UuidValue bensPhone;

          setUp(() async {
            ben = await newPersonWithAddress(session, 'ben@example.org');
            bensPhone = await signInNewDevice(
              session,
              ben,
              scopes: {identified},
            );
          });

          TestSessionBuilder asBen() => sessionBuilder.copyWith(
            authentication: AuthenticationOverride.authenticationInfo(
              ben.uuid,
              {identified},
              authId: bensPhone.uuid,
            ),
          );

          Future<({UuidValue request, String code})> bensCode() => mailedCode(
            'ben@example.org',
            purpose: EmailCodePurpose.firstPassword,
          );

          Matcher refusedAsProfile(ProfileRefusal reason) => throwsA(
            isA<ProfileRefusedException>().having(
              (error) => error.reason,
              'reason',
              reason,
            ),
          );

          test('gives it the handle with its first password, its profile '
              'private', () async {
            expect(
              (await endpoints.account.signInWays(asBen())).handle,
              isFalse,
            );
            final code = await bensCode();

            await endpoints.password.set(
              asBen(),
              setup: device.setup(),
              request: code.request,
              code: code.code,
              handle: 'Ben',
            );

            final profile = (await PublicProfile.db.findFirstRow(
              session,
              where: (t) => t.authUserId.equals(ben),
            ))!;
            expect(profile.handle, 'Ben');
            expect(profile.displayName, isEmpty);
            expect(
              (await endpoints.account.signInWays(asBen())).handle,
              isTrue,
            );
          });

          test('is refused without a handle, and for one refused as saving a '
              'profile refuses it, before the code is used', () async {
            final code = await bensCode();
            Future<void> set(String? handle) => endpoints.password.set(
              asBen(),
              setup: device.setup(),
              request: code.request,
              code: code.code,
              handle: handle,
            );

            for (final (handle, reason) in [
              (null, ProfileRefusal.handleInvalid),
              ('ANNA', ProfileRefusal.handleTaken),
              ('b-e-n', ProfileRefusal.handleInvalid),
              ('admin', ProfileRefusal.handleReserved),
            ]) {
              await expectLater(
                set(handle),
                refusedAsProfile(reason),
                reason: '$handle',
              );
            }
            expect(await AccountPassword.db.count(session), 0);
            expect(await PublicProfile.db.count(session), 1);

            await set('ben');
            expect(
              await AccountPassword.db.count(
                session,
                where: (t) => t.authUserId.equals(ben),
              ),
              1,
            );
          });

          test('is refused a handle for an account that has one, before the '
              'code is used', () async {
            final code = await ownAddressCode();

            await expectLater(
              endpoints.password.set(
                asAnna(),
                setup: device.setup(),
                request: code.request,
                code: code.code,
                handle: 'anna_two',
              ),
              refusedAsProfile(ProfileRefusal.handleInvalid),
            );
            await endpoints.password.set(
              asAnna(),
              setup: device.setup(),
              request: code.request,
              code: code.code,
            );
            expect(
              (await PublicProfile.db.findFirstRow(
                session,
                where: (t) => t.authUserId.equals(anna),
              ))!.handle,
              'anna',
            );
          });
        });

        test('is refused to someone with only a GitHub ID left from before, '
            'even signed in with GitHub just now: GitHub signs nobody in '
            'any more, so it proves nothing (ADR 0020, D36)', () async {
          await EmailIdentity.db.deleteWhere(
            session,
            where: (t) => t.authUserId.equals(anna),
          );
          await GitHubAccount.db.insertRow(
            session,
            GitHubAccount(userIdentifier: '1001', authUserId: anna),
          );
          final code = await mailedCode('anna.new@example.org');
          final justNow = await atNow(
            () => signInNewDevice(session, anna, method: 'github'),
          );

          await expectLater(
            atNow(
              () => endpoints.password.set(
                sessionBuilder.copyWith(
                  authentication: AuthenticationOverride.authenticationInfo(
                    anna.uuid,
                    {identified},
                    authId: justNow.uuid,
                  ),
                ),
                setup: device.setup(),
                request: code.request,
                code: code.code,
              ),
            ),
            refused(PasswordRefusal.wrongCredentials),
          );
          expect(await AccountPassword.db.count(session), 0);
          expect(
            await EmailIdentity.db.count(
              session,
              where: (t) => t.authUserId.equals(anna),
            ),
            0,
          );
        });

        test('is refused to someone without a way in: a session alone and '
            'a code to any address set nothing', () async {
          // Anna, identified, without an address or any other way in: a
          // session of hers, stolen, outlived it.
          await EmailIdentity.db.deleteWhere(
            session,
            where: (t) => t.authUserId.equals(anna),
          );
          final thief = await PasswordDevice.make(seed: 99);
          final code = await mailedCode('thief@example.org');
          await expectLater(
            endpoints.password.set(
              asAnna(),
              setup: thief.setup(),
              request: code.request,
              code: code.code,
            ),
            refused(PasswordRefusal.wrongCredentials),
          );
          expect(
            await EmailIdentity.db.count(
              session,
              where: (t) => t.authUserId.equals(anna),
            ),
            0,
          );
          expect(
            await AccountPassword.db.count(
              session,
              where: (t) => t.authUserId.equals(anna),
            ),
            0,
          );
        });

        test('is refused for a wrong code, keeping nothing', () async {
          final code = await ownAddressCode();

          await expectLater(
            endpoints.password.set(
              asAnna(),
              setup: device.setup(),
              request: code.request,
              code: 'AAAA-AAAA',
            ),
            refusedAsEmail(EmailSignInRefusal.wrongCode),
          );
          expect(await AccountPassword.db.count(session), 0);
          expect(await EmailIdentity.db.count(session), 1);
        });

        test('is refused for a setup out of range, part by part', () async {
          final setup = device.setup();
          ByteData bytes(int length, [int value = 1]) => ByteData.sublistView(
            Uint8List(length)..fillRange(0, length, value),
          );
          final n = passwordGroup.n;
          ByteData number(BigInt value) =>
              ByteData.sublistView(padded(value, passwordGroup.length));
          final wrong = <String, PasswordSetup>{
            'a short salt': setup.copyWith(salt: bytes(15)),
            'another algorithm': setup.copyWith(
              costs: newPasswordCosts.copyWith(algorithm: 'argon2i13'),
            ),
            'fewer passes': setup.copyWith(
              costs: newPasswordCosts.copyWith(opsLimit: 2),
            ),
            'less memory': setup.copyWith(
              costs: newPasswordCosts.copyWith(memLimit: 32 * 1024 * 1024),
            ),
            'too much memory': setup.copyWith(
              costs: newPasswordCosts.copyWith(
                memLimit: 2 * 1024 * 1024 * 1024,
              ),
            ),
            'a verifier of 0': setup.copyWith(verifier: number(BigInt.zero)),
            'a verifier of 1': setup.copyWith(verifier: number(BigInt.one)),
            'a verifier of N': setup.copyWith(verifier: number(n)),
            'a verifier of N + 1': setup.copyWith(
              verifier: ByteData.sublistView(padded(n + BigInt.one, 385)),
            ),
            'a verifier not padded': setup.copyWith(
              verifier: ByteData.sublistView(bytesOf(BigInt.two)),
            ),
            'a short encryption key': setup.copyWith(
              encryptionPublicKey: bytes(31),
            ),
            'a long signing key': setup.copyWith(signingPublicKey: bytes(33)),
            'a short nonce': setup.copyWith(
              passwordKeys: setup.passwordKeys.copyWith(nonce: bytes(23)),
            ),
            'short wrapped keys': setup.copyWith(
              recoveryKeys: setup.recoveryKeys.copyWith(
                cipherText: bytes(wrappedKeysLength - 1),
              ),
            ),
          };
          final code = await ownAddressCode();
          for (final MapEntry(key: what, value: setup) in wrong.entries) {
            await expectLater(
              endpoints.password.set(
                asAnna(),
                setup: setup,
                request: code.request,
                code: code.code,
              ),
              refused(PasswordRefusal.invalidSetup),
              reason: what,
            );
          }
          expect(await AccountPassword.db.count(session), 0);
          // Refused before the code was used: it still serves.
          await endpoints.password.set(
            asAnna(),
            setup: setup,
            request: code.request,
            code: code.code,
          );
          expect(await AccountPassword.db.count(session), 1);
        });

        test('replaced before an authenticator is confirmed, ends every '
            "other session of the account (the full reading's L4)", () async {
          await annaSetsPassword();
          final annasLaptop = await signInNewDevice(session, anna);
          final code = await ownAddressCode();
          final other = await PasswordDevice.make(seed: 23);
          await endpoints.password.set(
            asAnna(),
            setup: other.setup(),
            request: code.request,
            code: code.code,
          );
          final sessions = {
            for (final row in await ServerSideSession.db.find(
              session,
              where: (t) => t.authUserId.equals(anna),
            ))
              row.id,
          };
          expect(sessions, contains(annasPhone));
          expect(sessions, isNot(contains(annasLaptop)));
        });

        test('replaces the password until an authenticator is confirmed, '
            'then is refused', () async {
          await annaSetsPassword();
          final other = await PasswordDevice.make(seed: 99);
          await annaSetsAgain(other);
          expect(
            Uint8List.sublistView(
              (await AccountPassword.db.findFirstRow(
                session,
                where: (t) => t.authUserId.equals(anna),
              ))!.verifier,
            ),
            Uint8List.sublistView(other.verifier),
          );
          await atNow(() async {
            final enrolment = await endpoints.authenticator.enrol(
              asAnna(),
              name: 'Phone',
              label: 'anna@example.org',
            );
            await endpoints.authenticator.confirm(
              asAnna(),
              authenticator: enrolment.authenticator,
              code: codeOf(enrolment),
              proof: await passwordAlone(
                enrolment.authenticator,
                with_: other,
              ),
            );
          });

          await expectLater(
            annaSetsAgain(device),
            refused(PasswordRefusal.passwordExists),
          );
        });

        test('is refused where the instance has no keys for it', () async {
          usePasswordKeys(pod, null);

          await expectLater(
            endpoints.password.set(asAnna(), setup: device.setup()),
            refused(PasswordRefusal.unavailable),
          );
          expect(
            (await endpoints.instance.basics(notSignedIn())).passwordSignIn,
            isFalse,
          );
        });
      });

      group('signing in', () {
        test('with the password and a code gives a session, the proof M2 '
            'and the keys as they were set', () async {
          final complete = await annaComplete();
          final challenge = await atNow(
            () => endpoints.passwordSignIn.begin(
              notSignedIn(),
              address: ' Anna@Example.org ',
            ),
          );
          final answer = device.answer(challenge);

          final signedIn = await atNow(
            () => endpoints.passwordSignIn.complete(
              notSignedIn(),
              challenge: challenge.challenge,
              clientValue: answer.clientValue,
              clientProof: answer.clientProof,
              totpCode: codeOf(complete.enrolment, at: now),
              instanceUrl: testInstanceUrl,
              address: 'anna@example.org',
              language: 'en',
            ),
          );

          expect(answer.verifiesServer(signedIn.serverProof), isTrue);
          expect(signedIn.authUserId, anna);
          expect(signedIn.needsAuthenticator, isFalse);
          expect(signedIn.scopeNames, contains(identified.name));
          expect(
            Uint8List.sublistView(signedIn.signingPublicKey),
            device.signingPublicKey,
          );
          expect(
            signedIn.passwordKeys.toJson(),
            device.passwordKeys.toJson(),
          );
          expect(
            (await ServerSideSession.db.find(
              session,
              where: (t) => t.authUserId.equals(anna),
            )).map((row) => row.method),
            contains(passwordMethod),
          );
        });

        test('is refused alike for a wrong password, an unknown address, an '
            'account without a password, and a wrong, used or missing '
            'code', () async {
          final complete = await annaComplete();
          final ben = (await AuthServices.instance.authUsers.create(
            session,
            scopes: {identified},
          )).id;
          await EmailIdentity.db.insertRow(
            session,
            EmailIdentity(
              authUserId: ben,
              addressHash: addressHash(pod, 'ben@example.org'),
              createdAt: clock.now(),
            ),
          );
          final code = codeOf(complete.enrolment, at: now);

          await expectLater(
            signIn(totpCode: code, privateValue: BigInt.from(12345)),
            refused(PasswordRefusal.wrongCredentials),
          );
          await expectLater(
            signIn(address: 'nobody@example.org', totpCode: code),
            refused(PasswordRefusal.wrongCredentials),
          );
          await expectLater(
            signIn(address: 'ben@example.org', totpCode: code),
            refused(PasswordRefusal.wrongCredentials),
          );
          await expectLater(
            signIn(address: 'not an address', totpCode: code),
            refused(PasswordRefusal.wrongCredentials),
          );
          await expectLater(
            signIn(totpCode: '000000'),
            refused(PasswordRefusal.wrongCredentials),
          );
          await expectLater(
            signIn(totpCode: 'abc'),
            refused(PasswordRefusal.wrongCredentials),
          );
          await expectLater(
            signIn(),
            refused(PasswordRefusal.wrongCredentials),
          );
          await signIn(totpCode: code);
          await expectLater(
            signIn(totpCode: code),
            refused(PasswordRefusal.wrongCredentials),
          );
          expect(
            await ServerSideSession.db.count(
              session,
              where: (t) => t.method.equals(passwordMethod),
            ),
            1,
          );
        });

        test('answers an address nobody has as an account: the same salt '
            "each time, current costs, a B of N's length", () async {
          await annaComplete();
          Future<PasswordChallenge> begin(String address) => atNow(
            () => endpoints.passwordSignIn.begin(
              notSignedIn(),
              address: address,
            ),
          );

          final account = await begin('anna@example.org');
          final nobody = await begin('nobody@example.org');
          final again = await begin('nobody@example.org');
          final someoneElse = await begin('else@example.org');

          for (final answer in [account, nobody]) {
            expect(answer.salt.lengthInBytes, 16);
            expect(answer.costs.toJson(), newPasswordCosts.toJson());
            expect(answer.serverValue.lengthInBytes, passwordGroup.length);
          }
          expect(
            Uint8List.sublistView(nobody.salt),
            Uint8List.sublistView(again.salt),
          );
          expect(
            Uint8List.sublistView(nobody.salt),
            isNot(Uint8List.sublistView(someoneElse.salt)),
          );
          expect(
            Uint8List.sublistView(nobody.serverValue),
            isNot(Uint8List.sublistView(again.serverValue)),
          );
          expect(
            Uint8List.sublistView(account.salt),
            device.salt,
          );
        });

        test('takes each challenge once, for two minutes', () async {
          final complete = await annaComplete();
          final challenge = await atNow(
            () => endpoints.passwordSignIn.begin(
              notSignedIn(),
              address: 'anna@example.org',
            ),
          );
          final answer = device.answer(challenge);
          Future<PasswordSignedIn> complete_() => atNow(
            () => endpoints.passwordSignIn.complete(
              notSignedIn(),
              challenge: challenge.challenge,
              clientValue: answer.clientValue,
              clientProof: answer.clientProof,
              totpCode: codeOf(complete.enrolment, at: now),
              instanceUrl: testInstanceUrl,
              address: 'anna@example.org',
              language: 'en',
            ),
          );

          await complete_();
          nextStep();
          await expectLater(
            complete_(),
            refused(PasswordRefusal.challengeExpired),
          );

          final late_ = await atNow(
            () => endpoints.passwordSignIn.begin(
              notSignedIn(),
              address: 'anna@example.org',
            ),
          );
          now = now.add(signInChallengeLifetime + const Duration(seconds: 1));
          final lateAnswer = device.answer(late_);
          await expectLater(
            atNow(
              () => endpoints.passwordSignIn.complete(
                notSignedIn(),
                challenge: late_.challenge,
                clientValue: lateAnswer.clientValue,
                clientProof: lateAnswer.clientProof,
                totpCode: codeOf(complete.enrolment, at: now),
                instanceUrl: testInstanceUrl,
                address: 'anna@example.org',
                language: 'en',
              ),
            ),
            refused(PasswordRefusal.challengeExpired),
          );
          await expectLater(
            atNow(
              () => endpoints.passwordSignIn.complete(
                notSignedIn(),
                challenge: const Uuid().v7obj(),
                clientValue: lateAnswer.clientValue,
                clientProof: lateAnswer.clientProof,
                instanceUrl: testInstanceUrl,
                address: 'anna@example.org',
                language: 'en',
              ),
            ),
            refused(PasswordRefusal.challengeExpired),
          );
        });

        test('refuses an A that would sign anyone in', () async {
          final complete = await annaComplete();
          for (final value in [BigInt.zero, passwordGroup.n]) {
            final challenge = await atNow(
              () => endpoints.passwordSignIn.begin(
                notSignedIn(),
                address: 'anna@example.org',
              ),
            );
            await expectLater(
              atNow(
                () => endpoints.passwordSignIn.complete(
                  notSignedIn(),
                  challenge: challenge.challenge,
                  clientValue: ByteData.sublistView(
                    padded(value, passwordGroup.length),
                  ),
                  clientProof: ByteData(32),
                  totpCode: codeOf(complete.enrolment, at: now),
                  instanceUrl: testInstanceUrl,
                  address: 'anna@example.org',
                  language: 'en',
                ),
              ),
              refused(PasswordRefusal.wrongCredentials),
            );
          }
        });

        test('refuses a proof made for another instance (another host, '
            'port, path or scheme), as an instance the device was lured into '
            'adding would relay it, alike; and tells a device naming another '
            'that the instance has another address', () async {
          final complete = await annaComplete();

          // The device proved its password to another instance, which
          // passes A and M1 on as they are: on another host, or beside this
          // one on the same host.
          for (final other in [
            'https://learn.evil.example/',
            'http://localhost:8081/',
            'http://localhost:8080/evil/',
            'https://localhost:8080/',
          ]) {
            await expectLater(
              atNow(() async {
                final challenge = await endpoints.passwordSignIn.begin(
                  notSignedIn(),
                  address: 'anna@example.org',
                );
                final answer = device.answer(challenge, instanceUrl: other);
                return await endpoints.passwordSignIn.complete(
                  notSignedIn(),
                  challenge: challenge.challenge,
                  clientValue: answer.clientValue,
                  clientProof: answer.clientProof,
                  totpCode: codeOf(complete.enrolment, at: now),
                  instanceUrl: testInstanceUrl,
                  address: 'anna@example.org',
                  language: 'en',
                );
              }),
              refused(PasswordRefusal.wrongCredentials),
              reason: other,
            );
          }
          await expectLater(
            atNow(() async {
              final challenge = await endpoints.passwordSignIn.begin(
                notSignedIn(),
                address: 'anna@example.org',
              );
              final answer = device.answer(
                challenge,
                instanceUrl: 'https://learn.evil.example/',
              );
              return await endpoints.passwordSignIn.complete(
                notSignedIn(),
                challenge: challenge.challenge,
                clientValue: answer.clientValue,
                clientProof: answer.clientProof,
                totpCode: codeOf(complete.enrolment, at: now),
                instanceUrl: 'https://learn.evil.example/',
                address: 'anna@example.org',
                language: 'en',
              );
            }),
            refused(PasswordRefusal.otherInstance),
          );
          expect(
            await ServerSideSession.db.count(
              session,
              where: (t) => t.authUserId.equals(anna),
            ),
            1,
          );
        });

        test('says setup is incomplete only to the right password', () async {
          await annaSetsPassword();

          await expectLater(
            signIn(privateValue: BigInt.from(12345)),
            refused(PasswordRefusal.wrongCredentials),
          );
          await expectLater(
            signIn(),
            refused(PasswordRefusal.setupIncomplete),
          );
        });

        test('counts sign-ins begun per address and network, 10 an hour, '
            'and per network, 30; another network signs the address in all '
            'the same, an unknown address counted as any', () async {
          Future<void> begin(String address, String network) => atNow(
            () => beginPasswordSignIn(
              session,
              address: address,
              network: network,
            ),
          );
          for (final address in ['anna@example.org', 'nobody@example.org']) {
            for (var i = 0; i < 10; i++) {
              await begin(address, '203.0.113.1');
            }
            await expectLater(
              begin(address, '203.0.113.1'),
              refused(PasswordRefusal.tooManyAttempts),
            );
            // Whoever filled the first network's count holds no other back.
            await begin(address, '198.51.100.7');
          }
          for (var i = 0; i < 30; i++) {
            await begin('third$i@example.org', '192.0.2.9');
          }
          await expectLater(
            begin('fresh@example.org', '192.0.2.9'),
            refused(PasswordRefusal.tooManyAttempts),
          );
          now = now.add(const Duration(hours: 1, seconds: 1));
          await begin('anna@example.org', '203.0.113.1');
        });

        test('counts failed proofs per address from every network: past 30 '
            'an hour, no sign-in begins for it anywhere, an address nobody '
            'has alike', () async {
          final complete = await annaComplete();
          Future<void> failFrom(String address, String network) => atNow(
            () async {
              final challenge = await beginPasswordSignIn(
                session,
                address: address,
                network: network,
              );
              final answer = device.answer(
                challenge,
                privateValue: BigInt.from(4242),
              );
              await expectLater(
                endpoints.passwordSignIn.complete(
                  notSignedIn(),
                  challenge: challenge.challenge,
                  clientValue: answer.clientValue,
                  clientProof: answer.clientProof,
                  totpCode: '000000',
                  instanceUrl: testInstanceUrl,
                  address: address,
                  language: 'en',
                ),
                refused(PasswordRefusal.wrongCredentials),
              );
            },
          );
          for (final address in ['anna@example.org', 'nobody@example.org']) {
            for (var i = 0; i < 30; i++) {
              // Ten from each network, within its own count.
              await failFrom(address, '203.0.113.${i ~/ 10}');
            }
            await expectLater(
              atNow(
                () => beginPasswordSignIn(
                  session,
                  address: address,
                  network: '198.51.100.7',
                ),
              ),
              refused(PasswordRefusal.tooManyAttempts),
            );
          }
          // An hour on, the count is past: the owner signs in.
          now = now.add(const Duration(hours: 1, seconds: 1));
          await signIn(totpCode: codeOf(complete.enrolment, at: now));
        });

        group('codes refused in a row', () {
          /// A sign-in with Anna's password from [network] and [totpCode]
          /// (a wrong one by default), the address typed as a device sends
          /// it.
          Future<PasswordSignedIn> tryCode({
            String network = '203.0.113.1',
            String totpCode = '000000',
            String? recoveryCode,
          }) => atNow(() async {
            final challenge = await beginPasswordSignIn(
              session,
              address: 'anna@example.org',
              network: network,
            );
            final answer = device.answer(challenge);
            return await endpoints.passwordSignIn.complete(
              notSignedIn(),
              challenge: challenge.challenge,
              clientValue: answer.clientValue,
              clientProof: answer.clientProof,
              totpCode: recoveryCode == null ? totpCode : null,
              recoveryCode: recoveryCode,
              instanceUrl: testInstanceUrl,
              address: 'Anna@example.org',
              language: 'de',
            );
          });

          Future<void> refuseTen(String network) async {
            for (var i = 0; i < 10; i++) {
              await expectLater(
                tryCode(network: network),
                refused(PasswordRefusal.wrongCredentials),
              );
            }
          }

          Matcher waitsUntil(DateTime until) => throwsA(
            isA<PasswordRefusedException>()
                .having((e) => e.reason, 'reason', PasswordRefusal.codesWait)
                .having((e) => e.takesEffectAt, 'until', until),
          );

          test('wait an hour after ten, twice as long after ten more, the '
              'owner mailed at each; even the right code waits; '
              'a code accepted clears it all', () async {
            final complete = await annaComplete();

            await refuseTen('203.0.113.1');
            final firstUntil = now.add(const Duration(hours: 1));
            expect(mailbox.codesWait.single.to, 'anna@example.org');
            expect(mailbox.codesWait.single.language, 'de');
            expect(mailbox.codesWait.single.until, firstUntil);
            await expectLater(
              tryCode(
                network: '198.51.100.7',
                totpCode: codeOf(complete.enrolment, at: now),
              ),
              waitsUntil(firstUntil),
            );
            await expectLater(
              tryCode(
                network: '198.51.100.7',
                recoveryCode: complete.recoveryCodes.first,
              ),
              waitsUntil(firstUntil),
            );

            now = firstUntil.add(const Duration(seconds: 1));
            await refuseTen('192.0.2.9');
            await expectLater(
              tryCode(
                network: '198.51.100.8',
                totpCode: codeOf(complete.enrolment, at: now),
              ),
              waitsUntil(now.add(const Duration(hours: 2))),
            );
            // Every wait mails the owner.
            expect(mailbox.codesWait, hasLength(2));

            now = now.add(const Duration(hours: 2, seconds: 1));
            await tryCode(
              network: '198.51.100.9',
              totpCode: codeOf(complete.enrolment, at: now),
            );
            expect(await SecondFactorFailures.db.count(session), 0);
            // Cleared: the next wait is an hour again, and mailed again.
            nextStep();
            await refuseTen('203.0.113.2');
            expect(mailbox.codesWait, hasLength(3));
          });

          test('sent at once are counted before they are checked: ten '
              'checked, the rest wait', () async {
            await annaComplete();
            final challenges = [
              for (var network = 0; network < 3; network++)
                for (var i = 0; i < 10; i++)
                  await atNow(
                    () => beginPasswordSignIn(
                      session,
                      address: 'anna@example.org',
                      network: '203.0.113.$network',
                    ),
                  ),
            ];

            final reasons = await Future.wait([
              for (final (i, challenge) in challenges.indexed)
                atNow(() async {
                  final answer = device.answer(challenge);
                  try {
                    await endpoints.passwordSignIn.complete(
                      notSignedIn(),
                      challenge: challenge.challenge,
                      clientValue: answer.clientValue,
                      clientProof: answer.clientProof,
                      totpCode: '${100000 + i}',
                      instanceUrl: testInstanceUrl,
                      address: 'anna@example.org',
                      language: 'en',
                    );
                    return null;
                  } on PasswordRefusedException catch (refusal) {
                    return refusal.reason;
                  }
                }),
            ]);

            expect(
              reasons.where((r) => r == PasswordRefusal.wrongCredentials),
              hasLength(10),
            );
            expect(
              reasons.where((r) => r == PasswordRefusal.codesWait),
              hasLength(20),
            );
            final row = await SecondFactorFailures.db.findFirstRow(session);
            expect(row?.failures, 10);
            expect(row?.waits, 1);
          });

          test('take the address the sign-in began with, and refuse '
              'without it before the code is checked: whoever guesses '
              'decides no mail away', () async {
            final complete = await annaComplete();
            for (final address in ['ben@example.org', 'not an address']) {
              await expectLater(
                atNow(() async {
                  final challenge = await beginPasswordSignIn(
                    session,
                    address: 'anna@example.org',
                    network: '203.0.113.1',
                  );
                  final answer = device.answer(challenge);
                  return await endpoints.passwordSignIn.complete(
                    notSignedIn(),
                    challenge: challenge.challenge,
                    clientValue: answer.clientValue,
                    clientProof: answer.clientProof,
                    totpCode: codeOf(complete.enrolment, at: now),
                    instanceUrl: testInstanceUrl,
                    address: address,
                    language: 'en',
                  );
                }),
                refused(PasswordRefusal.wrongCredentials),
              );
            }
            // No code was checked: none counted, and the right code
            // still signs in at this step.
            expect(await SecondFactorFailures.db.count(session), 0);
            await tryCode(totpCode: codeOf(complete.enrolment, at: now));
          });

          test('wait a day at the most', () {
            expect(codeWait(0), const Duration(hours: 1));
            expect(codeWait(1), const Duration(hours: 2));
            expect(codeWait(4), const Duration(hours: 16));
            expect(codeWait(5), const Duration(days: 1));
            expect(codeWait(60), const Duration(days: 1));
          });

          test('are counted only after a right password: wrong passwords '
              'never make codes wait', () async {
            final complete = await annaComplete();
            for (var i = 0; i < 10; i++) {
              await expectLater(
                atNow(() async {
                  final challenge = await beginPasswordSignIn(
                    session,
                    address: 'anna@example.org',
                    network: '203.0.113.${i ~/ 5}',
                  );
                  final answer = device.answer(
                    challenge,
                    privateValue: BigInt.from(4242),
                  );
                  return await endpoints.passwordSignIn.complete(
                    notSignedIn(),
                    challenge: challenge.challenge,
                    clientValue: answer.clientValue,
                    clientProof: answer.clientProof,
                    totpCode: '000000',
                    instanceUrl: testInstanceUrl,
                    address: 'anna@example.org',
                    language: 'en',
                  );
                }),
                refused(PasswordRefusal.wrongCredentials),
              );
            }
            expect(await SecondFactorFailures.db.count(session), 0);
            await tryCode(totpCode: codeOf(complete.enrolment, at: now));
          });

          test("never count a signed-in device's codes: a stolen session "
              'holds nobody out of their codes', () async {
            final complete = await annaComplete();
            for (var i = 0; i < 10; i++) {
              final proof = await ownerProof(
                purpose: PasswordProofPurpose.newRecoveryCodes,
                totpCode: '000000',
              );
              await expectLater(
                atNow(
                  () => endpoints.authenticator.newRecoveryCodes(
                    asAnna(),
                    proof: proof,
                  ),
                ),
                refused(
                  i < 9
                      ? PasswordRefusal.wrongCredentials
                      : PasswordRefusal.sessionEnded,
                ),
              );
            }
            expect(await SecondFactorFailures.db.count(session), 0);
            expect(mailbox.codesWait, isEmpty);
            await tryCode(totpCode: codeOf(complete.enrolment, at: now));
          });
        });

        test('takes each recovery code once, in place of a code', () async {
          final complete = await annaComplete();
          final recoveryCode = complete.recoveryCodes.first;

          final signedIn = await signIn(
            recoveryCode: recoveryCode.toLowerCase().replaceAll('-', ' '),
          );
          expect(signedIn.authUserId, anna);
          await expectLater(
            signIn(recoveryCode: recoveryCode),
            refused(PasswordRefusal.wrongCredentials),
          );
          await expectLater(
            signIn(recoveryCode: 'AAAA-AAAA'),
            refused(PasswordRefusal.wrongCredentials),
          );
          expect(
            await RecoveryCode.db.count(
              session,
              where: (t) => t.authUserId.equals(anna),
            ),
            9,
          );
        });
      });

      group('authenticators', () {
        test(
          'are enrolled with a secret shown once in a URI naming the '
          'instance, sealed in the database, and listed without it',
          () async {
            await annaSetsPassword();

            final enrolment = await endpoints.authenticator.enrol(
              asAnna(),
              name: '  Phone ',
              label: 'anna@example.org',
            );

            final uri = Uri.parse(enrolment.uri);
            expect(uri.scheme, 'otpauth');
            expect(uri.host, 'totp');
            expect(uri.queryParameters['issuer'], accountDomain(pod));
            expect(Uri.decodeComponent(uri.path), contains('anna@example.org'));
            final secret = base32Decode(uri.queryParameters['secret']!);
            final row = (await TotpAuthenticator.db.findById(
              session,
              enrolment.authenticator,
            ))!;
            expect(row.name, 'Phone');
            expect(
              Uint8List.sublistView(row.secret).length,
              1 + 24 + secret.length + 16,
            );
            final list = await endpoints.authenticator.list(asAnna());
            expect(list.single.toJson()..remove('__className__'), {
              'id': enrolment.authenticator.uuid,
              'name': 'Phone',
              'confirmed': false,
              'createdAt': list.single.createdAt.toJson(),
            });
          },
        );

        test(
          'the first is confirmed only with the password too, so a '
          'session alone claims no second factor (the fourth reading)',
          () async {
            await annaSetsPassword();
            final enrolment = await endpoints.authenticator.enrol(
              asAnna(),
              name: 'Phone',
              label: '',
            );
            Future<List<String>> confirm({OwnerProof? proof}) => atNow(
              () => endpoints.authenticator.confirm(
                asAnna(),
                authenticator: enrolment.authenticator,
                code: codeOf(enrolment, at: now),
                proof: proof,
              ),
            );
            final ben = await newPersonWithAddress(session, 'ben@example.org');
            final bensLaptop = await signInNewDevice(session, ben);
            final asBen = sessionBuilder.copyWith(
              authentication: AuthenticationOverride.authenticationInfo(
                ben.uuid,
                {},
                authId: bensLaptop.uuid,
              ),
            );
            final bensDevice = await PasswordDevice.make(seed: 7);
            final bensCode = await mailedCode(
              'ben@example.org',
              purpose: EmailCodePurpose.firstPassword,
            );
            await endpoints.password.set(
              asBen,
              setup: bensDevice.setup(),
              request: bensCode.request,
              code: bensCode.code,
              handle: 'ben',
            );

            await expectLater(
              confirm(),
              refused(PasswordRefusal.wrongCredentials),
            );
            await expectLater(
              confirm(
                proof: await atNow(
                  () async => device.ownerProof(
                    await endpoints.password.beginChange(asAnna()),
                    purpose: PasswordProofPurpose.firstAuthenticator,
                    digest: authenticatorDigest(enrolment.authenticator),
                    privateValue: BigInt.from(12345),
                  ),
                ),
              ),
              refused(PasswordRefusal.wrongCredentials),
            );
            // Ben's own password, for a challenge of his: not Anna's.
            await expectLater(
              confirm(
                proof: await atNow(
                  () async => bensDevice.ownerProof(
                    await endpoints.password.beginChange(asBen),
                    purpose: PasswordProofPurpose.firstAuthenticator,
                    digest: authenticatorDigest(enrolment.authenticator),
                  ),
                ),
              ),
              refused(PasswordRefusal.wrongCredentials),
            );
            // A code with it, which nothing here checks.
            await expectLater(
              confirm(
                proof: await atNow(
                  () async => device.ownerProof(
                    await endpoints.password.beginChange(asAnna()),
                    purpose: PasswordProofPurpose.firstAuthenticator,
                    digest: authenticatorDigest(enrolment.authenticator),
                    totpCode: codeOf(enrolment, at: now),
                  ),
                ),
              ),
              refused(PasswordRefusal.invalidSetup),
            );
            expect(
              (await TotpAuthenticator.db.findById(
                session,
                enrolment.authenticator,
              ))!.confirmedAt,
              isNull,
            );
            // Each wrong one counted for the session (no proof checks none).
            expect(
              (await SessionCodeFailures.db.findFirstRow(
                session,
                where: (t) => t.sessionId.equals(annasPhone),
              ))?.failures,
              2,
            );

            final codes = await confirm(
              proof: await passwordAlone(enrolment.authenticator),
            );
            expect(codes, hasLength(recoveryCodeCount));
            expect(
              await SessionCodeFailures.db.count(
                session,
                where: (t) => t.sessionId.equals(annasPhone),
              ),
              0,
            );
          },
        );

        test("a session that outlived its device's loss claims no second "
            'factor once the authenticators were reset: the reset carried '
            'out ends every session, and the first takes the password '
            '(the fourth reading)', () async {
          await annaComplete();
          // Anna's phone, session and authenticator, is stolen; she asks for
          // the reset with her password and a code by mail.
          await atNow(() async {
            final challenge = await endpoints.passwordSignIn.begin(
              notSignedIn(),
              address: 'anna@example.org',
            );
            final answer = device.answer(
              challenge,
              purpose: PasswordProofPurpose.authenticatorReset,
            );
            final code = await mailedCode(
              'anna@example.org',
              purpose: EmailCodePurpose.authenticatorReset,
            );
            await endpoints.accountRecovery.resetAuthenticator(
              notSignedIn(),
              challenge: challenge.challenge,
              clientValue: answer.clientValue,
              clientProof: answer.clientProof,
              address: 'anna@example.org',
              language: 'en',
              request: code.request,
              code: code.code,
              instanceUrl: testInstanceUrl,
            );
          });
          now = now.add(resetDelay);

          // Her password alone on a new device carries it out.
          expect((await signIn()).needsAuthenticator, isTrue);
          expect(
            await ServerSideSession.db.findById(session, annasPhone),
            isNull,
          );

          // Were the thief's session still taken, it would confirm nothing
          // of its own without her password.
          final thiefs = await atNow(
            () => endpoints.authenticator.enrol(
              asAnna(),
              name: 'Thief',
              label: '',
            ),
          );
          await expectLater(
            atNow(
              () => endpoints.authenticator.confirm(
                asAnna(),
                authenticator: thiefs.authenticator,
                code: codeOf(thiefs, at: now),
              ),
            ),
            refused(PasswordRefusal.wrongCredentials),
          );
          expect(
            await TotpAuthenticator.db.count(
              session,
              where: (t) => t.confirmedAt.notEquals(null),
            ),
            0,
          );
        });

        test('need a password, a name, and stop at ten', () async {
          await expectLater(
            endpoints.authenticator.enrol(asAnna(), name: 'Phone', label: ''),
            refused(PasswordRefusal.noPassword),
          );
          await annaSetsPassword();
          await expectLater(
            endpoints.authenticator.enrol(asAnna(), name: ' ', label: ''),
            refused(PasswordRefusal.invalidSetup),
          );
          for (var i = 0; i < maxAuthenticators; i++) {
            await endpoints.authenticator.enrol(
              asAnna(),
              name: 'Phone $i',
              label: '',
            );
          }
          await expectLater(
            endpoints.authenticator.enrol(
              asAnna(),
              name: 'One more',
              label: '',
            ),
            refused(PasswordRefusal.tooManyAuthenticators),
          );
        });

        test('count once a code from them is accepted, the first bringing '
            'ten recovery codes, a second none', () async {
          final complete = await annaComplete();
          expect(complete.recoveryCodes, hasLength(recoveryCodeCount));
          expect(
            complete.recoveryCodes.toSet(),
            hasLength(recoveryCodeCount),
          );

          final second = await endpoints.authenticator.enrol(
            asAnna(),
            name: 'Tablet',
            label: 'anna@example.org',
          );
          await expectLater(
            atNow(
              () => endpoints.authenticator.confirm(
                asAnna(),
                authenticator: second.authenticator,
                code: codeOf(complete.enrolment, at: now),
              ),
            ),
            refused(PasswordRefusal.wrongCode),
          );
          final proof = await ownerProof(
            purpose: PasswordProofPurpose.addAuthenticator,
            digest: authenticatorDigest(second.authenticator),
            totpCode: codeOf(complete.enrolment, at: now),
          );
          final codes = await atNow(
            () => endpoints.authenticator.confirm(
              asAnna(),
              authenticator: second.authenticator,
              code: codeOf(second, at: now),
              proof: proof,
            ),
          );
          expect(codes, isEmpty);
          expect(
            (await endpoints.authenticator.list(asAnna())).map(
              (authenticator) => authenticator.confirmed,
            ),
            [true, true],
          );
        });

        test("take, once one is confirmed, the owner's proof to add another: "
            'the password and a code from one confirmed before; a session '
            'alone adds none', () async {
          final complete = await annaComplete();
          final another = await endpoints.authenticator.enrol(
            asAnna(),
            name: 'Not hers',
            label: '',
          );
          Future<List<String>> confirm({String? code, OwnerProof? proof}) =>
              atNow(
                () => endpoints.authenticator.confirm(
                  asAnna(),
                  authenticator: another.authenticator,
                  code: code ?? codeOf(another, at: now),
                  proof: proof,
                ),
              );

          await expectLater(
            confirm(),
            refused(PasswordRefusal.wrongCredentials),
          );
          await expectLater(
            confirm(
              proof: await ownerProof(
                purpose: PasswordProofPurpose.addAuthenticator,
                digest: authenticatorDigest(another.authenticator),
                totpCode: '000000',
              ),
            ),
            refused(PasswordRefusal.wrongCredentials),
          );
          // Its own code is no code from one confirmed before.
          await expectLater(
            confirm(
              proof: await ownerProof(
                purpose: PasswordProofPurpose.addAuthenticator,
                digest: authenticatorDigest(another.authenticator),
                totpCode: codeOf(another, at: now),
              ),
            ),
            refused(PasswordRefusal.wrongCredentials),
          );
          await expectLater(
            confirm(
              proof: await ownerProof(
                purpose: PasswordProofPurpose.addAuthenticator,
                digest: authenticatorDigest(another.authenticator),
                totpCode: codeOf(complete.enrolment, at: now),
                privateValue: BigInt.from(4242),
              ),
            ),
            refused(PasswordRefusal.wrongCredentials),
          );
          // Her password and a right code, made for adding another
          // authenticator, or for removing this one: whoever stands between
          // adds one of their own nowhere.
          await expectLater(
            confirm(
              proof: await ownerProof(
                purpose: PasswordProofPurpose.addAuthenticator,
                digest: authenticatorDigest(complete.enrolment.authenticator),
                totpCode: codeOf(complete.enrolment, at: now),
              ),
            ),
            refused(PasswordRefusal.wrongCredentials),
          );
          await expectLater(
            confirm(
              proof: await ownerProof(
                purpose: PasswordProofPurpose.removeAuthenticator,
                digest: authenticatorDigest(another.authenticator),
                totpCode: codeOf(complete.enrolment, at: now),
              ),
            ),
            refused(PasswordRefusal.wrongCredentials),
          );
          // A wrong code from the new one takes nothing of the proof's.
          await expectLater(
            confirm(
              code: '000000',
              proof: await ownerProof(
                purpose: PasswordProofPurpose.addAuthenticator,
                digest: authenticatorDigest(another.authenticator),
                totpCode: codeOf(complete.enrolment, at: now),
              ),
            ),
            refused(PasswordRefusal.wrongCode),
          );
          expect(
            (await endpoints.authenticator.list(asAnna())).map(
              (authenticator) => authenticator.confirmed,
            ),
            [true, false],
          );

          expect(
            await confirm(
              proof: await ownerProof(
                purpose: PasswordProofPurpose.addAuthenticator,
                digest: authenticatorDigest(another.authenticator),
                totpCode: codeOf(complete.enrolment, at: now),
              ),
            ),
            isEmpty,
          );
          expect(
            (await endpoints.authenticator.list(asAnna())).map(
              (authenticator) => authenticator.confirmed,
            ),
            [true, true],
          );
          // The code it took is used.
          await expectLater(
            signIn(totpCode: codeOf(complete.enrolment, at: now)),
            refused(PasswordRefusal.wrongCredentials),
          );
        });

        test("never have a confirmed one's code checked for a session "
            'alone: confirming it again is refused as unknown, and the '
            "first takes its owner's password, never another's", () async {
          final complete = await annaComplete();
          await expectLater(
            atNow(
              () => endpoints.authenticator.confirm(
                asAnna(),
                authenticator: complete.enrolment.authenticator,
                code: codeOf(complete.enrolment, at: now),
              ),
            ),
            refused(PasswordRefusal.unknownAuthenticator),
          );

          final ben = await newPersonWithAddress(session, 'ben@example.org');
          final bensLaptop = await signInNewDevice(session, ben);
          final asBen = sessionBuilder.copyWith(
            authentication: AuthenticationOverride.authenticationInfo(
              ben.uuid,
              {},
              authId: bensLaptop.uuid,
            ),
          );
          final code = await mailedCode(
            'ben@example.org',
            purpose: EmailCodePurpose.firstPassword,
          );
          await endpoints.password.set(
            asBen,
            setup: (await PasswordDevice.make(seed: 7)).setup(),
            request: code.request,
            code: code.code,
            handle: 'ben',
          );
          final bens = await endpoints.authenticator.enrol(
            asBen,
            name: 'Phone',
            label: '',
          );
          await expectLater(
            atNow(
              () async => await endpoints.authenticator.confirm(
                asBen,
                authenticator: bens.authenticator,
                code: codeOf(bens, at: now),
                // Anna's password, for a challenge of hers.
                proof: await ownerProof(
                  purpose: PasswordProofPurpose.firstAuthenticator,
                  digest: authenticatorDigest(bens.authenticator),
                ),
              ),
            ),
            refused(PasswordRefusal.wrongCredentials),
          );
        });

        test("are another person's to nobody: unknown", () async {
          final complete = await annaComplete();
          final ben = await newAnonymousPerson(session);
          final asBen = sessionBuilder.copyWith(
            authentication: AuthenticationOverride.authenticationInfo(
              ben.uuid,
              {},
            ),
          );

          await expectLater(
            atNow(
              () => endpoints.authenticator.confirm(
                asBen,
                authenticator: complete.enrolment.authenticator,
                code: codeOf(complete.enrolment, at: now),
              ),
            ),
            refused(PasswordRefusal.unknownAuthenticator),
          );
          await expectLater(
            endpoints.authenticator.remove(
              asBen,
              authenticator: complete.enrolment.authenticator,
            ),
            refused(PasswordRefusal.unknownAuthenticator),
          );
          expect(await endpoints.authenticator.list(asBen), isEmpty);
          expect(await TotpAuthenticator.db.count(session), 1);
        });

        test("are removed with the owner's proof while another stays, never "
            'the last', () async {
          final complete = await annaComplete();
          final unconfirmed = await endpoints.authenticator.enrol(
            asAnna(),
            name: 'Old phone',
            label: '',
          );
          await endpoints.authenticator.remove(
            asAnna(),
            authenticator: unconfirmed.authenticator,
          );
          await expectLater(
            atNow(
              () async => await endpoints.authenticator.remove(
                asAnna(),
                authenticator: complete.enrolment.authenticator,
                proof: await ownerProof(
                  purpose: PasswordProofPurpose.removeAuthenticator,
                  digest: authenticatorDigest(complete.enrolment.authenticator),
                  totpCode: codeOf(complete.enrolment, at: now),
                ),
              ),
            ),
            refused(PasswordRefusal.lastAuthenticator),
          );

          final second = await endpoints.authenticator.enrol(
            asAnna(),
            name: 'Tablet',
            label: '',
          );
          final proof = await ownerProof(
            purpose: PasswordProofPurpose.addAuthenticator,
            digest: authenticatorDigest(second.authenticator),
            totpCode: codeOf(complete.enrolment, at: now),
          );
          await atNow(
            () => endpoints.authenticator.confirm(
              asAnna(),
              authenticator: second.authenticator,
              code: codeOf(second, at: now),
              proof: proof,
            ),
          );
          nextStep();
          await expectLater(
            endpoints.authenticator.remove(
              asAnna(),
              authenticator: complete.enrolment.authenticator,
            ),
            refused(PasswordRefusal.wrongCredentials),
          );
          await expectLater(
            atNow(
              () async => await endpoints.authenticator.remove(
                asAnna(),
                authenticator: complete.enrolment.authenticator,
                proof: await ownerProof(
                  purpose: PasswordProofPurpose.removeAuthenticator,
                  digest: authenticatorDigest(complete.enrolment.authenticator),
                  totpCode: '123456',
                ),
              ),
            ),
            refused(PasswordRefusal.wrongCredentials),
          );
          await expectLater(
            atNow(
              () async => await endpoints.authenticator.remove(
                asAnna(),
                authenticator: complete.enrolment.authenticator,
                proof: await ownerProof(
                  purpose: PasswordProofPurpose.removeAuthenticator,
                  digest: authenticatorDigest(complete.enrolment.authenticator),
                  totpCode: codeOf(second, at: now),
                  privateValue: BigInt.from(4242),
                ),
              ),
            ),
            refused(PasswordRefusal.wrongCredentials),
          );
          await atNow(
            () async => await endpoints.authenticator.remove(
              asAnna(),
              authenticator: complete.enrolment.authenticator,
              proof: await ownerProof(
                purpose: PasswordProofPurpose.removeAuthenticator,
                digest: authenticatorDigest(complete.enrolment.authenticator),
                totpCode: codeOf(second, at: now),
              ),
            ),
          );

          expect(
            (await endpoints.authenticator.list(asAnna())).single.id,
            second.authenticator,
          );
        });

        test("give new recovery codes for the owner's proof, the old ones no "
            'longer signing in', () async {
          final complete = await annaComplete();
          await expectLater(
            atNow(
              () async => await endpoints.authenticator.newRecoveryCodes(
                asAnna(),
                proof: await ownerProof(
                  purpose: PasswordProofPurpose.newRecoveryCodes,
                  totpCode: '000000',
                ),
              ),
            ),
            refused(PasswordRefusal.wrongCredentials),
          );
          await expectLater(
            atNow(
              () async => await endpoints.authenticator.newRecoveryCodes(
                asAnna(),
                proof: await ownerProof(
                  purpose: PasswordProofPurpose.newRecoveryCodes,
                  totpCode: codeOf(complete.enrolment, at: now),
                  privateValue: BigInt.from(4242),
                ),
              ),
            ),
            refused(PasswordRefusal.wrongCredentials),
          );

          final fresh = await atNow(
            () async => await endpoints.authenticator.newRecoveryCodes(
              asAnna(),
              proof: await ownerProof(
                purpose: PasswordProofPurpose.newRecoveryCodes,
                totpCode: codeOf(complete.enrolment, at: now),
              ),
            ),
          );

          expect(fresh, hasLength(recoveryCodeCount));
          await expectLater(
            signIn(recoveryCode: complete.recoveryCodes.first),
            refused(PasswordRefusal.wrongCredentials),
          );
          expect(
            (await signIn(recoveryCode: fresh.first)).authUserId,
            anna,
          );
        });

        test('count the proofs a signed-in session sends: the tenth wrong '
            'in a row ends it; a right one before clears the count', () async {
          final complete = await annaComplete();
          Future<List<String>> newCodes(String code) => atNow(
            () async => await endpoints.authenticator.newRecoveryCodes(
              asAnna(),
              proof: await ownerProof(
                purpose: PasswordProofPurpose.newRecoveryCodes,
                totpCode: code,
              ),
            ),
          );
          for (var i = 0; i < 9; i++) {
            await expectLater(
              newCodes('000000'),
              refused(PasswordRefusal.wrongCredentials),
            );
          }
          await newCodes(codeOf(complete.enrolment, at: now));
          nextStep();
          for (var i = 0; i < 9; i++) {
            await expectLater(
              newCodes('000000'),
              refused(PasswordRefusal.wrongCredentials),
            );
          }
          expect(
            await ServerSideSession.db.findById(session, annasPhone),
            isNotNull,
          );
          await expectLater(
            newCodes('000000'),
            refused(PasswordRefusal.sessionEnded),
          );
          expect(
            await ServerSideSession.db.findById(session, annasPhone),
            isNull,
          );
          // Kept until the hourly pruning, then forgotten with the session.
          expect(
            await forgetUnconfirmedAuthenticators(session, now: now),
            greaterThanOrEqualTo(1),
          );
          expect(await SessionCodeFailures.db.count(session), 0);
          // The account's codes never wait for it.
          expect(await SecondFactorFailures.db.count(session), 0);
          await signIn(totpCode: codeOf(complete.enrolment, at: now));
        });

        test('count proofs a session sends at once before they are checked: '
            'nine checked, the session ended', () async {
          await annaComplete();
          // 29 more than the one confirming the first authenticator took:
          // the session's 30 changes begun an hour.
          final proofs = [
            for (var i = 0; i < 29; i++)
              await ownerProof(
                purpose: PasswordProofPurpose.newRecoveryCodes,
                totpCode: '${100000 + i}',
              ),
          ];
          final reasons = await Future.wait([
            for (final proof in proofs)
              atNow(() async {
                try {
                  await endpoints.authenticator.newRecoveryCodes(
                    asAnna(),
                    proof: proof,
                  );
                  return null;
                } on PasswordRefusedException catch (refusal) {
                  return refusal.reason;
                }
              }),
          ]);
          expect(
            reasons.where((r) => r == PasswordRefusal.wrongCredentials),
            hasLength(9),
          );
          expect(
            reasons.where((r) => r == PasswordRefusal.sessionEnded),
            hasLength(20),
          );
          expect(
            await ServerSideSession.db.findById(session, annasPhone),
            isNull,
          );
        });

        test('take back a try that checked no proof', () async {
          final complete = await annaComplete();
          for (var i = 0; i < 9; i++) {
            await expectLater(
              atNow(
                () async => await endpoints.authenticator.newRecoveryCodes(
                  asAnna(),
                  proof: await ownerProof(
                    purpose: PasswordProofPurpose.newRecoveryCodes,
                    totpCode: '000000',
                  ),
                ),
              ),
              refused(PasswordRefusal.wrongCredentials),
            );
          }
          // The last authenticator: refused before any proof is checked.
          await expectLater(
            atNow(
              () async => await endpoints.authenticator.remove(
                asAnna(),
                authenticator: complete.enrolment.authenticator,
                proof: await ownerProof(
                  purpose: PasswordProofPurpose.removeAuthenticator,
                  digest: authenticatorDigest(complete.enrolment.authenticator),
                  totpCode: '000000',
                ),
              ),
            ),
            refused(PasswordRefusal.lastAuthenticator),
          );
          expect(
            (await SessionCodeFailures.db.findFirstRow(session))?.failures,
            9,
          );
        });

        test('let no session clear its count without a proof accepted: '
            'removing an unconfirmed authenticator of its own clears '
            'nothing', () async {
          // The third reading's first finding: a session tried nine codes,
          // removed an authenticator it had just enrolled (a success, which
          // cleared the count) and went on, without end.
          await annaComplete();
          for (var round = 0; round < 2; round++) {
            for (var i = 0; i < (round == 0 ? 9 : 1); i++) {
              final proof = await ownerProof(
                purpose: PasswordProofPurpose.newRecoveryCodes,
                totpCode: '000000',
              );
              await expectLater(
                atNow(
                  () => endpoints.authenticator.newRecoveryCodes(
                    asAnna(),
                    proof: proof,
                  ),
                ),
                refused(
                  round == 0
                      ? PasswordRefusal.wrongCredentials
                      : PasswordRefusal.sessionEnded,
                ),
              );
            }
            if (round == 1) {
              break;
            }
            final own = await endpoints.authenticator.enrol(
              asAnna(),
              name: 'Mine',
              label: '',
            );
            // A proof given where none is taken is refused, never passed.
            await expectLater(
              endpoints.authenticator.remove(
                asAnna(),
                authenticator: own.authenticator,
                proof: await ownerProof(
                  purpose: PasswordProofPurpose.removeAuthenticator,
                  digest: authenticatorDigest(own.authenticator),
                  totpCode: '000000',
                ),
              ),
              refused(PasswordRefusal.invalidSetup),
            );
            await endpoints.authenticator.remove(
              asAnna(),
              authenticator: own.authenticator,
            );
            expect(
              (await SessionCodeFailures.db.findFirstRow(session))?.failures,
              9,
            );
          }
          expect(
            await ServerSideSession.db.findById(session, annasPhone),
            isNull,
          );
        });

        test("keep their secrets bound to their row: another row's sealed "
            'secret opens nowhere else', () async {
          final complete = await annaComplete();
          final second = await endpoints.authenticator.enrol(
            asAnna(),
            name: 'Tablet',
            label: '',
          );
          final first = (await TotpAuthenticator.db.findById(
            session,
            complete.enrolment.authenticator,
          ))!;
          // A secret copied into another row, as someone writing the
          // database might.
          await TotpAuthenticator.db.updateWhere(
            session,
            columnValues: (t) => [t.secret(first.secret)],
            where: (t) => t.id.equals(second.authenticator),
          );

          await expectLater(
            atNow(
              () => endpoints.authenticator.confirm(
                asAnna(),
                authenticator: second.authenticator,
                code: codeOf(complete.enrolment, at: now),
              ),
            ),
            throwsA(isA<Object>()),
          );
          expect(
            (await TotpAuthenticator.db.findById(
              session,
              second.authenticator,
            ))!.confirmedAt,
            isNull,
          );
        });

        test('never confirmed, and sign-ins never finished, are forgotten '
            'in time', () async {
          await annaSetsPassword();
          await atNow(
            () => endpoints.authenticator.enrol(
              asAnna(),
              name: 'Phone',
              label: '',
            ),
          );
          await atNow(
            () => endpoints.passwordSignIn.begin(
              notSignedIn(),
              address: 'anna@example.org',
            ),
          );

          expect(
            await forgetUnconfirmedAuthenticators(
              session,
              now: now.add(const Duration(minutes: 1)),
            ),
            0,
          );
          expect(
            await forgetUnconfirmedAuthenticators(
              session,
              now: now.add(const Duration(minutes: 3)),
            ),
            1,
          );
          expect(
            await forgetUnconfirmedAuthenticators(
              session,
              now: now.add(const Duration(days: 1, minutes: 1)),
            ),
            1,
          );
          expect(await TotpAuthenticator.db.count(session), 0);
        });
      });

      group('a lost authenticator', () {
        /// Asks for the reset with the password (its proof made for
        /// [purpose]) and a code by mail.
        Future<ResetPending> resetByMail({
          String address = 'anna@example.org',
          String codeFor = 'anna@example.org',
          BigInt? privateValue,
          PasswordProofPurpose purpose =
              PasswordProofPurpose.authenticatorReset,
        }) => atNow(() async {
          final challenge = await endpoints.passwordSignIn.begin(
            notSignedIn(),
            address: address,
          );
          final answer = device.answer(
            challenge,
            privateValue: privateValue,
            purpose: purpose,
          );
          final code = await mailedCode(
            codeFor,
            purpose: EmailCodePurpose.authenticatorReset,
          );
          return await endpoints.accountRecovery.resetAuthenticator(
            notSignedIn(),
            challenge: challenge.challenge,
            clientValue: answer.clientValue,
            clientProof: answer.clientProof,
            address: address,
            language: 'de',
            request: code.request,
            code: code.code,
            instanceUrl: testInstanceUrl,
          );
        });

        test('is asked for only with a proof made for it: one made for '
            'signing in, which a hostile instance could have kept, asks '
            'nothing; nor does one made for it sign in', () async {
          final complete = await annaComplete();
          await expectLater(
            resetByMail(purpose: PasswordProofPurpose.signIn),
            refused(PasswordRefusal.wrongCredentials),
          );
          expect(await AccountReset.db.count(session), 0);
          await expectLater(
            atNow(() async {
              final challenge = await endpoints.passwordSignIn.begin(
                notSignedIn(),
                address: 'anna@example.org',
              );
              final answer = device.answer(
                challenge,
                purpose: PasswordProofPurpose.authenticatorReset,
              );
              return await endpoints.passwordSignIn.complete(
                notSignedIn(),
                challenge: challenge.challenge,
                clientValue: answer.clientValue,
                clientProof: answer.clientProof,
                totpCode: codeOf(complete.enrolment, at: now),
                instanceUrl: testInstanceUrl,
                address: 'anna@example.org',
                language: 'en',
              );
            }),
            refused(PasswordRefusal.wrongCredentials),
          );
        });

        test('carried out, forgets the codes refused before: the new '
            "authenticator's codes wait for nothing of the old", () async {
          await annaComplete();
          for (var i = 0; i < 10; i++) {
            await expectLater(
              signIn(totpCode: '000000'),
              refused(PasswordRefusal.wrongCredentials),
            );
          }
          expect(await SecondFactorFailures.db.count(session), 1);
          now = now.add(const Duration(hours: 1, seconds: 1));
          await resetByMail();
          now = now.add(resetDelay);

          expect((await signIn()).needsAuthenticator, isTrue);
          expect(await SecondFactorFailures.db.count(session), 0);
        });

        test('is reset 72 hours after the password and a code by mail ask, '
            'with a mail at the start; then the password alone signs in '
            'until an authenticator is confirmed', () async {
          final complete = await annaComplete();

          final pending = await resetByMail();

          expect(pending.takesEffectAt, now.add(resetDelay));
          expect(mailbox.notices.single.to, 'anna@example.org');
          expect(mailbox.notices.single.kind, AccountResetKind.authenticator);
          expect(mailbox.notices.single.language, 'de');
          expect((await resetByMail()).takesEffectAt, pending.takesEffectAt);
          expect(mailbox.notices, hasLength(1));
          await expectLater(signIn(), refused(PasswordRefusal.notDue));

          now = now.add(resetDelay);
          final signedIn = await signIn();
          expect(signedIn.needsAuthenticator, isTrue);
          expect(await TotpAuthenticator.db.count(session), 0);
          expect(await RecoveryCode.db.count(session), 0);
          // Carried out, it ended every session made before (the fourth
          // reading): only the one this sign-in made is left.
          expect(
            await ServerSideSession.db.findById(session, annasPhone),
            isNull,
          );
          expect(
            await ServerSideSession.db.count(
              session,
              where: (t) => t.authUserId.equals(anna),
            ),
            1,
          );
          // The password alone, whatever code comes with it.
          expect(
            (await signIn(
              recoveryCode: complete.recoveryCodes.first,
            )).needsAuthenticator,
            isTrue,
          );

          final again = await atNow(() => signInNewDevice(session, anna));
          final asAnnaAgain = sessionBuilder.copyWith(
            authentication: AuthenticationOverride.authenticationInfo(
              anna.uuid,
              {identified},
              authId: again.uuid,
            ),
          );
          final fresh = await endpoints.authenticator.enrol(
            asAnnaAgain,
            name: 'New phone',
            label: '',
          );
          // Signing in elsewhere meanwhile leaves it to be confirmed.
          expect((await signIn()).needsAuthenticator, isTrue);
          final codes = await atNow(
            () async => await endpoints.authenticator.confirm(
              asAnnaAgain,
              authenticator: fresh.authenticator,
              code: codeOf(fresh, at: now),
              proof: await passwordAlone(
                fresh.authenticator,
                from: asAnnaAgain,
              ),
            ),
          );
          expect(codes, hasLength(recoveryCodeCount));
          nextStep();
          await expectLater(
            signIn(),
            refused(PasswordRefusal.wrongCredentials),
          );
          expect(
            (await signIn(totpCode: codeOf(fresh, at: now))).authUserId,
            anna,
          );
        });

        test('once carried out, leaves the password to no session alone, and '
            'the account to its password, until one is confirmed '
            'again', () async {
          await annaComplete();
          await resetByMail();
          now = now.add(resetDelay);
          expect((await signIn()).needsAuthenticator, isTrue);
          expect(await TotpAuthenticator.db.count(session), 0);

          final other = await PasswordDevice.make(seed: 99);
          await expectLater(
            annaSetsAgain(other),
            refused(PasswordRefusal.passwordExists),
          );
          expect(
            Uint8List.sublistView(
              (await AccountPassword.db.findFirstRow(
                session,
                where: (t) => t.authUserId.equals(anna),
              ))!.verifier,
            ),
            Uint8List.sublistView(device.verifier),
          );
          // Nor does a code by mail sign in in its place.
          expect(await signsInWithPassword(session, anna), isTrue);
        });

        test('is called off by signing in with a code meanwhile', () async {
          final complete = await annaComplete();
          await resetByMail();

          await signIn(totpCode: codeOf(complete.enrolment, at: now));

          expect(await AccountReset.db.count(session), 0);
          now = now.add(resetDelay);
          await expectLater(
            signIn(),
            refused(PasswordRefusal.wrongCredentials),
          );
        });

        test('is reset with the recovery phrase in place of a code by '
            'mail', () async {
          await annaComplete();
          final pending = await atNow(() async {
            final challenge = await endpoints.passwordSignIn.begin(
              notSignedIn(),
              address: 'anna@example.org',
            );
            final answer = device.answer(
              challenge,
              purpose: PasswordProofPurpose.authenticatorReset,
            );
            final keyChallenge = await endpoints.accountRecovery.beginKeyProof(
              notSignedIn(),
              address: 'anna@example.org',
            );
            return await endpoints.accountRecovery.resetAuthenticator(
              notSignedIn(),
              challenge: challenge.challenge,
              clientValue: answer.clientValue,
              clientProof: answer.clientProof,
              address: 'anna@example.org',
              language: 'en',
              keyChallenge: keyChallenge.challenge,
              signature: await device.sign(keyChallenge),
              instanceUrl: testInstanceUrl,
            );
          });

          expect(pending.takesEffectAt, now.add(resetDelay));
          expect(mailbox.notices.single.kind, AccountResetKind.authenticator);
        });

        test('is refused alike for a wrong password, a code to another '
            'address, another key, or no second proof, asking nothing and '
            'mailing nothing', () async {
          await annaComplete();
          final ben = (await AuthServices.instance.authUsers.create(
            session,
            scopes: {identified},
          )).id;
          await EmailIdentity.db.insertRow(
            session,
            EmailIdentity(
              authUserId: ben,
              addressHash: addressHash(pod, 'ben@example.org'),
              createdAt: clock.now(),
            ),
          );

          await expectLater(
            resetByMail(privateValue: BigInt.from(12345)),
            refused(PasswordRefusal.wrongCredentials),
          );
          await expectLater(
            resetByMail(codeFor: 'ben@example.org'),
            refused(PasswordRefusal.wrongCredentials),
          );
          await expectLater(
            resetByMail(
              address: 'nobody@example.org',
              codeFor: 'nobody@example.org',
            ),
            refused(PasswordRefusal.wrongCredentials),
          );
          await expectLater(
            atNow(() async {
              final challenge = await endpoints.passwordSignIn.begin(
                notSignedIn(),
                address: 'anna@example.org',
              );
              final answer = device.answer(
                challenge,
                purpose: PasswordProofPurpose.authenticatorReset,
              );
              final keyChallenge = await endpoints.accountRecovery
                  .beginKeyProof(notSignedIn(), address: 'anna@example.org');
              return await endpoints.accountRecovery.resetAuthenticator(
                notSignedIn(),
                challenge: challenge.challenge,
                clientValue: answer.clientValue,
                clientProof: answer.clientProof,
                address: 'anna@example.org',
                language: 'en',
                keyChallenge: keyChallenge.challenge,
                signature: await device.sign(
                  keyChallenge,
                  keys: await otherSigningKeys(),
                ),
                instanceUrl: testInstanceUrl,
              );
            }),
            refused(PasswordRefusal.wrongCredentials),
          );
          await expectLater(
            atNow(() async {
              final challenge = await endpoints.passwordSignIn.begin(
                notSignedIn(),
                address: 'anna@example.org',
              );
              final answer = device.answer(
                challenge,
                purpose: PasswordProofPurpose.authenticatorReset,
              );
              return await endpoints.accountRecovery.resetAuthenticator(
                notSignedIn(),
                challenge: challenge.challenge,
                clientValue: answer.clientValue,
                clientProof: answer.clientProof,
                address: 'anna@example.org',
                language: 'en',
                instanceUrl: testInstanceUrl,
              );
            }),
            refused(PasswordRefusal.wrongCredentials),
          );

          expect(await AccountReset.db.count(session), 0);
          expect(mailbox.notices, isEmpty);
        });

        test('is not asked for when the notice cannot be mailed', () async {
          await annaComplete();
          final challenge = await atNow(
            () => endpoints.passwordSignIn.begin(
              notSignedIn(),
              address: 'anna@example.org',
            ),
          );
          final answer = device.answer(
            challenge,
            purpose: PasswordProofPurpose.authenticatorReset,
          );
          final code = await atNow(
            () => mailedCode(
              'anna@example.org',
              purpose: EmailCodePurpose.authenticatorReset,
            ),
          );
          mailbox.refusing = true;

          await expectLater(
            atNow(
              () => endpoints.accountRecovery.resetAuthenticator(
                notSignedIn(),
                challenge: challenge.challenge,
                clientValue: answer.clientValue,
                clientProof: answer.clientProof,
                address: 'anna@example.org',
                language: 'en',
                request: code.request,
                code: code.code,
                instanceUrl: testInstanceUrl,
              ),
            ),
            refusedAsEmail(EmailSignInRefusal.mailFailed),
          );
          expect(await AccountReset.db.count(session), 0);
        });
      });

      group('a lost password with the recovery phrase', () {
        Future<AuthSuccess> resetWithPhrase({
          String address = 'anna@example.org',
          String? totpCode,
          NewPassword? password,
          bool otherKey = false,
          bool accountsKey = false,
        }) => atNow(() async {
          final challenge = await endpoints.accountRecovery.beginKeyProof(
            notSignedIn(),
            address: address,
          );
          final newPassword = password ?? device.newPassword();
          return await endpoints.accountRecovery.resetPassword(
            notSignedIn(),
            challenge: challenge.challenge,
            signature: await device.sign(
              challenge,
              keys: otherKey
                  ? await otherSigningKeys()
                  : accountsKey
                  ? device.signingKeys
                  : null,
              password: newPassword,
            ),
            password: newPassword,
            totpCode: totpCode,
            instanceUrl: testInstanceUrl,
            address: address,
            language: 'en',
          );
        });

        test('sets a new password with a code, keeping the keys and ending '
            'every other session', () async {
          final complete = await annaComplete();
          final oldPrivateValue = device.privateValue;

          final signedIn = await resetWithPhrase(
            totpCode: codeOf(complete.enrolment, at: now),
          );
          nextStep();

          expect(signedIn.authUserId, anna);
          expect(
            await ServerSideSession.db.findById(session, annasPhone),
            isNull,
          );
          await expectLater(
            signIn(
              totpCode: codeOf(complete.enrolment, at: now),
              privateValue: oldPrivateValue,
            ),
            refused(PasswordRefusal.wrongCredentials),
          );
          nextStep();
          final again = await signIn(
            totpCode: codeOf(complete.enrolment, at: now),
          );
          expect(
            Uint8List.sublistView(again.signingPublicKey),
            device.signingPublicKey,
          );
        });

        test("answers an address nobody has with keys like an account's, the "
            'same each time', () async {
          await annaComplete();
          Future<KeyProofChallenge> begin(String address) => atNow(
            () => endpoints.accountRecovery.beginKeyProof(
              notSignedIn(),
              address: address,
            ),
          );

          final account = await begin('anna@example.org');
          final nobody = await begin('nobody@example.org');
          final again = await begin('nobody@example.org');

          for (final answer in [account, nobody]) {
            expect(answer.nonce.lengthInBytes, 32);
            expect(answer.encryptionPublicKey.lengthInBytes, 32);
            expect(answer.signingPublicKey.lengthInBytes, 32);
            expect(answer.recoveryKeys.nonce.lengthInBytes, 24);
            expect(
              answer.recoveryKeys.cipherText.lengthInBytes,
              wrappedKeysLength,
            );
          }
          expect(
            nobody.toJson()['signingPublicKey'],
            again.toJson()['signingPublicKey'],
          );
          expect(nobody.recoveryKeys.toJson(), again.recoveryKeys.toJson());
          expect(nobody.toJson()['nonce'], isNot(again.toJson()['nonce']));
          expect(
            Uint8List.sublistView(account.signingPublicKey),
            device.signingPublicKey,
          );
        });

        test('gives addresses nobody has keys no test tells from an '
            "account's: X25519 public keys are points of Curve25519's "
            'prime-order subgroup, as keys made from scalars are', () async {
          // Random bytes are such a point one time in sixteen: twenty
          // addresses all passing by chance is 2^-80.
          for (var i = 0; i < 20; i++) {
            final nobody = await atNow(
              () => endpoints.accountRecovery.beginKeyProof(
                notSignedIn(),
                address: 'nobody$i@example.org',
              ),
            );
            expect(
              isX25519PublicKey(
                Uint8List.sublistView(nobody.encryptionPublicKey),
              ),
              isTrue,
              reason: 'nobody$i@example.org',
            );
          }
        });

        test('is refused for another key, an address nobody has, a missing '
            'code, a used challenge, or a new password out of range, the '
            'password staying', () async {
          final complete = await annaComplete();
          final kept = (await AccountPassword.db.findFirstRow(session))!;

          await expectLater(
            resetWithPhrase(
              otherKey: true,
              totpCode: codeOf(complete.enrolment, at: now),
            ),
            refused(PasswordRefusal.wrongCredentials),
          );
          await expectLater(
            resetWithPhrase(
              address: 'nobody@example.org',
              totpCode: codeOf(complete.enrolment, at: now),
            ),
            refused(PasswordRefusal.wrongCredentials),
          );
          await expectLater(
            resetWithPhrase(),
            refused(PasswordRefusal.wrongCredentials),
          );
          await expectLater(
            resetWithPhrase(
              totpCode: codeOf(complete.enrolment, at: now),
              password: device.newPassword().copyWith(
                verifier: ByteData(passwordGroup.length),
              ),
            ),
            refused(PasswordRefusal.invalidSetup),
          );
          final challenge = await atNow(
            () => endpoints.accountRecovery.beginKeyProof(
              notSignedIn(),
              address: 'anna@example.org',
            ),
          );
          final newPassword = device.newPassword();
          final signature = await device.sign(challenge, password: newPassword);
          await expectLater(
            atNow(
              () => endpoints.accountRecovery.resetPassword(
                notSignedIn(),
                challenge: challenge.challenge,
                signature: signature,
                password: newPassword,
                instanceUrl: testInstanceUrl,
                address: 'anna@example.org',
                language: 'en',
              ),
            ),
            refused(PasswordRefusal.wrongCredentials),
          );
          await expectLater(
            atNow(
              () => endpoints.accountRecovery.resetPassword(
                notSignedIn(),
                challenge: challenge.challenge,
                signature: signature,
                password: newPassword,
                totpCode: codeOf(complete.enrolment, at: now),
                instanceUrl: testInstanceUrl,
                address: 'anna@example.org',
                language: 'en',
              ),
            ),
            refused(PasswordRefusal.challengeExpired),
          );
          // Nor does a password sign-in's challenge prove the phrase.
          final passwordChallenge = await atNow(
            () => endpoints.passwordSignIn.begin(
              notSignedIn(),
              address: 'anna@example.org',
            ),
          );
          await expectLater(
            atNow(
              () => endpoints.accountRecovery.resetPassword(
                notSignedIn(),
                challenge: passwordChallenge.challenge,
                signature: signature,
                password: newPassword,
                totpCode: codeOf(complete.enrolment, at: now),
                instanceUrl: testInstanceUrl,
                address: 'anna@example.org',
                language: 'en',
              ),
            ),
            refused(PasswordRefusal.challengeExpired),
          );

          expect(
            (await AccountPassword.db.findFirstRow(session))!.toJson(),
            kept.toJson(),
          );
        });

        test("takes no signature by the account's own key: every signed-in "
            'device keeps it, and with a code it would set a password '
            "without the phrase's holder", () async {
          final complete = await annaComplete();
          final kept = (await AccountPassword.db.findFirstRow(session))!;

          await expectLater(
            resetWithPhrase(
              accountsKey: true,
              totpCode: codeOf(complete.enrolment, at: now),
            ),
            refused(PasswordRefusal.wrongCredentials),
          );
          expect(
            (await AccountPassword.db.findFirstRow(session))!.toJson(),
            kept.toJson(),
          );
          expect(
            Uint8List.sublistView(kept.recoveryProofKey!),
            device.recoveryProofKey,
          );
        });

        test('proves nothing for an account that keeps no proof key (a '
            'password set up before it was kept), as for nobody', () async {
          final complete = await annaComplete();
          // UPDATE "account_password" SET "recoveryProofKey" = NULL
          await AccountPassword.db.updateWhere(
            session,
            columnValues: (t) => [t.recoveryProofKey(null)],
            where: (t) => t.authUserId.equals(anna),
          );

          await expectLater(
            resetWithPhrase(totpCode: codeOf(complete.enrolment, at: now)),
            refused(PasswordRefusal.wrongCredentials),
          );
        });

        test('takes no proof made for another instance, for an authenticator '
            'reset, or for another password than the one sent: whoever '
            'stands between swaps in nothing', () async {
          final complete = await annaComplete();
          final kept = (await AccountPassword.db.findFirstRow(session))!;
          Future<AuthSuccess> reset(
            Future<ByteData> Function(KeyProofChallenge, NewPassword) sign,
          ) => atNow(() async {
            final challenge = await endpoints.accountRecovery.beginKeyProof(
              notSignedIn(),
              address: 'anna@example.org',
            );
            final newPassword = device.newPassword();
            return await endpoints.accountRecovery.resetPassword(
              notSignedIn(),
              challenge: challenge.challenge,
              signature: await sign(challenge, newPassword),
              password: newPassword,
              totpCode: codeOf(complete.enrolment, at: now),
              instanceUrl: testInstanceUrl,
              address: 'anna@example.org',
              language: 'en',
            );
          });

          await expectLater(
            reset(
              (challenge, password) => device.sign(
                challenge,
                password: password,
                instanceUrl: 'https://learn.evil.example/',
              ),
            ),
            refused(PasswordRefusal.wrongCredentials),
          );
          await expectLater(
            reset((challenge, password) => device.sign(challenge)),
            refused(PasswordRefusal.wrongCredentials),
          );
          await expectLater(
            reset(
              (challenge, password) => device.sign(
                challenge,
                password: password.copyWith(
                  verifier: device.newPassword().verifier,
                ),
              ),
            ),
            refused(PasswordRefusal.wrongCredentials),
          );
          expect(
            (await AccountPassword.db.findFirstRow(session))!.toJson(),
            kept.toJson(),
          );
        });

        test('counts every proof as it is checked: of sign-ins begun ahead '
            'from many networks, at most 30 an hour are checked', () async {
          await annaComplete();
          final challenges = [
            for (var network = 0; network < 6; network++)
              for (var i = 0; i < 10; i++)
                await atNow(
                  () => beginPasswordSignIn(
                    session,
                    address: 'anna@example.org',
                    network: '203.0.113.$network',
                  ),
                ),
          ];
          final reasons = <PasswordRefusal>[];
          for (final challenge in challenges) {
            final answer = device.answer(
              challenge,
              privateValue: BigInt.from(4242),
            );
            try {
              await atNow(
                () => endpoints.passwordSignIn.complete(
                  notSignedIn(),
                  challenge: challenge.challenge,
                  clientValue: answer.clientValue,
                  clientProof: answer.clientProof,
                  totpCode: '000000',
                  instanceUrl: testInstanceUrl,
                  address: 'anna@example.org',
                  language: 'en',
                ),
              );
            } on PasswordRefusedException catch (refusal) {
              reasons.add(refusal.reason);
            }
          }
          expect(
            reasons.where((r) => r == PasswordRefusal.wrongCredentials),
            hasLength(30),
          );
          expect(
            reasons.where((r) => r == PasswordRefusal.tooManyAttempts),
            hasLength(30),
          );
        });

        test('counts a right password as a wrong one: the ceiling tells '
            'neither', () async {
          await annaComplete();
          Future<void> proveFrom(String network, {required bool right}) =>
              atNow(() async {
                final challenge = await beginPasswordSignIn(
                  session,
                  address: 'anna@example.org',
                  network: network,
                );
                final answer = device.answer(
                  challenge,
                  privateValue: right ? null : BigInt.from(4242),
                );
                await expectLater(
                  endpoints.passwordSignIn.complete(
                    notSignedIn(),
                    challenge: challenge.challenge,
                    clientValue: answer.clientValue,
                    clientProof: answer.clientProof,
                    totpCode: '000000',
                    instanceUrl: testInstanceUrl,
                    address: 'anna@example.org',
                    language: 'en',
                  ),
                  refused(PasswordRefusal.wrongCredentials),
                );
              });
          for (var i = 0; i < 29; i++) {
            await proveFrom('203.0.113.${i ~/ 10}', right: false);
          }
          // The right password with a wrong code: counted all the same.
          await proveFrom('198.51.100.1', right: true);
          await expectLater(
            atNow(
              () => beginPasswordSignIn(
                session,
                address: 'anna@example.org',
                network: '198.51.100.2',
              ),
            ),
            refused(PasswordRefusal.tooManyAttempts),
          );
        });

        test(
          'counts at most 5 proofs begun for an address from a network '
          'an hour; another network begins its own, and failed proofs '
          "count toward the address's ceiling as failed sign-ins do",
          () async {
            final complete = await annaComplete();
            Future<KeyProofChallenge> begin(String network) => atNow(
              () => beginKeyProof(
                session,
                address: 'anna@example.org',
                network: network,
              ),
            );
            for (var i = 0; i < 5; i++) {
              await begin('203.0.113.1');
            }
            await expectLater(
              begin('203.0.113.1'),
              refused(PasswordRefusal.tooManyAttempts),
            );
            // A proof by another key fails, and counts.
            for (var i = 0; i < 30; i++) {
              final challenge = await begin('198.51.100.${i ~/ 5}');
              final newPassword = device.newPassword();
              final signature = await device.sign(
                challenge,
                keys: await otherSigningKeys(),
                password: newPassword,
              );
              await expectLater(
                atNow(
                  () => endpoints.accountRecovery.resetPassword(
                    notSignedIn(),
                    challenge: challenge.challenge,
                    signature: signature,
                    password: newPassword,
                    totpCode: codeOf(complete.enrolment, at: now),
                    instanceUrl: testInstanceUrl,
                    address: 'anna@example.org',
                    language: 'en',
                  ),
                ),
                refused(PasswordRefusal.wrongCredentials),
              );
            }
            await expectLater(
              begin('192.0.2.9'),
              refused(PasswordRefusal.tooManyAttempts),
            );
            await expectLater(
              atNow(
                () => beginPasswordSignIn(
                  session,
                  address: 'anna@example.org',
                  network: '192.0.2.9',
                ),
              ),
              refused(PasswordRefusal.tooManyAttempts),
            );
          },
        );
      });

      group('a lost password without the phrase', () {
        Future<ResetPending> start({String codeFor = 'anna@example.org'}) =>
            atNow(() async {
              final code = await mailedCode(
                codeFor,
                purpose: EmailCodePurpose.accountReset,
              );
              return await endpoints.accountRecovery.startAccountReset(
                notSignedIn(),
                address: 'anna@example.org',
                language: 'en',
                request: code.request,
                code: code.code,
              );
            });

        Future<AuthSuccess> finish(PasswordDevice fresh) => atNow(() async {
          final code = await mailedCode(
            'anna@example.org',
            purpose: EmailCodePurpose.accountReset,
          );
          return await endpoints.accountRecovery.completeAccountReset(
            notSignedIn(),
            address: 'anna@example.org',
            request: code.request,
            code: code.code,
            setup: fresh.setup(),
          );
        });

        test(
          'is no way into an account without a password: its '
          "address's codes ask for no reset and carry out none waiting",
          () async {
            await expectLater(start(), refused(PasswordRefusal.noPassword));
            // One waiting all the same (as a row of before might), due.
            await AccountReset.db.insertRow(
              session,
              AccountReset(
                authUserId: anna,
                kind: AccountResetKind.account,
                takesEffectAt: now.subtract(const Duration(hours: 1)),
                createdAt: now.subtract(resetDelay),
              ),
            );
            await expectLater(
              finish(await PasswordDevice.make(seed: 99)),
              refused(PasswordRefusal.noPassword),
            );

            expect(await AccountPassword.db.count(session), 0);
            expect(await AccountReset.db.count(session), 1);
            expect(mailbox.notices, isEmpty);
          },
        );

        test('takes only a code asked for it: one asked for anything else '
            'does nothing, and stays as it was', () async {
          await annaComplete();
          for (final purpose in EmailCodePurpose.values.where(
            (each) => each != EmailCodePurpose.accountReset,
          )) {
            final code = await atNow(
              () => mailedCode('anna@example.org', purpose: purpose),
            );
            await expectLater(
              atNow(
                () => endpoints.accountRecovery.startAccountReset(
                  notSignedIn(),
                  address: 'anna@example.org',
                  language: 'en',
                  request: code.request,
                  code: code.code,
                ),
              ),
              refusedAsEmail(EmailSignInRefusal.codeExpired),
            );
            expect(
              await EmailCodeRequest.db.findById(session, code.request),
              isNotNull,
            );
            // Past the address's three codes an hour from one network.
            now = now.add(const Duration(hours: 1, minutes: 1));
          }
          expect(await AccountReset.db.count(session), 0);
          expect(mailbox.notices, isEmpty);
          expect(
            mailbox.codes.map((mailed) => mailed.purpose),
            containsAll([
              EmailCodePurpose.signUp,
              EmailCodePurpose.finishSetup,
              EmailCodePurpose.authenticatorReset,
              EmailCodePurpose.deletion,
            ]),
          );
        });

        test('carried out, forgets the codes refused before', () async {
          await annaComplete();
          for (var i = 0; i < 10; i++) {
            await expectLater(
              signIn(totpCode: '000000'),
              refused(PasswordRefusal.wrongCredentials),
            );
          }
          expect(await SecondFactorFailures.db.count(session), 1);
          now = now.add(const Duration(hours: 1, seconds: 1));
          await start();
          now = now.add(resetDelay);

          await finish(await PasswordDevice.make());
          expect(await SecondFactorFailures.db.count(session), 0);
        });

        test('resets the account 72 hours after a code by mail asks, with a '
            'mail at the start: new keys, no authenticator, every session '
            'ended', () async {
          final complete = await annaComplete();
          final fresh = await PasswordDevice.make(seed: 99);

          final pending = await start();
          expect(pending.takesEffectAt, now.add(resetDelay));
          expect(mailbox.notices.single.kind, AccountResetKind.account);
          await expectLater(finish(fresh), refused(PasswordRefusal.notDue));

          now = now.add(resetDelay);
          final signedIn = await finish(fresh);

          expect(signedIn.authUserId, anna);
          expect(
            await ServerSideSession.db.findById(session, annasPhone),
            isNull,
          );
          expect(await TotpAuthenticator.db.count(session), 0);
          expect(await RecoveryCode.db.count(session), 0);
          await expectLater(
            signIn(totpCode: codeOf(complete.enrolment, at: now)),
            refused(PasswordRefusal.wrongCredentials),
          );
          final again = await signIn(with_: fresh);
          expect(again.needsAuthenticator, isTrue);
          expect(
            Uint8List.sublistView(again.signingPublicKey),
            fresh.signingPublicKey,
          );
          await expectLater(finish(fresh), refused(PasswordRefusal.noReset));
          // A session (even with a code to the address) replaces neither,
          // before an authenticator is confirmed again.
          await expectLater(
            annaSetsAgain(device),
            refused(PasswordRefusal.passwordExists),
          );
          expect(
            Uint8List.sublistView(
              (await AccountPassword.db.findFirstRow(
                session,
                where: (t) => t.authUserId.equals(anna),
              ))!.verifier,
            ),
            Uint8List.sublistView(fresh.verifier),
          );
        });

        test('is called off by signing in with the password', () async {
          final complete = await annaComplete();
          await start();

          await signIn(totpCode: codeOf(complete.enrolment, at: now));

          now = now.add(resetDelay);
          await expectLater(
            finish(await PasswordDevice.make(seed: 99)),
            refused(PasswordRefusal.noReset),
          );
        });

        test('is called off by signing in with the password alone, once a '
            "reset of the authenticators took effect: the mailbox's holder "
            "can't carry it out after the owner is back", () async {
          await annaComplete();
          // Anna loses her phone: her password and a code by mail ask.
          await atNow(() async {
            final challenge = await endpoints.passwordSignIn.begin(
              notSignedIn(),
              address: 'anna@example.org',
            );
            final answer = device.answer(
              challenge,
              purpose: PasswordProofPurpose.authenticatorReset,
            );
            final code = await mailedCode(
              'anna@example.org',
              purpose: EmailCodePurpose.authenticatorReset,
            );
            await endpoints.accountRecovery.resetAuthenticator(
              notSignedIn(),
              challenge: challenge.challenge,
              clientValue: answer.clientValue,
              clientProof: answer.clientProof,
              address: 'anna@example.org',
              language: 'en',
              request: code.request,
              code: code.code,
              instanceUrl: testInstanceUrl,
            );
          });
          // An hour on, whoever reads her mail asks for the account's reset.
          now = now.add(const Duration(hours: 1));
          await start();

          // Her own reset takes effect: the password alone signs her in.
          now = now.add(resetDelay - const Duration(minutes: 59));
          expect((await signIn()).needsAuthenticator, isTrue);
          // And once more, with nothing left to carry out.
          expect((await signIn()).needsAuthenticator, isTrue);

          now = now.add(const Duration(hours: 1));
          await expectLater(
            finish(await PasswordDevice.make(seed: 99)),
            refused(PasswordRefusal.noReset),
          );
          expect(
            await AccountReset.db.count(
              session,
              where: (t) => t.kind.equals(AccountResetKind.account),
            ),
            0,
          );
        });

        test('is refused for a code to another address, and for an address '
            'without a password', () async {
          await annaSetsPassword();
          await expectLater(
            start(codeFor: 'ben@example.org'),
            refused(PasswordRefusal.noReset),
          );
          await AccountPassword.db.deleteWhere(
            session,
            where: (t) => t.authUserId.equals(anna),
          );
          await expectLater(start(), refused(PasswordRefusal.noPassword));
          expect(await AccountReset.db.count(session), 0);
          expect(mailbox.notices, isEmpty);
        });
      });

      test('deleting the person deletes their password, authenticators, '
          'recovery codes, resets and sign-ins begun', () async {
        await annaComplete();
        await atNow(
          () => endpoints.passwordSignIn.begin(
            notSignedIn(),
            address: 'anna@example.org',
          ),
        );
        await AccountReset.db.insertRow(
          session,
          AccountReset(
            authUserId: anna,
            kind: AccountResetKind.account,
            takesEffectAt: now.add(resetDelay),
            createdAt: now,
          ),
        );

        await deletePerson(session, anna);

        expect(await AccountPassword.db.count(session), 0);
        expect(await TotpAuthenticator.db.count(session), 0);
        expect(await RecoveryCode.db.count(session), 0);
        expect(await AccountReset.db.count(session), 0);
        expect(await SignInChallenge.db.count(session), 0);
      });
    },
  );
}
