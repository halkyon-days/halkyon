import 'package:clock/clock.dart';
import 'package:halkyone_base_server/base.dart';
import 'package:halkyone_base_server/src/password/account_resets.dart'
    show pushOutResets, resetLivesAtMost, resetWaitsAtMost;
import 'package:halkyone_base_server/src/password/passwords.dart'
    show
        beginKeyProof,
        beginPasswordSignIn,
        completePasswordSignIn,
        holdOutsCounted;
import 'package:serverpod/serverpod.dart';
import 'package:serverpod_auth_idp_server/core.dart';
import 'package:test/test.dart';

import '../support/fixtures.dart';
import '../support/mailbox.dart';
import '../support/password_device.dart';
import '../support/password_support.dart';
import '../test_tools/serverpod_test_tools.dart';

// Resets an owner can't be held out of calling off, and resets that lapse
// (ADR 0017, the full reading of 21 Oct 2026: its H1, M2 and M3).
void main() {
  withServerpod(
    'Resets',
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

      /// A code mailed to [address] for [purpose]: the request and the code.
      Future<({UuidValue request, String code})> mailedCode(
        String address, {
        EmailCodePurpose purpose = EmailCodePurpose.signUp,
      }) => atNow(() async {
        final request = await endpoints.emailCode.sendCode(
          notSignedIn(),
          address: address,
          language: 'en',
          purpose: purpose,
        );
        return (request: request, code: mailbox.codeFor(address));
      });

      /// Anna's password alone, for a change's challenge, made for
      /// confirming [authenticator] as her first.
      Future<OwnerProof> passwordAlone(UuidValue authenticator) => atNow(
        () async => device.ownerProof(
          await endpoints.password.beginChange(asAnna()),
          purpose: PasswordProofPurpose.firstAuthenticator,
          digest: authenticatorDigest(authenticator),
        ),
      );

      /// Anna: a password and a confirmed authenticator.
      Future<AuthenticatorEnrolment> annaComplete() => atNow(() async {
        final code = await mailedCode(
          'anna@example.org',
          purpose: EmailCodePurpose.firstPassword,
        );
        await endpoints.password.set(
          asAnna(),
          setup: device.setup(),
          request: code.request,
          code: code.code,
        );
        final enrolment = await endpoints.authenticator.enrol(
          asAnna(),
          name: 'Phone',
          label: 'anna@example.org',
        );
        await endpoints.authenticator.confirm(
          asAnna(),
          authenticator: enrolment.authenticator,
          code: codeOf(enrolment),
          proof: await passwordAlone(enrolment.authenticator),
        );
        nextStep();
        return enrolment;
      });

      /// A sign-in of Anna's from [network], with [totp] or none; a refusal
      /// past the address's ceiling once its push of her resets is done.
      Future<PasswordProof> signInFrom(
        String network, {
        String? totp,
        PasswordDevice? with_,
      }) => atNow(() async {
        try {
          final challenge = await beginPasswordSignIn(
            session,
            address: 'anna@example.org',
            network: network,
          );
          final answer = (with_ ?? device).answer(challenge);
          return await completePasswordSignIn(
            session,
            challenge: challenge.challenge,
            clientValue: answer.clientValue,
            clientProof: answer.clientProof,
            totpCode: totp,
            instanceUrl: testInstanceUrl,
            address: 'anna@example.org',
            language: 'en',
          );
        } finally {
          await holdOutsCounted();
        }
      });

      /// Whoever knows Anna's password and has her mailbox asks a reset of
      /// her authenticators.
      Future<ResetPending> askAuthenticatorReset() async {
        final code = await mailedCode(
          'anna@example.org',
          purpose: EmailCodePurpose.authenticatorReset,
        );
        return await atNow(() async {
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
            request: code.request,
            code: code.code,
            instanceUrl: testInstanceUrl,
          );
        });
      }

      /// Whoever has Anna's mailbox asks the reset of her account.
      Future<ResetPending> askAccountReset() async {
        final code = await mailedCode(
          'anna@example.org',
          purpose: EmailCodePurpose.accountReset,
        );
        return await atNow(
          () => endpoints.accountRecovery.startAccountReset(
            notSignedIn(),
            address: 'anna@example.org',
            language: 'en',
            request: code.request,
            code: code.code,
          ),
        );
      }

      /// Carries out the account's reset with [setup], as whoever has the
      /// mailbox does once it is due.
      Future<AuthSuccess> completeAccountReset(PasswordSetup setup) async {
        final code = await mailedCode(
          'anna@example.org',
          purpose: EmailCodePurpose.accountReset,
        );
        return await atNow(
          () => endpoints.accountRecovery.completeAccountReset(
            notSignedIn(),
            address: 'anna@example.org',
            request: code.request,
            code: code.code,
            setup: setup,
          ),
        );
      }

      /// Anna's password reset with her recovery phrase and [totp] (or
      /// [recovery]), a new password for the same keys.
      /// From [network] (5 proofs begin per address and network in an
      /// hour); the new password [elsewhere]'s, so a refusal leaves the
      /// device's as it was.
      Future<AuthSuccess> resetWithPhrase({
        String? totp,
        String? recovery,
        String network = '198.51.100.7',
        PasswordDevice? elsewhere,
      }) => atNow(() async {
        final challenge = await beginKeyProof(
          session,
          address: 'anna@example.org',
          network: network,
        );
        final newPassword = (elsewhere ?? device).newPassword();
        return await endpoints.accountRecovery.resetPassword(
          notSignedIn(),
          challenge: challenge.challenge,
          signature: await device.sign(challenge, password: newPassword),
          password: newPassword,
          totpCode: totp,
          recoveryCode: recovery,
          instanceUrl: testInstanceUrl,
          address: 'anna@example.org',
          language: 'en',
        );
      });

      Future<List<AccountReset>> resets() => AccountReset.db.find(
        session,
        where: (t) => t.authUserId.equals(anna),
        orderBy: (t) => t.kind,
      );

      group('wait while their owner is held out (H1)', () {
        test('codes made to wait push a reset of the authenticators out: '
            'whoever knows the password and has the mailbox carries out '
            'nothing while the owner is held back, and the owner calls it '
            'off once codes are taken again', () async {
          final enrolment = await annaComplete();
          final asked = await askAuthenticatorReset();
          expect(mailbox.notices, hasLength(1));
          for (var i = 0; i < 10; i++) {
            await expectLater(
              signInFrom('192.0.2.9', totp: '000000'),
              refused(PasswordRefusal.wrongCredentials),
            );
          }
          final waitEnds = mailbox.codesWait.single.until;
          // Moved on by the hour the codes wait, as it overlaps the 72.
          expect(
            (await resets()).single.takesEffectAt,
            asked.takesEffectAt.add(waitEnds.difference(now)),
          );
          // Anna, held back while codes wait: her try pushes it no less.
          nextStep();
          await expectLater(
            signInFrom('198.51.100.7', totp: codeOf(enrolment, at: now)),
            refused(PasswordRefusal.codesWait),
          );
          // When it would have taken effect, the password alone carries
          // out nothing.
          now = asked.takesEffectAt;
          await expectLater(
            signInFrom('192.0.2.10'),
            refused(PasswordRefusal.notDue),
          );
          // Codes taken again: Anna signs in, and it is called off.
          now = waitEnds.add(const Duration(minutes: 1));
          await signInFrom('198.51.100.7', totp: codeOf(enrolment, at: now));
          expect(await resets(), isEmpty);
        });

        test("the address's ceiling filled from three networks pushes the "
            "account's reset out: whoever has the mailbox completes nothing "
            'while the owner is held back', () async {
          final enrolment = await annaComplete();
          final asked = await askAccountReset();
          final wrong = await PasswordDevice.make(seed: 77);
          for (final network in ['192.0.2.1', '192.0.2.2', '192.0.2.3']) {
            for (var i = 0; i < 10; i++) {
              await expectLater(
                signInFrom(network, with_: wrong),
                refused(PasswordRefusal.wrongCredentials),
              );
            }
          }
          final heldOutAt = now;
          await expectLater(
            signInFrom('198.51.100.7', totp: codeOf(enrolment, at: now)),
            refused(PasswordRefusal.tooManyAttempts),
          );
          // Moved on by the hour the owner is held out, as it overlaps the
          // 72: every refusal of that hour counted once.
          expect(
            (await resets()).single.takesEffectAt,
            asked.takesEffectAt.add(const Duration(hours: 1)),
          );
          expect(heldOutAt, now);
          now = asked.takesEffectAt;
          final other = await PasswordDevice.make(seed: 5);
          await expectLater(
            completeAccountReset(other.setup()),
            refused(PasswordRefusal.notDue),
          );
          // The hour over, Anna signs in and calls it off.
          nextStep();
          await signInFrom('198.51.100.7', totp: codeOf(enrolment, at: now));
          expect(await resets(), isEmpty);
        });

        test('a reset carried out is never pushed: its owner, mid-way, '
            'still signs in with the password alone', () async {
          await annaComplete();
          final asked = await askAuthenticatorReset();
          now = asked.takesEffectAt;
          expect(
            (await signInFrom('198.51.100.7')).needsAuthenticator,
            isTrue,
          );
          // 29 more proofs fill the address's 30.
          final wrong = await PasswordDevice.make(seed: 77);
          for (var i = 0; i < 29; i++) {
            await expectLater(
              signInFrom('192.0.2.${i ~/ 10 + 1}', with_: wrong),
              refused(PasswordRefusal.wrongCredentials),
            );
          }
          await expectLater(
            signInFrom('198.51.100.8'),
            refused(PasswordRefusal.tooManyAttempts),
          );
          now = now.add(const Duration(hours: 1, minutes: 1));
          expect(
            (await signInFrom('198.51.100.8')).needsAuthenticator,
            isTrue,
          );
        });

        test('a reset that lapsed is never brought back by a push', () async {
          await annaComplete();
          final asked = await askAccountReset();
          now = asked.takesEffectAt.add(
            resetLapsesAfter + const Duration(minutes: 1),
          );
          final wrong = await PasswordDevice.make(seed: 77);
          for (final network in ['192.0.2.1', '192.0.2.2', '192.0.2.3']) {
            for (var i = 0; i < 10; i++) {
              await expectLater(
                signInFrom(network, with_: wrong),
                refused(PasswordRefusal.wrongCredentials),
              );
            }
          }
          await expectLater(
            signInFrom('198.51.100.7'),
            refused(PasswordRefusal.tooManyAttempts),
          );
          expect((await resets()).single.takesEffectAt, asked.takesEffectAt);
        });

        /// Someone who knows only Anna's address fills its ceiling of
        /// proofs from three networks (30 wrong passwords), then begins once
        /// more: held out, she is for the hour.
        Future<void> strangerFillsCeiling() async {
          final wrong = await PasswordDevice.make(seed: 77);
          for (final network in ['192.0.2.1', '192.0.2.2', '192.0.2.3']) {
            for (var i = 0; i < 10; i++) {
              await expectLater(
                signInFrom(network, with_: wrong),
                refused(PasswordRefusal.wrongCredentials),
              );
            }
          }
          await expectLater(
            signInFrom('192.0.2.4', with_: wrong),
            refused(PasswordRefusal.tooManyAttempts),
          );
        }

        test('a hold-out moves a reset on only by the time it overlaps: '
            'refusals within an hour already counted add nothing, and the '
            'owner still gets 72 hours outside hold-outs', () async {
          await annaComplete();
          final asked = await askAuthenticatorReset();
          // The proof asking it out of the address's hour.
          now = now.add(const Duration(hours: 1, minutes: 1));
          await strangerFillsCeiling();
          final once = (await resets()).single.takesEffectAt;
          expect(once, asked.takesEffectAt.add(const Duration(hours: 1)));
          // Ten minutes on, still within the hour: refused again, moved on
          // by the ten minutes alone.
          now = now.add(const Duration(minutes: 10));
          final wrong = await PasswordDevice.make(seed: 77);
          await expectLater(
            signInFrom('192.0.2.5', with_: wrong),
            refused(PasswordRefusal.tooManyAttempts),
          );
          expect(
            (await resets()).single.takesEffectAt,
            once.add(const Duration(minutes: 10)),
          );
        });

        test('knowing only the address, a burst every three days delays the '
            "owner's own reset by the hours it held her out (the reading of "
            'the fixes, A1)', () async {
          await annaComplete();
          // Anna lost her phone and has no recovery codes: she asks.
          final asked = await askAuthenticatorReset();
          var due = asked.takesEffectAt;
          for (var round = 0; round < 3; round++) {
            // An hour before it would take effect, the stranger bursts.
            now = due.subtract(const Duration(hours: 1));
            await strangerFillsCeiling();
            final pushed = (await resets()).single.takesEffectAt;
            expect(pushed, due.add(const Duration(hours: 1)));
            due = pushed;
          }
          // Three hours later than first told, it is Anna's.
          expect(due, asked.takesEffectAt.add(const Duration(hours: 3)));
          now = due.add(const Duration(minutes: 2));
          expect(
            (await signInFrom('198.51.100.7')).needsAuthenticator,
            isTrue,
          );
        });

        test('knowing only the address keeps no forgotten reset alive: a '
            'hold-out once it took effect moves nothing, and it lapses '
            'as ever (the reading of the fixes, A2)', () async {
          await annaComplete();
          final asked = await askAuthenticatorReset();
          now = asked.takesEffectAt.add(const Duration(days: 6));
          await strangerFillsCeiling();
          expect((await resets()).single.takesEffectAt, asked.takesEffectAt);
          now = asked.takesEffectAt.add(
            resetLapsesAfter + const Duration(minutes: 1),
          );
          // Whoever learnt the password carries out nothing.
          await expectLater(
            signInFrom('203.0.113.9'),
            refused(PasswordRefusal.wrongCredentials),
          );
          expect(
            await TotpAuthenticator.db.count(
              session,
              where: (t) => t.authUserId.equals(anna),
            ),
            1,
          );
        });

        test('knowing only the address, a hold-out kept up holds the '
            "owner's reset back 14 days after she asked at the latest: a "
            'burst then pushes it no further, and the password alone carries '
            'it out once the hour is over (the short reading, M3)', () async {
          await annaComplete();
          final askedAt = now;
          final asked = await askAuthenticatorReset();
          final latest = askedAt.add(resetWaitsAtMost);
          // Held out for 11 days less half an hour, on end.
          await atNow(
            () => pushOutResets(
              session,
              anna,
              now.add(const Duration(days: 11, minutes: -30)),
            ),
          );
          expect(
            (await resets()).single.takesEffectAt,
            latest.subtract(const Duration(minutes: 30)),
          );
          expect(asked.takesEffectAt, askedAt.add(resetDelay));
          // An hour before the latest, the stranger bursts: an hour's push
          // would pass it.
          now = latest.subtract(const Duration(hours: 1));
          await strangerFillsCeiling();
          expect((await resets()).single.takesEffectAt, latest);
          // The hour over, Anna's password alone carries it out.
          now = latest.add(const Duration(minutes: 2));
          expect(
            (await signInFrom('198.51.100.7')).needsAuthenticator,
            isTrue,
          );
        });

        test('held out for 40 days on end, a reset takes effect 14 days '
            'after it was asked and lapses a week after that as ever: '
            'never carried out, not shown, and asked again it waits anew '
            'with a new mail', () async {
          await annaComplete();
          final askedAt = now;
          final asked = await askAuthenticatorReset();
          await atNow(
            () => pushOutResets(
              session,
              anna,
              now.add(const Duration(days: 40)),
            ),
          );
          final latest = askedAt.add(resetWaitsAtMost);
          expect((await resets()).single.takesEffectAt, latest);
          // Still waiting a minute before: not due.
          now = latest.subtract(const Duration(minutes: 1));
          await expectLater(
            signInFrom('203.0.113.9'),
            refused(PasswordRefusal.notDue),
          );
          now = latest.add(resetLapsesAfter + const Duration(minutes: 1));
          await expectLater(
            signInFrom('203.0.113.9'),
            refused(PasswordRefusal.wrongCredentials),
          );
          final ways = await atNow(
            () => endpoints.account.signInWays(asAnna()),
          );
          expect(ways.authenticatorResetAt, isNull);
          expect(await resets(), isEmpty);
          final again = await askAuthenticatorReset();
          expect(again.takesEffectAt, now.add(resetDelay));
          expect(mailbox.notices, hasLength(2));
          expect(asked.takesEffectAt.isBefore(again.takesEffectAt), isTrue);
        });

        test("are shown to the owner's signed-in devices, each kind with "
            'when it takes effect, none lapsed or carried out', () async {
          await annaComplete();
          var ways = await atNow(() => endpoints.account.signInWays(asAnna()));
          expect(ways.authenticatorResetAt, isNull);
          expect(ways.accountResetAt, isNull);
          final authenticator = await askAuthenticatorReset();
          final account = await askAccountReset();
          ways = await atNow(() => endpoints.account.signInWays(asAnna()));
          expect(ways.authenticatorResetAt, authenticator.takesEffectAt);
          expect(ways.accountResetAt, account.takesEffectAt);
          // Lapsed: shown no more.
          now = account.takesEffectAt.add(
            resetLapsesAfter + const Duration(minutes: 1),
          );
          ways = await atNow(() => endpoints.account.signInWays(asAnna()));
          expect(ways.authenticatorResetAt, isNull);
          expect(ways.accountResetAt, isNull);
        });

        test("are called off by the signed-in owner's proof, even while "
            'codes wait', () async {
          final enrolment = await annaComplete();
          await askAuthenticatorReset();
          await askAccountReset();
          for (var i = 0; i < 10; i++) {
            await expectLater(
              signInFrom('192.0.2.9', totp: '000000'),
              refused(PasswordRefusal.wrongCredentials),
            );
          }
          nextStep();
          await atNow(
            () async => await endpoints.password.callOffResets(
              asAnna(),
              proof: device.ownerProof(
                await endpoints.password.beginChange(asAnna()),
                purpose: PasswordProofPurpose.callOffResets,
                totpCode: codeOf(enrolment, at: now),
              ),
            ),
          );
          expect(await resets(), isEmpty);
        });

        test(
          'are called off only with the password and a code: a session '
          'alone, a wrong password or a wrong code calls off nothing',
          () async {
            final enrolment = await annaComplete();
            await askAuthenticatorReset();
            final wrong = await PasswordDevice.make(seed: 77);
            for (final proof in <Future<OwnerProof> Function()>[
              () async => device.ownerProof(
                await endpoints.password.beginChange(asAnna()),
                purpose: PasswordProofPurpose.callOffResets,
              ),
              () async => wrong.ownerProof(
                await endpoints.password.beginChange(asAnna()),
                purpose: PasswordProofPurpose.callOffResets,
                totpCode: codeOf(enrolment, at: now),
              ),
              () async => device.ownerProof(
                await endpoints.password.beginChange(asAnna()),
                purpose: PasswordProofPurpose.callOffResets,
                totpCode: '000000',
              ),
              // Her password and a right code, for another change.
              () async => device.ownerProof(
                await endpoints.password.beginChange(asAnna()),
                purpose: PasswordProofPurpose.newRecoveryCodes,
                totpCode: codeOf(enrolment, at: now),
              ),
            ]) {
              await expectLater(
                atNow(
                  () async => await endpoints.password.callOffResets(
                    asAnna(),
                    proof: await proof(),
                  ),
                ),
                refused(PasswordRefusal.wrongCredentials),
              );
            }
            expect(await resets(), hasLength(1));
          },
        );
      });

      group("the phrase's codes count apart from the password's (M3)", () {
        test('codes waiting after the password never hold back the phrase: '
            'its owner resets the password with it and a code', () async {
          final enrolment = await annaComplete();
          for (var i = 0; i < 10; i++) {
            await expectLater(
              signInFrom('192.0.2.9', totp: '000000'),
              refused(PasswordRefusal.wrongCredentials),
            );
          }
          expect(mailbox.codesWait, hasLength(1));
          nextStep();
          final signedIn = await resetWithPhrase(
            totp: codeOf(enrolment, at: now),
          );
          expect(signedIn.authUserId, anna);
        });

        test('ten wrong codes after the phrase make its own codes wait, the '
            "password's still taken", () async {
          final enrolment = await annaComplete();
          final elsewhere = await PasswordDevice.make(seed: 31);
          for (var i = 0; i < 10; i++) {
            await expectLater(
              resetWithPhrase(
                totp: '000000',
                network: '192.0.2.$i',
                elsewhere: elsewhere,
              ),
              refused(PasswordRefusal.wrongCredentials),
            );
          }
          expect(mailbox.codesWait, hasLength(1));
          nextStep();
          await expectLater(
            resetWithPhrase(
              totp: codeOf(enrolment, at: now),
              elsewhere: elsewhere,
            ),
            refused(PasswordRefusal.codesWait),
          );
          final signedIn = await signInFrom(
            '198.51.100.7',
            totp: codeOf(enrolment, at: now),
          );
          expect(signedIn.needsAuthenticator, isFalse);
          // A code accepted clears both.
          expect(
            await SecondFactorFailures.db.count(
              session,
              where: (t) => t.authUserId.equals(anna),
            ),
            0,
          );
        });
      });

      group('lapse a week after they took effect (M2)', () {
        test('a reset of the authenticators not carried out: the password '
            'alone signs in no more, a code still does', () async {
          final enrolment = await annaComplete();
          final asked = await askAuthenticatorReset();
          now = asked.takesEffectAt.add(
            resetLapsesAfter + const Duration(minutes: 1),
          );
          await expectLater(
            signInFrom('198.51.100.7'),
            refused(PasswordRefusal.wrongCredentials),
          );
          expect(await resets(), isEmpty);
          expect(
            await TotpAuthenticator.db.count(
              session,
              where: (t) => t.authUserId.equals(anna),
            ),
            1,
          );
          final signedIn = await signInFrom(
            '198.51.100.7',
            totp: codeOf(enrolment, at: now),
          );
          expect(signedIn.needsAuthenticator, isFalse);
        });

        test('within the week, the password alone carries it out', () async {
          await annaComplete();
          final asked = await askAuthenticatorReset();
          now = asked.takesEffectAt.add(
            resetLapsesAfter - const Duration(minutes: 1),
          );
          final signedIn = await signInFrom('198.51.100.7');
          expect(signedIn.needsAuthenticator, isTrue);
        });

        test('once carried out, it never lapses: the password alone signs in '
            'until an authenticator is confirmed', () async {
          await annaComplete();
          final asked = await askAuthenticatorReset();
          now = asked.takesEffectAt;
          expect(
            (await signInFrom('198.51.100.7')).needsAuthenticator,
            isTrue,
          );
          now = now.add(resetLapsesAfter * 4);
          expect(
            (await signInFrom('198.51.100.8')).needsAuthenticator,
            isTrue,
          );
        });

        test('a reset of the account: its code a year later carries out '
            'nothing, and it can be asked again, with a new mail', () async {
          await annaComplete();
          final asked = await askAccountReset();
          now = asked.takesEffectAt.add(
            resetLapsesAfter + const Duration(minutes: 1),
          );
          final other = await PasswordDevice.make(seed: 5);
          await expectLater(
            completeAccountReset(other.setup()),
            refused(PasswordRefusal.noReset),
          );
          expect(mailbox.notices, hasLength(1));
          final again = await askAccountReset();
          expect(again.takesEffectAt, now.add(resetDelay));
          expect(mailbox.notices, hasLength(2));
          await expectLater(
            completeAccountReset(other.setup()),
            refused(PasswordRefusal.notDue),
          );
        });

        test('asked again after it lapsed, a reset of the authenticators '
            'waits anew, with a new mail', () async {
          await annaComplete();
          final asked = await askAuthenticatorReset();
          now = asked.takesEffectAt.add(
            resetLapsesAfter + const Duration(minutes: 1),
          );
          final again = await askAuthenticatorReset();
          expect(again.takesEffectAt, now.add(resetDelay));
          expect(mailbox.notices, hasLength(2));
        });

        test('are pruned, those carried out staying', () async {
          await annaComplete();
          final asked = await askAccountReset();
          await askAuthenticatorReset();
          now = asked.takesEffectAt.add(
            resetLapsesAfter + const Duration(minutes: 1),
          );
          // Bob's authenticators' reset, carried out long ago.
          final bob = await newPersonWithAddress(session, 'bob@example.org');
          await AccountReset.db.insertRow(
            session,
            AccountReset(
              authUserId: bob,
              kind: AccountResetKind.authenticator,
              takesEffectAt: DateTime.utc(2025),
              createdAt: DateTime.utc(2025),
            ),
          );
          // Carl's account reset, asked 31 days ago and moved on by
          // hold-outs past now: lapsed all the same.
          final carl = await newPersonWithAddress(
            session,
            'carl@example.org',
          );
          await AccountReset.db.insertRow(
            session,
            AccountReset(
              authUserId: carl,
              kind: AccountResetKind.account,
              takesEffectAt: now.add(const Duration(days: 5)),
              createdAt: now.subtract(
                resetLivesAtMost + const Duration(days: 1),
              ),
            ),
          );
          expect(await forgetLapsedResets(session, now: now), 3);
          expect(await resets(), isEmpty);
          expect(
            await AccountReset.db.count(
              session,
              where: (t) => t.authUserId.equals(bob),
            ),
            1,
          );
        });
      });
    },
  );
}
