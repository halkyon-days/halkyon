import 'dart:convert';
import 'dart:typed_data';

import 'package:clock/clock.dart';
import 'package:halkyone_base_server/base.dart';
import 'package:halkyone_base_server/src/passkey/webauthn.dart'
    show androidOrigin;
import 'package:serverpod/serverpod.dart';
import 'package:serverpod_auth_idp_server/core.dart';
import 'package:test/test.dart';

import '../support/fixtures.dart';
import '../support/mailbox.dart';
import '../support/password_device.dart';
import '../support/password_support.dart';
import '../support/soft_passkey.dart';
import '../test_tools/serverpod_test_tools.dart';

const AndroidApp _androidApp = (
  package: 'org.example.test',
  certificateSha256:
      '27:E2:43:FC:BD:C8:26:FF:98:AB:7D:BB:10:43:6C:98:'
      'C3:BE:A2:4B:2A:01:5E:94:E4:CF:C7:D1:FC:2A:00:6C',
  opensLinks: false,
);

/// Passkeys beside the password (ADR 0077; ADR 0084, D15), on the register:
/// what signs in, what a session alone may not, and what becomes of them.
void main() {
  withServerpod(
    'Passkeys',
    rollbackDatabase: RollbackDatabase.disabled,
    (sessionBuilder, endpoints) {
      late Session session;
      late Serverpod pod;
      late DateTime now;
      late PasswordDevice device;
      late UuidValue anna;
      late UuidValue ben;
      late UuidValue annasPhone;
      late AuthenticatorEnrolment enrolment;
      late Mailbox mailbox;

      const origin = 'http://localhost:8080';

      Future<T> atNow<T>(Future<T> Function() body) =>
          withClock(Clock(() => now), body);
      void nextStep() => now = now.add(totpPeriod);

      TestSessionBuilder notSignedIn() => sessionBuilder.copyWith(
        authentication: AuthenticationOverride.unauthenticated(),
      );
      TestSessionBuilder as(UuidValue person, UuidValue device) =>
          sessionBuilder.copyWith(
            authentication: AuthenticationOverride.authenticationInfo(
              person.uuid,
              {identified},
              authId: device.uuid,
            ),
          );
      TestSessionBuilder onPhone() => as(anna, annasPhone);

      SoftPasskey passkey({int? counter}) => SoftPasskey(
        softEs256Key(),
        rpId: 'localhost',
        origin: origin,
        counter: counter,
      );
      final seal = WrappedKeys(
        nonce: ByteData.sublistView(
          Uint8List.fromList(List.generate(24, (i) => i)),
        ),
        cipherText: ByteData.sublistView(
          Uint8List.fromList(List.generate(wrappedKeysLength, (i) => i)),
        ),
      );

      Future<OwnerProof> proof(
        PasswordProofPurpose purpose,
        List<int> digest, {
        BigInt? privateValue,
        String? totpCode,
        bool withoutCode = false,
        String instanceUrl = testInstanceUrl,
      }) async {
        nextStep();
        return await atNow(
          () async => device.ownerProof(
            await endpoints.password.beginChange(onPhone()),
            purpose: purpose,
            digest: digest,
            privateValue: privateValue,
            instanceUrl: instanceUrl,
            totpCode: withoutCode
                ? null
                : totpCode ?? codeOf(enrolment, at: now),
          ),
        );
      }

      Future<Passkey> add(
        SoftPasskey made, {
        PasskeyOptions? begun,
        String? response,
        WrappedKeys? keys,
        OwnerProof? by,
        TestSessionBuilder? from,
      }) async {
        final PasskeyOptions options =
            begun ??
            await atNow(
              () => endpoints.passkey.begin(
                onPhone(),
                instanceUrl: testInstanceUrl,
              ),
            );
        final sent =
            response ?? madeJson(made, made.make(challengeOf(options.options)));
        final sealed = keys ?? seal;
        final owners =
            by ??
            await proof(
              PasswordProofPurpose.addPasskey,
              passkeyDigest(options.ceremony, sent, sealed),
            );
        return await atNow(
          () => endpoints.passkey.add(
            from ?? onPhone(),
            ceremony: options.ceremony,
            response: sent,
            keys: sealed,
            proof: owners,
          ),
        );
      }

      Future<PasskeyOptions> beginSignIn() => atNow(
        () => endpoints.passkeySignIn.begin(
          notSignedIn(),
          instanceUrl: testInstanceUrl,
        ),
      );

      Future<PasskeySignedIn> signIn(
        SoftPasskey by, {
        PasskeyOptions? begun,
        String? response,
        UuidValue? handle,
      }) async {
        final options = begun ?? await beginSignIn();
        final sent =
            response ??
            answerJson(
              by,
              await by.answer(challengeOf(options.options)),
              userHandle: (handle ?? anna).toBytes(),
            );
        return await atNow(
          () => endpoints.passkeySignIn.complete(
            notSignedIn(),
            ceremony: options.ceremony,
            response: sent,
            instanceUrl: testInstanceUrl,
          ),
        );
      }

      Future<List<AccountPasskey>> kept() => AccountPasskey.db.find(session);

      Future<({UuidValue request, String code})> mailedCode(
        EmailCodePurpose purpose,
      ) async {
        final request = await atNow(
          () => endpoints.emailCode.sendCode(
            notSignedIn(),
            address: 'anna@example.org',
            language: 'en',
            purpose: purpose,
          ),
        );
        return (request: request, code: mailbox.codeFor('anna@example.org'));
      }

      setUp(() async {
        useBase(sessionBuilder, androidApp: _androidApp);
        session = sessionBuilder.build();
        pod = session.serverpod;
        await deleteAll(session);
        mailbox = Mailbox();
        EmailCodes.of(pod).mailer = mailbox;
        usePasswordKeys(pod, testPasswordKeys);
        now = DateTime.utc(2026, 12, 21, 12);
        device = await PasswordDevice.make();
        anna = await newPersonWithAddress(
          session,
          'anna@example.org',
          handle: 'anna',
        );
        ben = await newPersonWithAddress(
          session,
          'ben@example.org',
          handle: 'ben',
        );
        annasPhone = await signInNewDevice(session, anna);
        await atNow(() => givePassword(session, anna, device));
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
      });
      tearDown(() async {
        EmailCodes.of(pod).mailer = null;
        usePasswordKeys(pod, null);
        await deleteAll(sessionBuilder.build());
      });

      group('adding one', () {
        test('keeps it with the keys sealed under it, and it signs in: the '
            'seal as it was sent, a session of the account', () async {
          final one = passkey(counter: 3);
          final added = await add(one);
          expect(added.host, 'localhost');
          expect(added.provider, isNull);
          expect(added.lastUsedAt, isNull);

          final signedIn = await signIn(one);
          expect(signedIn.authUserId, anna);
          expect(signedIn.scopeNames, contains(identified.name));
          expect(signedIn.needsAuthenticator, isFalse);
          expect(signedIn.passkeyKeys.toJson(), seal.toJson());
          expect(
            Uint8List.sublistView(signedIn.encryptionPublicKey),
            device.encryptionPublicKey,
          );
          expect(
            Uint8List.sublistView(signedIn.signingPublicKey),
            device.signingPublicKey,
          );
          final listed = await endpoints.passkey.list(onPhone());
          expect(listed.single.id, added.id);
          expect(listed.single.lastUsedAt, now);
          expect((await kept()).single.signCount, 4);
        });

        test('asks for one that is kept with its person verified, for this '
            'host, with the PRF, those kept already excluded', () async {
          final one = passkey();
          await add(one);
          final options = jsonDecode(
            (await endpoints.passkey.begin(
              onPhone(),
              instanceUrl: testInstanceUrl,
            )).options,
          ) as Map<String, Object?>;
          expect(options['rp'], {'id': 'localhost', 'name': testAppName});
          expect(options['user'], containsPair('name', 'anna'));
          expect(options['authenticatorSelection'], {
            'residentKey': 'required',
            'requireResidentKey': true,
            'userVerification': 'required',
          });
          expect(options['excludeCredentials'], hasLength(1));
          expect(options['extensions'], {
            'prf': {
              'eval': {'first': hasLength(43)},
            },
          });
        });

        test("takes the owner's proof: refused without a code, with a wrong "
            'password, or made for something else; the passkey just made '
            'still counts after', () async {
          final one = passkey();
          final options = await atNow(
            () => endpoints.passkey.begin(
              onPhone(),
              instanceUrl: testInstanceUrl,
            ),
          );
          final response = madeJson(
            one,
            one.make(challengeOf(options.options)),
          );
          final digest = passkeyDigest(options.ceremony, response, seal);
          const purpose = PasswordProofPurpose.addPasskey;
          // Each made as it is sent: a password's challenge lapses too.
          for (final Future<OwnerProof> Function() by in [
            () => proof(purpose, digest, withoutCode: true),
            () => proof(purpose, digest, privateValue: BigInt.from(5)),
            () => proof(PasswordProofPurpose.addAuthenticator, digest),
            () => proof(purpose, const []),
            // another seal, another answer: what somebody between put in
            () => proof(
              purpose,
              passkeyDigest(
                options.ceremony,
                response,
                seal.copyWith(nonce: ByteData(24)),
              ),
            ),
            () => proof(
              purpose,
              passkeyDigest(options.ceremony, '$response ', seal),
            ),
          ]) {
            await expectLater(
              add(one, begun: options, response: response, by: await by()),
              refused(PasswordRefusal.wrongCredentials),
            );
          }
          expect(await kept(), isEmpty);
          await add(one, begun: options, response: response);
          expect(await kept(), hasLength(1));
        });

        test("refuses the PRF's output, a seal of another length and an "
            'answer that is none, before anything is spent', () async {
          final one = passkey();
          final options = await atNow(
            () => endpoints.passkey.begin(
              onPhone(),
              instanceUrl: testInstanceUrl,
            ),
          );
          final made = one.make(challengeOf(options.options));
          final leaking = madeJson(
            one,
            made,
            extensions: {
              'prf': {
                'enabled': true,
                'results': {'first': 'c2VjcmV0'},
              },
            },
          );
          for (final response in [leaking, '', '[]', '{}', 'x' * 70000]) {
            await expectLater(
              add(one, begun: options, response: response),
              refused(PasswordRefusal.invalidSetup),
            );
          }
          await expectLater(
            add(
              one,
              begun: options,
              keys: seal.copyWith(cipherText: ByteData(111)),
            ),
            refused(PasswordRefusal.invalidSetup),
          );
          await add(one, begun: options);
        });

        test('refuses an answer from another origin, a ceremony twice, '
            "lapsed, a sign-in's, or another person's", () async {
          final one = passkey();
          final elsewhere = await atNow(
            () => endpoints.passkey.begin(
              onPhone(),
              instanceUrl: testInstanceUrl,
            ),
          );
          await expectLater(
            add(
              one,
              begun: elsewhere,
              response: madeJson(
                one,
                one.make(
                  challengeOf(elsewhere.options),
                  origin: 'https://evil.example',
                ),
              ),
            ),
            refused(PasswordRefusal.passkeyRefused),
          );
          // It was taken with that answer.
          await expectLater(
            add(one, begun: elsewhere),
            refused(PasswordRefusal.challengeExpired),
          );
          final lapsing = await atNow(
            () => endpoints.passkey.begin(
              onPhone(),
              instanceUrl: testInstanceUrl,
            ),
          );
          now = now.add(passkeyCeremonyLifetime);
          await expectLater(
            add(one, begun: lapsing),
            refused(PasswordRefusal.challengeExpired),
          );
          await expectLater(
            add(one, begun: await beginSignIn()),
            refused(PasswordRefusal.challengeExpired),
          );
          final bens = await atNow(
            () => endpoints.passkey.begin(
              onPhone(),
              instanceUrl: testInstanceUrl,
            ),
          );
          await PasskeyCeremony.db.updateWhere(
            session,
            columnValues: (t) => [t.authUserId(ben)],
            where: (t) => t.id.equals(bens.ceremony),
          );
          await expectLater(
            add(one, begun: bens),
            refused(PasswordRefusal.challengeExpired),
          );
          expect(await kept(), isEmpty);
        });

        test("takes one from the app's Android origin", () async {
          final one = passkey();
          final options = await atNow(
            () => endpoints.passkey.begin(
              onPhone(),
              instanceUrl: testInstanceUrl,
            ),
          );
          await add(
            one,
            begun: options,
            response: madeJson(
              one,
              one.make(
                challengeOf(options.options),
                origin: androidOrigin(_androidApp.certificateSha256),
              ),
            ),
          );
        });

        test('refuses one kept already, and one past twenty', () async {
          final one = passkey();
          await add(one);
          await expectLater(
            add(one),
            refused(PasswordRefusal.passkeyExists),
          );
          final row = (await kept()).single;
          final last = await atNow(
            () => endpoints.passkey.begin(
              onPhone(),
              instanceUrl: testInstanceUrl,
            ),
          );
          await AccountPasskey.db.insert(session, [
            for (var i = 1; i < maxPasskeys; i++)
              AccountPasskey.fromJson({
                ...row.toJson(),
                'id': const Uuid().v7(),
                'credentialId': 'filler$i',
              }),
          ]);
          await expectLater(
            endpoints.passkey.begin(onPhone(), instanceUrl: testInstanceUrl),
            refused(PasswordRefusal.tooManyPasskeys),
          );
          // One begun before the account was full.
          await expectLater(
            add(passkey(), begun: last),
            refused(PasswordRefusal.tooManyPasskeys),
          );
        });

        test('takes a session, a password, and this instance', () async {
          await expectLater(
            endpoints.passkey.begin(
              notSignedIn(),
              instanceUrl: testInstanceUrl,
            ),
            throwsA(isA<ServerpodUnauthenticatedException>()),
          );
          await expectLater(
            endpoints.passkey.begin(
              as(ben, await signInNewDevice(session, ben)),
              instanceUrl: testInstanceUrl,
            ),
            refused(PasswordRefusal.noPassword),
          );
          for (final url in ['https://evil.example/', 'nonsense']) {
            await expectLater(
              endpoints.passkey.begin(onPhone(), instanceUrl: url),
              refused(PasswordRefusal.otherInstance),
            );
            await expectLater(
              endpoints.passkeySignIn.begin(notSignedIn(), instanceUrl: url),
              refused(PasswordRefusal.otherInstance),
            );
          }
        });
      });

      group('signing in', () {
        late SoftPasskey one;
        setUp(() async {
          one = passkey();
          await add(one);
        });

        test('names no account, and refuses alike a passkey not kept, '
            "another account's handle and another key's signature", () async {
          final options =
              jsonDecode((await beginSignIn()).options) as Map<String, Object?>;
          expect(options, isNot(contains('allowCredentials')));
          expect(options['userVerification'], 'required');

          await expectLater(
            signIn(passkey()),
            refused(PasswordRefusal.passkeyRefused),
          );
          await expectLater(
            signIn(one, handle: ben),
            refused(PasswordRefusal.passkeyRefused),
          );
          final posing = SoftPasskey(
            softEs256Key(),
            rpId: 'localhost',
            origin: origin,
            id: one.id,
          );
          await expectLater(
            signIn(posing),
            refused(PasswordRefusal.passkeyRefused),
          );
        });

        test('takes an answer once, within five minutes, and never one that '
            "carries the PRF's output", () async {
          final options = await beginSignIn();
          final answer = await one.answer(challengeOf(options.options));
          await expectLater(
            signIn(
              one,
              begun: options,
              response: answerJson(
                one,
                answer,
                userHandle: anna.toBytes(),
                extensions: {
                  'prf': {
                    'results': {'first': 'c2VjcmV0'},
                  },
                },
              ),
            ),
            refused(PasswordRefusal.invalidSetup),
          );
          final response = answerJson(
            one,
            answer,
            userHandle: anna.toBytes(),
          );
          await signIn(one, begun: options, response: response);
          await expectLater(
            signIn(one, begun: options, response: response),
            refused(PasswordRefusal.challengeExpired),
          );
          final lapsed = await beginSignIn();
          now = now.add(
            passkeyCeremonyLifetime + const Duration(seconds: 1),
          );
          await expectLater(
            signIn(one, begun: lapsed),
            refused(PasswordRefusal.challengeExpired),
          );
        });

        test('with one made for another host of the instance is '
            'refused', () async {
          await AccountPasskey.db.updateWhere(
            session,
            columnValues: (t) => [t.relyingParty('todo.example.org')],
            where: (t) => t.authUserId.equals(anna),
          );
          await expectLater(
            signIn(one),
            refused(PasswordRefusal.passkeyRefused),
          );
        });

        test('begins thirty times an hour from one network', () async {
          for (var i = 0; i < 30; i++) {
            await beginSignIn();
          }
          await expectLater(
            beginSignIn(),
            refused(PasswordRefusal.tooManyAttempts),
          );
        });

        test('calls off the resets waiting, but leaves the one that took the '
            'authenticators', () async {
          Future<void> waits(AccountResetKind kind) =>
              AccountReset.db.insertRow(
                session,
                AccountReset(
                  authUserId: anna,
                  kind: kind,
                  takesEffectAt: now.add(const Duration(days: 3)),
                  createdAt: now,
                ),
              );
          await waits(AccountResetKind.account);
          await waits(AccountResetKind.authenticator);
          expect((await signIn(one)).needsAuthenticator, isFalse);
          expect(await AccountReset.db.count(session), 0);

          await waits(AccountResetKind.authenticator);
          await TotpAuthenticator.db.deleteWhere(
            session,
            where: (t) => t.authUserId.equals(anna),
          );
          expect((await signIn(one)).needsAuthenticator, isTrue);
          expect(await AccountReset.db.count(session), 1);
        });
      });

      group('removing one', () {
        late SoftPasskey one;
        late Passkey added;
        setUp(() async {
          one = passkey();
          added = await add(one);
        });

        Future<void> remove(
          OwnerProof by, {
          UuidValue? id,
          TestSessionBuilder? from,
        }) => atNow(
          () => endpoints.passkey.remove(
            from ?? onPhone(),
            passkey: id ?? added.id,
            proof: by,
          ),
        );

        test("takes the owner's proof for it, and it signs in no "
            'more', () async {
          const purpose = PasswordProofPurpose.removePasskey;
          final digest = passkeyRemovalDigest(added.id);
          for (final by in [
            await proof(purpose, digest, withoutCode: true),
            await proof(purpose, passkeyRemovalDigest(const Uuid().v7obj())),
            await proof(PasswordProofPurpose.removeAuthenticator, digest),
          ]) {
            await expectLater(
              remove(by),
              refused(PasswordRefusal.wrongCredentials),
            );
          }
          expect(await kept(), hasLength(1));
          await remove(await proof(purpose, digest));
          expect(await endpoints.passkey.list(onPhone()), isEmpty);
          await expectLater(
            signIn(one),
            refused(PasswordRefusal.passkeyRefused),
          );
        });

        test("never reaches another person's, nor lists it", () async {
          final bens = as(ben, await signInNewDevice(session, ben));
          expect(await endpoints.passkey.list(bens), isEmpty);
          await expectLater(
            remove(
              await proof(
                PasswordProofPurpose.removePasskey,
                passkeyRemovalDigest(added.id),
              ),
              from: bens,
            ),
            refused(PasswordRefusal.unknownPasskey),
          );
          expect(await kept(), hasLength(1));
        });
      });

      test('ten wrong proofs in a row end the session', () async {
        for (var i = 1; i <= 10; i++) {
          final wrong = await proof(PasswordProofPurpose.addPasskey, const []);
          await expectLater(
            atNow(
              () => endpoints.passkey.add(
                onPhone(),
                ceremony: const Uuid().v7obj(),
                response: madeJson(passkey(), passkey().make(Uint8List(32))),
                keys: seal,
                proof: wrong,
              ),
            ),
            refused(
              i < 10
                  ? PasswordRefusal.wrongCredentials
                  : PasswordRefusal.sessionEnded,
            ),
          );
        }
        expect(
          await ServerSideSession.db.findById(session, annasPhone),
          isNull,
        );
      });

      test('go with the account, its new keys after a reset, and nothing '
          'else', () async {
        await add(passkey());
        await atNow(
          () => endpoints.passkey.begin(
            onPhone(),
            instanceUrl: testInstanceUrl,
          ),
        );
        // A reset of the account, due.
        await AccountReset.db.insertRow(
          session,
          AccountReset(
            authUserId: anna,
            kind: AccountResetKind.account,
            takesEffectAt: now.subtract(const Duration(minutes: 1)),
            createdAt: now.subtract(const Duration(days: 7)),
          ),
        );
        final code = await mailedCode(EmailCodePurpose.accountReset);
        await atNow(
          () async => await endpoints.accountRecovery.completeAccountReset(
            notSignedIn(),
            address: 'anna@example.org',
            request: code.request,
            code: code.code,
            setup: (await PasswordDevice.make(seed: 3)).setup(),
          ),
        );
        expect(await kept(), isEmpty);
        expect(await PasskeyCeremony.db.count(session), 0);
      });

      test('go with the account deleted', () async {
        await add(passkey());
        await deletePerson(session, anna);
        expect(await kept(), isEmpty);
      });
    },
  );
}
