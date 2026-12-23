import 'dart:async';
import 'dart:typed_data';

import 'package:clock/clock.dart';
import 'package:cryptography/cryptography.dart';
import 'package:halkyone_base_server/base.dart';
import 'package:halkyone_base_server/src/password/password_endpoint.dart'
    show changesBegunPerSession;
import 'package:halkyone_base_server/src/password/passwords.dart'
    show writeNewPassword;
import 'package:halkyone_base_server/src/register/sessions_ended.dart'
    show sessionNoticesDelivered;
import 'package:serverpod/serverpod.dart';
import 'package:serverpod_auth_idp_server/core.dart';
import 'package:test/test.dart';

import '../support/fixtures.dart';
import '../support/mailbox.dart';
import '../support/password_device.dart';
import '../support/password_support.dart';
import '../test_tools/serverpod_test_tools.dart';

final _myrmex = Uri.parse('http://todo.test:8082');

/// The members of the tests' instance, as the register tells them.
final class _Members implements MemberNotifier {
  final sessionsTold = <(Uri, UuidValue, DateTime, UuidValue?)>[];
  bool answering = true;

  /// What a member's answer waits for, as one out of reach keeps it
  /// waiting; none by default.
  Future<void>? answerAfter;

  @override
  Future<bool> accountGone(Uri member, UuidValue account) async => answering;

  @override
  Future<bool> sessionsEnded(
    Uri member,
    UuidValue account, {
    required DateTime endedBefore,
    UuidValue? keepSession,
  }) async {
    await answerAfter;
    sessionsTold.add((member, account, endedBefore, keepSession));
    return answering;
  }
}

/// Changing what keeps an account while signed in (ADR 0017, step 3): the
/// password, with the old one and a code, and the recovery phrase's
/// wrapping, with a code; and the sessions every change or reset of the
/// password ends, in every service of the instance.
void main() {
  withServerpod(
    'Changing the password',
    rollbackDatabase: RollbackDatabase.disabled,
    (sessionBuilder, endpoints) {
      late Session session;
      late Serverpod pod;
      late Mailbox mailbox;
      late _Members members;
      late PasswordDevice device;
      late DateTime now;
      late UuidValue anna;
      late UuidValue annasPhone;
      late UuidValue annasLaptop;
      late AuthenticatorEnrolment enrolment;

      Future<T> atNow<T>(Future<T> Function() body) =>
          withClock(Clock(() => now), body);
      void nextStep() => now = now.add(totpPeriod);

      TestSessionBuilder notSignedIn() => sessionBuilder.copyWith(
        authentication: AuthenticationOverride.unauthenticated(),
      );
      TestSessionBuilder onPhone() => sessionBuilder.copyWith(
        authentication: AuthenticationOverride.authenticationInfo(
          anna.uuid,
          {identified},
          authId: annasPhone.uuid,
        ),
      );
      TestSessionBuilder onLaptop() => sessionBuilder.copyWith(
        authentication: AuthenticationOverride.authenticationInfo(
          anna.uuid,
          {identified},
          authId: annasLaptop.uuid,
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

      Future<PasswordSignedIn> signIn({
        BigInt? privateValue,
        String? totpCode,
      }) => atNow(() async {
        final challenge = await endpoints.passwordSignIn.begin(
          notSignedIn(),
          address: 'anna@example.org',
        );
        final answer = device.answer(challenge, privateValue: privateValue);
        return await endpoints.passwordSignIn.complete(
          notSignedIn(),
          challenge: challenge.challenge,
          clientValue: answer.clientValue,
          clientProof: answer.clientProof,
          totpCode: totpCode ?? codeOf(enrolment, at: now),
          instanceUrl: testInstanceUrl,
          address: 'anna@example.org',
          language: 'en',
        );
      });

      /// Changes Anna's password from her phone (or [from]) to [password]
      /// (a new one by default), the old one proved by [privateValue] (hers
      /// by default) with [totpCode] (her authenticator's now by default),
      /// the proof made for [purpose] and for [provedFor] (the password
      /// sent, by default); sent as [as] where given.
      Future<void> change({
        BigInt? privateValue,
        String? totpCode,
        bool withoutCode = false,
        NewPassword? password,
        NewPassword? provedFor,
        PasswordProofPurpose purpose = PasswordProofPurpose.newPassword,
        TestSessionBuilder? from,
        TestSessionBuilder? as,
      }) => atNow(() async {
        final challenge = await endpoints.password.beginChange(
          from ?? onPhone(),
        );
        // The old password proves it: the device takes the new one's x as
        // it makes it.
        final old = privateValue ?? device.privateValue;
        final sent = password ?? device.newPassword();
        await endpoints.password.change(
          as ?? from ?? onPhone(),
          proof: device.ownerProof(
            challenge,
            purpose: purpose,
            digest: newPasswordDigest(provedFor ?? sent),
            privateValue: old,
            totpCode: withoutCode
                ? null
                : totpCode ?? codeOf(enrolment, at: now),
          ),
          password: sent,
        );
      });

      Future<Set<UuidValue>> sessionsOf(UuidValue person) async => {
        for (final row in await ServerSideSession.db.find(
          session,
          where: (t) => t.authUserId.equals(person),
        ))
          row.id!,
      };

      setUp(() async {
        useBase(sessionBuilder, accounts: HoldsRegister(members: [_myrmex]));
        session = sessionBuilder.build();
        pod = session.serverpod;
        await deleteAll(session);
        await SessionsEndedNotice.db.deleteWhere(
          session,
          where: (t) => t.id > 0,
        );
        mailbox = Mailbox();
        EmailCodes.of(pod).mailer = mailbox;
        members = _Members();
        MemberNotifier.use(pod, members);
        usePasswordKeys(pod, testPasswordKeys);
        now = DateTime.utc(2026, 10, 20, 12);
        device = await PasswordDevice.make();
        anna = await newPersonWithAddress(
          session,
          'anna@example.org',
          handle: 'anna',
        );
        annasPhone = await signInNewDevice(session, anna);
        annasLaptop = await signInNewDevice(session, anna);
        final code = await mailedCode(
          'anna@example.org',
          purpose: EmailCodePurpose.firstPassword,
        );
        await endpoints.password.set(
          onPhone(),
          setup: device.setup(),
          request: code.request,
          code: code.code,
        );
        enrolment = await endpoints.authenticator.enrol(
          onPhone(),
          name: 'Phone',
          label: 'anna@example.org',
        );
        await atNow(
          () async => await endpoints.authenticator.confirm(
            onPhone(),
            authenticator: enrolment.authenticator,
            code: codeOf(enrolment, at: now),
            proof: device.ownerProof(
              await endpoints.password.beginChange(onPhone()),
              purpose: PasswordProofPurpose.firstAuthenticator,
              digest: authenticatorDigest(enrolment.authenticator),
            ),
          ),
        );
        nextStep();
      });
      tearDown(() async {
        EmailCodes.of(pod).mailer = null;
        MemberNotifier.use(pod, null);
        usePasswordKeys(pod, null);
        final cleanup = sessionBuilder.build();
        await SessionsEndedNotice.db.deleteWhere(
          cleanup,
          where: (t) => t.id > 0,
        );
        await deleteAll(cleanup);
      });

      group('the password', () {
        test('changes with the old one and a code, the keys staying, every '
            'other session ending here and at the members', () async {
          final before = (await AccountPassword.db.findFirstRow(
            session,
            where: (t) => t.authUserId.equals(anna),
          ))!;
          final old = device.privateValue;

          await change();

          nextStep();
          final signedIn = await signIn();
          expect(signedIn.authUserId, anna);
          nextStep();
          await expectLater(
            signIn(privateValue: old),
            refused(PasswordRefusal.wrongCredentials),
          );
          final after = (await AccountPassword.db.findFirstRow(
            session,
            where: (t) => t.authUserId.equals(anna),
          ))!;
          expect(
            Uint8List.sublistView(after.encryptionPublicKey),
            Uint8List.sublistView(before.encryptionPublicKey),
          );
          expect(
            Uint8List.sublistView(after.recoveryKeysCipherText),
            Uint8List.sublistView(before.recoveryKeysCipherText),
          );
          // The phone that changed it stays; the laptop is signed out; the
          // sign-in since is a session of its own.
          final sessions = await sessionsOf(anna);
          expect(sessions, contains(annasPhone));
          expect(sessions, isNot(contains(annasLaptop)));
          await sessionNoticesDelivered();
          final (member, account, endedBefore, kept) =
              members.sessionsTold.first;
          expect(member, _myrmex);
          expect(account, anna);
          expect(endedBefore, DateTime.utc(2026, 10, 20, 12, 0, 30));
          expect(kept, annasPhone);
          expect(await SessionsEndedNotice.db.count(session), 0);
        });

        test('is refused alike for a wrong old password, a missing or wrong '
            "code, and another person's proof, nothing changing", () async {
          final kept = Uint8List.sublistView(
            (await AccountPassword.db.findFirstRow(
              session,
              where: (t) => t.authUserId.equals(anna),
            ))!.verifier,
          );
          final mine = device.privateValue;

          await expectLater(
            change(privateValue: BigInt.from(4242)),
            refused(PasswordRefusal.wrongCredentials),
          );
          device.privateValue = mine;
          await expectLater(
            change(withoutCode: true),
            refused(PasswordRefusal.wrongCredentials),
          );
          device.privateValue = mine;
          await expectLater(
            change(totpCode: '000000'),
            refused(PasswordRefusal.wrongCredentials),
          );
          device.privateValue = mine;
          final ben = await newPersonWithAddress(session, 'ben@example.org');
          final bensLaptop = await signInNewDevice(session, ben);
          await expectLater(
            change(
              as: sessionBuilder.copyWith(
                authentication: AuthenticationOverride.authenticationInfo(
                  ben.uuid,
                  {identified},
                  authId: bensLaptop.uuid,
                ),
              ),
            ),
            refused(PasswordRefusal.wrongCredentials),
          );
          device.privateValue = mine;
          // Her password and a right code, made for another new password
          // than the one sent, or for another change: whoever stands between
          // swaps in a password of their own nowhere.
          final another = (await PasswordDevice.make(seed: 51)).newPassword();
          await expectLater(
            change(provedFor: another),
            refused(PasswordRefusal.wrongCredentials),
          );
          device.privateValue = mine;
          await expectLater(
            change(purpose: PasswordProofPurpose.newRecoveryCodes),
            refused(PasswordRefusal.wrongCredentials),
          );
          device.privateValue = mine;
          await expectLater(
            change(
              password: device.newPassword().copyWith(salt: ByteData(3)),
            ),
            refused(PasswordRefusal.invalidSetup),
          );

          expect(
            Uint8List.sublistView(
              (await AccountPassword.db.findFirstRow(
                session,
                where: (t) => t.authUserId.equals(anna),
              ))!.verifier,
            ),
            kept,
          );
          expect(await sessionsOf(anna), {annasPhone, annasLaptop});
          await sessionNoticesDelivered();
          expect(members.sessionsTold, isEmpty);
        });

        test("is held back by no stranger's wrong passwords for the "
            "owner's address", () async {
          for (var i = 0; i < 30; i++) {
            await atNow(() async {
              final challenge = await endpoints.passwordSignIn.begin(
                notSignedIn(),
                address: 'anna@example.org',
              );
              // From many networks, as a stranger would.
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
                  address: 'anna@example.org',
                  language: 'en',
                ),
                refused(PasswordRefusal.wrongCredentials),
              );
            });
            if (i % 10 == 9) {
              // Past a network's ten an hour: the next hour, from scratch.
              now = now.add(const Duration(minutes: 1));
              await RateLimitedRequestAttempt.db.deleteWhere(
                session,
                where: (t) => t.source.equals('begins_per_address_and_network'),
              );
            }
          }
          await change();
        });

        test("takes a change's challenge alone, and a sign-in takes none of "
            'those', () async {
          final signInChallenge = await atNow(
            () => endpoints.passwordSignIn.begin(
              notSignedIn(),
              address: 'anna@example.org',
            ),
          );
          await expectLater(
            atNow(
              () => endpoints.password.change(
                onPhone(),
                proof: device.ownerProof(
                  signInChallenge,
                  purpose: PasswordProofPurpose.newPassword,
                  totpCode: codeOf(enrolment, at: now),
                ),
                password: device.newPassword(),
              ),
            ),
            refused(PasswordRefusal.challengeExpired),
          );
          final changeChallenge = await atNow(
            () => endpoints.password.beginChange(onPhone()),
          );
          await expectLater(
            atNow(() async {
              final answer = device.answer(changeChallenge);
              await endpoints.passwordSignIn.complete(
                notSignedIn(),
                challenge: changeChallenge.challenge,
                clientValue: answer.clientValue,
                clientProof: answer.clientProof,
                totpCode: codeOf(enrolment, at: now),
                instanceUrl: testInstanceUrl,
                address: 'anna@example.org',
                language: 'en',
              );
            }),
            refused(PasswordRefusal.challengeExpired),
          );
        });

        test("a session's wrong proofs count for it alone: the tenth in a "
            "row ends it, the account's codes never waiting, the owner's "
            'other sessions changing as before', () async {
          // Another device's new password: refused changes leave Anna's.
          final other = await PasswordDevice.make();
          for (var i = 0; i < 9; i++) {
            await expectLater(
              change(totpCode: '000000', password: other.newPassword()),
              refused(PasswordRefusal.wrongCredentials),
            );
          }
          await expectLater(
            change(
              privateValue: BigInt.from(4242),
              password: other.newPassword(),
            ),
            refused(PasswordRefusal.sessionEnded),
          );
          expect(await sessionsOf(anna), {annasLaptop});
          // A proof sent on by the ended session is refused all the same.
          await expectLater(
            change(password: other.newPassword()),
            refused(PasswordRefusal.sessionEnded),
          );
          expect(await SecondFactorFailures.db.count(session), 0);
          expect(mailbox.codesWait, isEmpty);

          nextStep();
          await change(from: onLaptop());
        });

        group('a session ended for its wrong proofs leaves its owner a '
            'warning', () {
          /// Sends ten wrong proofs from Anna's phone, the tenth ending its
          /// session; the moment it ended.
          Future<DateTime> endPhone() async {
            final other = await PasswordDevice.make();
            for (var i = 0; i < 9; i++) {
              await expectLater(
                change(totpCode: '000000', password: other.newPassword()),
                refused(PasswordRefusal.wrongCredentials),
              );
            }
            await expectLater(
              change(totpCode: '000000', password: other.newPassword()),
              refused(PasswordRefusal.sessionEnded),
            );
            return now;
          }

          Future<DateTime?> warningOn(TestSessionBuilder device) async =>
              (await endpoints.account.signInWays(
                device,
              )).sessionEndedForProofsAt;

          test('which her sign-in ways and her next sign-in tell, with when, '
              'until she dismisses it', () async {
            expect(await warningOn(onLaptop()), isNull);
            // Her tablet, signed in before (at the tests' time).
            final tablet = await atNow(() => signInNewDevice(session, anna));
            final ended = await endPhone();

            expect(await warningOn(onLaptop()), ended);
            nextStep();
            expect((await signIn()).sessionEndedForProofsAt, ended);
            // Told, not dismissed: it stays until she says so.
            expect(await warningOn(onLaptop()), ended);

            // Her tablet's session is older than the warning: it dismisses
            // nothing (the full reading's L1: another session of a stolen
            // device would dismiss it). Signed in again, it does.
            await expectLater(
              endpoints.password.dismissSessionEndedWarning(
                sessionBuilder.copyWith(
                  authentication: AuthenticationOverride.authenticationInfo(
                    anna.uuid,
                    {},
                    authId: tablet.uuid,
                  ),
                ),
              ),
              refused(PasswordRefusal.signedInBefore),
            );
            expect(await warningOn(onLaptop()), ended);
            final newLaptop = await atNow(
              () => signInNewDevice(session, anna),
            );
            await endpoints.password.dismissSessionEndedWarning(
              sessionBuilder.copyWith(
                authentication: AuthenticationOverride.authenticationInfo(
                  anna.uuid,
                  {},
                  authId: newLaptop.uuid,
                ),
              ),
            );
            expect(await warningOn(onLaptop()), isNull);
            nextStep();
            expect((await signIn()).sessionEndedForProofsAt, isNull);
          });

          test('which a new password clears', () async {
            await endPhone();
            nextStep();
            await change(from: onLaptop());
            expect(await warningOn(onLaptop()), isNull);
          });

          test('which nobody else reads or dismisses, nor anyone signed '
              'out', () async {
            final ended = await endPhone();
            final bert = await newPersonWithAddress(
              session,
              'bert@example.org',
            );
            final bertsPhone = await signInNewDevice(session, bert);
            final asBert = sessionBuilder.copyWith(
              authentication: AuthenticationOverride.authenticationInfo(
                bert.uuid,
                {},
                authId: bertsPhone.uuid,
              ),
            );

            expect(await warningOn(asBert), isNull);
            await endpoints.password.dismissSessionEndedWarning(asBert);
            await expectLater(
              endpoints.password.dismissSessionEndedWarning(notSignedIn()),
              throwsA(isA<ServerpodUnauthenticatedException>()),
            );
            expect(await warningOn(onLaptop()), ended);
          });
        });

        test('a proof accepted clears the count: wrong ones before it never '
            'add up to ten with those after', () async {
          final other = await PasswordDevice.make();
          for (var i = 0; i < 9; i++) {
            await expectLater(
              change(totpCode: '000000', password: other.newPassword()),
              refused(PasswordRefusal.wrongCredentials),
            );
          }
          nextStep();
          await change(password: other.newPassword());
          device = other;
          for (var i = 0; i < 9; i++) {
            await expectLater(
              change(totpCode: '000000'),
              refused(PasswordRefusal.wrongCredentials),
            );
          }
          expect(await sessionsOf(anna), contains(annasPhone));
        });

        test('whoever knows the password holds the signed-in owner out of '
            "nothing: codes waiting after wrong ones at sign-in don't hold "
            'back a change, which forgets them', () async {
          // The third reading's second finding: ten wrong codes at sign-in.
          for (var i = 0; i < 10; i++) {
            await expectLater(
              signIn(totpCode: '000000'),
              refused(PasswordRefusal.wrongCredentials),
            );
          }
          expect(mailbox.codesWait, hasLength(1));
          expect(await SecondFactorFailures.db.count(session), 1);

          await change();

          expect(await SecondFactorFailures.db.count(session), 0);
        });

        test('beginning changes counts nothing against the owner: a session '
            'spending its own begins holds back no other session', () async {
          // The third reading's third finding: ten begun an hour per account
          // let a stolen session keep its owner from changing anything.
          // One went on confirming the first authenticator, in setUp.
          for (var i = 1; i < changesBegunPerSession; i++) {
            await atNow(() => endpoints.password.beginChange(onPhone()));
          }
          await expectLater(
            atNow(() => endpoints.password.beginChange(onPhone())),
            refused(PasswordRefusal.tooManyAttempts),
          );

          await change(from: onLaptop());
        });

        test('is begun only by someone with a password', () async {
          final ben = await newPersonWithAddress(session, 'ben@example.org');
          final bensLaptop = await signInNewDevice(session, ben);

          await expectLater(
            endpoints.password.beginChange(
              sessionBuilder.copyWith(
                authentication: AuthenticationOverride.authenticationInfo(
                  ben.uuid,
                  {},
                  authId: bensLaptop.uuid,
                ),
              ),
            ),
            refused(PasswordRefusal.noPassword),
          );
        });

        test('is done without waiting for the members: one out of reach '
            "holds no change up (the full reading's L5)", () async {
          final reached = Completer<void>();
          members.answerAfter = reached.future;
          await change();
          expect(members.sessionsTold, isEmpty);
          reached.complete();
          await sessionNoticesDelivered();
          expect(members.sessionsTold, hasLength(1));
          expect(await SessionsEndedNotice.db.count(session), 0);
        });

        test('tells a member that missed it again, hourly, until it '
            'confirms', () async {
          members.answering = false;
          await change();
          await sessionNoticesDelivered();
          expect(await SessionsEndedNotice.db.count(session), 1);

          members.answering = true;
          expect(await deliverSessionNotices(session), 1);
          expect(await SessionsEndedNotice.db.count(session), 0);
        });
      });

      group('the recovery phrase', () {
        final fresh = WrappedKeys(
          nonce: ByteData(24),
          cipherText: ByteData(wrappedKeysLength),
        );
        // The new phrase's proof key.
        late SimpleKeyPair freshProof;
        late ByteData freshProofKey;

        setUp(() async {
          freshProof = await Ed25519().newKeyPairFromSeed(List.filled(32, 3));
          freshProofKey = ByteData.sublistView(
            Uint8List.fromList((await freshProof.extractPublicKey()).bytes),
          );
        });

        /// Gives Anna's keys a new phrase's wrapping ([fresh]) from her
        /// phone, the old password proved by [privateValue] (hers by
        /// default) or a made-up proof ([withoutProof]), with [totpCode] (her
        /// authenticator's now by default), the proof made for [purpose]
        /// and for [provedFor] (the wrapping and proof key sent, by
        /// default).
        Future<void> newPhrase({
          BigInt? privateValue,
          bool withoutProof = false,
          String? totpCode,
          bool withoutCode = false,
          WrappedKeys? recoveryKeys,
          ByteData? recoveryProofKey,
          ({WrappedKeys keys, ByteData proofKey})? provedFor,
          PasswordProofPurpose purpose = PasswordProofPurpose.newPhrase,
          TestSessionBuilder? as,
        }) => atNow(() async {
          final challenge = await endpoints.password.beginChange(onPhone());
          final keys = recoveryKeys ?? fresh;
          final proofKey = recoveryProofKey ?? freshProofKey;
          final proof = device.ownerProof(
            challenge,
            purpose: purpose,
            digest: newPhraseDigest(
              provedFor?.keys ?? keys,
              provedFor?.proofKey ?? proofKey,
            ),
            privateValue: privateValue,
            totpCode: withoutCode
                ? null
                : totpCode ?? codeOf(enrolment, at: now),
          );
          await endpoints.password.setRecoveryKeys(
            as ?? onPhone(),
            proof: withoutProof
                ? proof.copyWith(clientProof: ByteData(32))
                : proof,
            recoveryKeys: keys,
            recoveryProofKey: proofKey,
          );
        });

        Future<WrappedKeys> wrapping() async =>
            (await endpoints.accountRecovery.beginKeyProof(
              notSignedIn(),
              address: 'anna@example.org',
            )).recoveryKeys;

        /// Whether a reset of the password with the phrase takes [keys]'
        /// signature as its proof.
        Future<bool> proves(SimpleKeyPair keys) async {
          final proof = await endpoints.accountRecovery.beginKeyProof(
            notSignedIn(),
            address: 'anna@example.org',
          );
          nextStep();
          final newPassword = device.newPassword();
          final signature = await device.sign(
            proof,
            keys: keys,
            password: newPassword,
          );
          try {
            await atNow(
              () => endpoints.accountRecovery.resetPassword(
                notSignedIn(),
                challenge: proof.challenge,
                signature: signature,
                password: newPassword,
                totpCode: codeOf(enrolment, at: now),
                instanceUrl: testInstanceUrl,
                address: 'anna@example.org',
                language: 'en',
              ),
            );
            return true;
          } on PasswordRefusedException catch (refusal) {
            expect(refusal.reason, PasswordRefusal.wrongCredentials);
            return false;
          }
        }

        test('takes new wrapped keys and a proof key with the old password '
            "and a code: the old phrase's wrapping goes, and its proof key "
            'proves nothing any more', () async {
          final old = device.proofKeys;
          await newPhrase();

          expect((await wrapping()).toJson(), fresh.toJson());
          expect(await proves(old), isFalse);
          expect(await proves(freshProof), isTrue);
        });

        test('and a change of password made from the row as it was before '
            'each write their own columns alone: neither undoes the '
            'other', () async {
          final before = (await AccountPassword.db.findFirstRow(
            session,
            where: (t) => t.authUserId.equals(anna),
          ))!;
          await newPhrase();
          final newPassword = device.newPassword();

          await writeNewPassword(session, before, newPassword);

          final after = (await AccountPassword.db.findFirstRow(
            session,
            where: (t) => t.authUserId.equals(anna),
          ))!;
          expect(
            WrappedKeys(
              nonce: after.recoveryKeysNonce,
              cipherText: after.recoveryKeysCipherText,
            ).toJson(),
            fresh.toJson(),
          );
          expect(
            Uint8List.sublistView(after.recoveryProofKey!),
            Uint8List.sublistView(freshProofKey),
          );
          expect(
            Uint8List.sublistView(after.verifier),
            Uint8List.sublistView(newPassword.verifier),
          );
        });

        test("is refused alike without the password's proof, for a wrong "
            "one, another person's, and a missing or wrong code, keeping "
            'the wrapping', () async {
          // A session and a code alone: whoever holds a phone signed in with
          // its authenticator would otherwise set a phrase of their own, and
          // with it a new password.
          await expectLater(
            newPhrase(withoutProof: true),
            refused(PasswordRefusal.wrongCredentials),
          );
          await expectLater(
            newPhrase(privateValue: BigInt.from(4242)),
            refused(PasswordRefusal.wrongCredentials),
          );
          await expectLater(
            newPhrase(withoutCode: true),
            refused(PasswordRefusal.wrongCredentials),
          );
          await expectLater(
            newPhrase(totpCode: '000000'),
            refused(PasswordRefusal.wrongCredentials),
          );
          // Her password and a right code, made for another wrapping or
          // proof key than the ones sent, or for another change: whoever
          // stands between swaps in a phrase of their own nowhere.
          await expectLater(
            newPhrase(
              provedFor: (
                keys: WrappedKeys(
                  nonce: ByteData.sublistView(Uint8List(24)..[0] = 1),
                  cipherText: ByteData(wrappedKeysLength),
                ),
                proofKey: freshProofKey,
              ),
            ),
            refused(PasswordRefusal.wrongCredentials),
          );
          await expectLater(
            newPhrase(provedFor: (keys: fresh, proofKey: ByteData(32))),
            refused(PasswordRefusal.wrongCredentials),
          );
          await expectLater(
            newPhrase(purpose: PasswordProofPurpose.newPassword),
            refused(PasswordRefusal.wrongCredentials),
          );
          final ben = await newPersonWithAddress(session, 'ben@example.org');
          final bensLaptop = await signInNewDevice(session, ben);
          await expectLater(
            newPhrase(
              as: sessionBuilder.copyWith(
                authentication: AuthenticationOverride.authenticationInfo(
                  ben.uuid,
                  {identified},
                  authId: bensLaptop.uuid,
                ),
              ),
            ),
            refused(PasswordRefusal.wrongCredentials),
          );
          await expectLater(
            newPhrase(
              recoveryKeys: WrappedKeys(
                nonce: ByteData(24),
                cipherText: ByteData(8),
              ),
            ),
            refused(PasswordRefusal.invalidSetup),
          );
          await expectLater(
            newPhrase(recoveryProofKey: ByteData(31)),
            refused(PasswordRefusal.invalidSetup),
          );

          expect(
            (await wrapping()).toJson(),
            device.recoveryKeys.toJson(),
          );
        });
      });

      group('deleting the account', () {
        /// Deletes Anna's account from her phone, with the password's proof
        /// (hers by default, by [privateValue] otherwise, none [withoutProof])
        /// and [totpCode] (her authenticator's now by default), bound to
        /// [instanceUrl] and made for [purpose].
        Future<void> delete({
          BigInt? privateValue,
          String? totpCode,
          bool withoutCode = false,
          bool withoutProof = false,
          String instanceUrl = testInstanceUrl,
          PasswordProofPurpose purpose = PasswordProofPurpose.deleteAccount,
        }) => atNow(() async {
          if (withoutProof) {
            return await endpoints.account.delete(onPhone());
          }
          final challenge = await endpoints.password.beginChange(onPhone());
          final answer = device.answer(
            challenge,
            privateValue: privateValue,
            instanceUrl: instanceUrl,
            purpose: purpose,
          );
          await endpoints.account.delete(
            onPhone(),
            proof: DeletionProof(
              challenge: challenge.challenge,
              clientValue: answer.clientValue,
              clientProof: answer.clientProof,
              totpCode: withoutCode
                  ? null
                  : totpCode ?? codeOf(enrolment, at: now),
              instanceUrl: testInstanceUrl,
            ),
          );
        });

        test(
          'takes the password and a code, as a change does: a session '
          "alone, or with a phone's authenticator, deletes nothing",
          () async {
            await expectLater(
              delete(withoutProof: true),
              refused(PasswordRefusal.wrongCredentials),
            );
            await expectLater(
              delete(withoutCode: true),
              refused(PasswordRefusal.wrongCredentials),
            );
            await expectLater(
              delete(privateValue: BigInt.from(4242)),
              refused(PasswordRefusal.wrongCredentials),
            );
            await expectLater(
              delete(totpCode: '000000'),
              refused(PasswordRefusal.wrongCredentials),
            );
            await expectLater(
              delete(instanceUrl: 'https://learn.evil.example/'),
              refused(PasswordRefusal.wrongCredentials),
            );
            // Her password and a right code, made for new recovery codes
            // (or any other change): nobody between turns it into a
            // deletion.
            for (final purpose in [
              PasswordProofPurpose.newRecoveryCodes,
              PasswordProofPurpose.newPassword,
            ]) {
              await expectLater(
                delete(purpose: purpose),
                refused(PasswordRefusal.wrongCredentials),
                reason: purpose.name,
              );
            }
            expect(await AuthUser.db.findById(session, anna), isNotNull);
            expect(await AccountPassword.db.count(session), 1);

            nextStep();
            await delete();

            expect(await AuthUser.db.findById(session, anna), isNull);
            expect(await AccountPassword.db.count(session), 0);
          },
        );

        test(
          'of an account whose setup never finished takes the password and a '
          'code by mail asked for deleting, nothing less, nor one asked for '
          'anything else',
          () async {
            final ben = await newPersonWithAddress(
              session,
              'ben@example.org',
              handle: 'ben',
            );
            final bensLaptop = await signInNewDevice(session, ben);
            final bens = await PasswordDevice.make(seed: 7);
            TestSessionBuilder asBen() => sessionBuilder.copyWith(
              authentication: AuthenticationOverride.authenticationInfo(
                ben.uuid,
                {identified},
                authId: bensLaptop.uuid,
              ),
            );
            final setUp = await mailedCode(
              'ben@example.org',
              purpose: EmailCodePurpose.firstPassword,
            );
            await endpoints.password.set(
              asBen(),
              setup: bens.setup(),
              request: setUp.request,
              code: setUp.code,
            );
            Future<void> deleteBen({
              EmailCodePurpose? mailedFor,
              String? totpCode,
            }) => atNow(() async {
              final mailed = mailedFor == null
                  ? null
                  : await mailedCode('ben@example.org', purpose: mailedFor);
              final challenge = await endpoints.password.beginChange(asBen());
              final answer = bens.answer(
                challenge,
                purpose: PasswordProofPurpose.deleteAccount,
              );
              await endpoints.account.delete(
                asBen(),
                proof: DeletionProof(
                  challenge: challenge.challenge,
                  clientValue: answer.clientValue,
                  clientProof: answer.clientProof,
                  totpCode: totpCode,
                  request: mailed?.request,
                  code: mailed?.code,
                  instanceUrl: testInstanceUrl,
                ),
              );
            });

            await expectLater(
              deleteBen(),
              refused(PasswordRefusal.wrongCredentials),
            );
            // A TOTP code, once the password proved right: no authenticator
            // to check it against.
            await expectLater(
              deleteBen(totpCode: '123456'),
              refused(PasswordRefusal.setupIncomplete),
            );
            await expectLater(
              deleteBen(mailedFor: EmailCodePurpose.signUp),
              refusedAsEmail(EmailSignInRefusal.codeExpired),
            );
            expect(await AuthUser.db.findById(session, ben), isNotNull);

            await deleteBen(mailedFor: EmailCodePurpose.deletion);
            expect(await AuthUser.db.findById(session, ben), isNull);
          },
        );

        test(
          'once the reset of the authenticators took effect, takes the '
          'password and a code by mail asked for deleting',
          () async {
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
            // Before it takes effect, the second factor works: no code
            // from it, no deleting.
            await expectLater(
              delete(withoutCode: true),
              refused(PasswordRefusal.wrongCredentials),
            );
            now = now.add(resetDelay);

            await atNow(() async {
              final mailed = await mailedCode(
                'anna@example.org',
                purpose: EmailCodePurpose.deletion,
              );
              final challenge = await endpoints.password.beginChange(
                onPhone(),
              );
              final answer = device.answer(
                challenge,
                purpose: PasswordProofPurpose.deleteAccount,
              );
              await endpoints.account.delete(
                onPhone(),
                proof: DeletionProof(
                  challenge: challenge.challenge,
                  clientValue: answer.clientValue,
                  clientProof: answer.clientProof,
                  request: mailed.request,
                  code: mailed.code,
                  instanceUrl: testInstanceUrl,
                ),
              );
            });
            expect(await AuthUser.db.findById(session, anna), isNull);
          },
        );

        test(
          'with the reset of the authenticators taken effect but not carried '
          'out, takes a TOTP code from them too, as the app learns from '
          'the ways in',
          () async {
            // The third reading's fourth finding: the app offered a code
            // field there, which the instance refused.
            await AccountReset.db.insertRow(
              session,
              AccountReset(
                authUserId: anna,
                kind: AccountResetKind.authenticator,
                takesEffectAt: now.subtract(const Duration(hours: 1)),
                createdAt: now.subtract(const Duration(hours: 73)),
              ),
            );
            final ways = await atNow(
              () => endpoints.account.signInWays(onPhone()),
            );
            expect(ways.authenticator, isTrue);
            expect(ways.secondFactorWorks, isFalse);

            await delete();

            expect(await AuthUser.db.findById(session, anna), isNull);
          },
        );

        test('a second factor works while nothing was reset', () async {
          expect(
            (await endpoints.account.signInWays(onPhone())).secondFactorWorks,
            isTrue,
          );
        });

        test(
          'of an anonymous account left from before takes its session '
          'alone, as the app deletes it (ADR 0020, D25)',
          () async {
            final ben = await newAnonymousPerson(session);
            final bensLaptop = await signInNewDevice(session, ben);

            await endpoints.account.delete(
              sessionBuilder.copyWith(
                authentication: AuthenticationOverride.authenticationInfo(
                  ben.uuid,
                  {},
                  authId: bensLaptop.uuid,
                ),
              ),
            );

            expect(await AuthUser.db.findById(session, ben), isNull);
          },
        );
      });

      group('a reset', () {
        test('of the password with the phrase ends the sessions at the '
            'members too, the new session made after', () async {
          final proof = await endpoints.accountRecovery.beginKeyProof(
            notSignedIn(),
            address: 'anna@example.org',
          );
          final newPassword = device.newPassword();
          final signature = await device.sign(proof, password: newPassword);
          final signedIn = await atNow(
            () => endpoints.accountRecovery.resetPassword(
              notSignedIn(),
              challenge: proof.challenge,
              signature: signature,
              password: newPassword,
              totpCode: codeOf(enrolment, at: now),
              instanceUrl: testInstanceUrl,
              address: 'anna@example.org',
              language: 'en',
            ),
          );

          expect(signedIn.authUserId, anna);
          final sessions = await sessionsOf(anna);
          expect(sessions, hasLength(1));
          expect(sessions, isNot(contains(annasPhone)));
          expect(sessions, isNot(contains(annasLaptop)));
          await sessionNoticesDelivered();
          expect(members.sessionsTold.single.$2, anna);
          expect(members.sessionsTold.single.$4, isNull);
        });

        test('not due says when it takes effect', () async {
          final start = await mailedCode(
            'anna@example.org',
            purpose: EmailCodePurpose.accountReset,
          );
          final pending = await atNow(
            () => endpoints.accountRecovery.startAccountReset(
              notSignedIn(),
              address: 'anna@example.org',
              language: 'en',
              request: start.request,
              code: start.code,
            ),
          );
          final complete = await mailedCode(
            'anna@example.org',
            purpose: EmailCodePurpose.accountReset,
          );
          final fresh = await PasswordDevice.make(seed: 99);
          await expectLater(
            atNow(
              () => endpoints.accountRecovery.completeAccountReset(
                notSignedIn(),
                address: 'anna@example.org',
                request: complete.request,
                code: complete.code,
                setup: fresh.setup(),
              ),
            ),
            throwsA(
              isA<PasswordRefusedException>()
                  .having((e) => e.reason, 'reason', PasswordRefusal.notDue)
                  .having(
                    (e) => e.takesEffectAt,
                    'takesEffectAt',
                    pending.takesEffectAt,
                  ),
            ),
          );
        });
      });
    },
  );
}
