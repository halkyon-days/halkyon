import 'dart:convert';
import 'dart:typed_data';

import 'package:clock/clock.dart';
import 'package:halkyone_base_server/base.dart';
import 'package:halkyone_base_server/src/register/deletion_notices.dart';
import 'package:halkyone_base_server/src/register/instance_api.dart';
import 'package:halkyone_base_server/src/register/register_protocol.dart';
import 'package:halkyone_base_server/src/register/remote_register.dart';
import 'package:halkyone_base_server/src/register/sessions_ended.dart'
    show sessionNoticesDelivered;
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:serverpod/serverpod.dart';
import 'package:serverpod_auth_idp_server/core.dart';
import 'package:test/test.dart';

import '../support/fixtures.dart';
import '../support/password_device.dart';
import '../test_tools/serverpod_test_tools.dart';

const _secret = 'a shared secret only the instance knows';
final _myrmex = Uri.parse('http://todo.test:8082');
final _train = Uri.parse('http://train.test:8082');

/// Keeps every code mailed, in place of a mail service.
final class _Mailbox implements CodeMailer {
  final sent = <({String to, String code})>[];
  final invitations =
      <
        ({
          String to,
          String inviter,
          String app,
          Uri link,
          DateTime lapsesAt,
          String language,
        })
      >[];

  @override
  Future<void> send(
    Session session, {
    required String to,
    required String code,
    required EmailCodePurpose purpose,
    required String language,
  }) async => sent.add((to: to, code: code));

  @override
  Future<void> sendResetNotice(
    Session session, {
    required String to,
    required AccountResetKind kind,
    required DateTime takesEffectAt,
    required String language,
  }) async {}

  @override
  Future<void> sendCodesWaitNotice(
    Session session, {
    required String to,
    required DateTime until,
    required String language,
  }) async {}

  @override
  Future<void> sendInvitation(
    Session session, {
    required String to,
    required String inviter,
    required String app,
    required Uri link,
    required DateTime lapsesAt,
    required String language,
  }) async => invitations.add((
    to: to,
    inviter: inviter,
    app: app,
    link: link,
    lapsesAt: lapsesAt,
    language: language,
  ));

  String codeFor(String address) =>
      sent.lastWhere((mail) => mail.to == address).code;
}

/// The members as the register tells them, each answering as [answers]
/// says (confirming by default).
final class _Members implements MemberNotifier {
  final told = <(Uri, UuidValue)>[];

  /// The sessions ended they were told of: member, account, moment, kept.
  final sessionsTold = <(Uri, UuidValue, DateTime, UuidValue?)>[];
  bool Function(Uri member) answers = (_) => true;

  @override
  Future<bool> accountGone(Uri member, UuidValue account) async {
    told.add((member, account));
    return answers(member);
  }

  @override
  Future<bool> sessionsEnded(
    Uri member,
    UuidValue account, {
    required DateTime endedBefore,
    UuidValue? keepSession,
  }) async {
    sessionsTold.add((member, account, endedBefore, keepSession));
    return answers(member);
  }
}

void main() {
  withServerpod(
    'The register answering its members',
    // Mailing codes counts attempts in transactions of their own
    // (Serverpod's rate limiter), which the test's rollback can't wrap.
    rollbackDatabase: RollbackDatabase.disabled,
    (sessionBuilder, endpoints) {
      late Session session;
      late Serverpod pod;
      late _Mailbox mailbox;
      late _Members members;

      /// The register as a member's server asks it, over HTTP into this
      /// server's answers.
      late RemoteRegister remote;

      /// Identified, signing in with ben@example.org, with the GitHub ID 1001
      /// left from before (ADR 0020, D36).
      late UuidValue ben;

      setUp(() async {
        useBase(sessionBuilder, accounts: HoldsRegister(members: [_myrmex]));
        session = sessionBuilder.build();
        pod = session.serverpod;
        await _deleteAll(session);
        useInstanceSecret(pod, _secret);
        mailbox = _Mailbox();
        EmailCodes.of(pod).mailer = mailbox;
        members = _Members();
        MemberNotifier.use(pod, members);
        remote = RemoteRegister(
          Uri.parse('http://learn.test:8082'),
          secret: _secret,
          client: () => MockClient((request) async {
            final answer = await answerMember(
              session,
              request.url.pathSegments.last,
              request.body,
              authorization: request.headers['authorization'],
            );
            return http.Response.bytes(
              utf8.encode(jsonEncode(answer.body)),
              answer.status,
            );
          }),
        );
        ben = (await AuthServices.instance.authUsers.create(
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
        await GitHubAccount.db.insertRow(
          session,
          GitHubAccount(userIdentifier: '1001', authUserId: ben),
        );
      });
      tearDown(() async {
        EmailCodes.of(pod).mailer = null;
        MemberNotifier.use(pod, null);
        useInstanceSecret(pod, null);
        await _deleteAll(sessionBuilder.build());
      });

      Future<InstanceAnswer> ask(
        String operation,
        Map<String, Object?> arguments, {
        String? authorization = 'Bearer $_secret',
      }) => answerMember(
        session,
        operation,
        jsonEncode(arguments),
        authorization: authorization,
      );

      Matcher refused(Object reason) => throwsA(
        isA<Exception>().having(
          (error) => refusalJson(error)?['reason'],
          'reason',
          (reason as Enum).name,
        ),
      );

      group('refuses', () {
        test('a call without the instance secret, with a wrong one or in '
            'another scheme, doing nothing', () async {
          for (final authorization in [
            null,
            '',
            'Bearer',
            'Bearer ',
            'Bearer not the secret',
            'Bearer $_secret ',
            'Basic $_secret',
            _secret,
          ]) {
            final answer = await ask(RegisterOperation.deleteAccount, {
              'person': ben.uuid,
            }, authorization: authorization);
            expect(answer.status, 401, reason: authorization);
          }
          expect(await AuthUser.db.findById(session, ben), isNotNull);
        });

        test(
          'every call on a register without a secret, whatever is sent',
          () async {
            useInstanceSecret(pod, null);

            for (final authorization in [null, 'Bearer ', 'Bearer null']) {
              final answer = await ask(RegisterOperation.deleteAccount, {
                'person': ben.uuid,
              }, authorization: authorization);
              expect(answer.status, 401, reason: authorization);
            }
            expect(await AuthUser.db.findById(session, ben), isNotNull);
          },
        );

        test('register calls on a member, which holds no register', () async {
          useBase(
            sessionBuilder,
            accounts: MemberOfRegister(Uri.parse('http://learn.test:8082')),
          );

          final answer = await ask(RegisterOperation.knownAccounts, {
            'people': [ben.uuid],
          });

          expect(answer.status, 404);
        });

        test('what it cannot read, and operations it does not know', () async {
          for (final body in ['', 'not JSON', '[]', '"ben"', 'null']) {
            final answer = await answerMember(
              session,
              RegisterOperation.knownAccounts,
              body,
              authorization: 'Bearer $_secret',
            );
            expect(answer.status, 400, reason: body);
          }
          for (final arguments in <Map<String, Object?>>[
            {},
            {'people': 'not a list'},
            {
              'people': [1, 2],
            },
            {
              'people': ['not an id'],
            },
          ]) {
            final answer = await ask(
              RegisterOperation.knownAccounts,
              arguments,
            );
            expect(answer.status, 400, reason: '$arguments');
          }
          expect(
            (await ask(RegisterOperation.deleteAccount, {
              'person': 'not an id',
            })).status,
            400,
          );
          expect((await ask('drop-everything', {})).status, 404);
          expect(await AuthUser.db.findById(session, ben), isNotNull);
        });

        test('asking whose a GitHub account is, which nothing needs since '
            'GitHub signs nobody in (ADR 0020, D36), as an operation it '
            'does not know', () async {
          final answer = await ask('account-with-github', {
            'gitHubUserId': '1001',
          });

          expect(answer.status, 404);
          expect(jsonEncode(answer.body), isNot(contains(ben.uuid)));
        });

        test("SimpleLogin's operations and its accounts' keys', which went "
            'with it (ADR 0055, D7), as operations it does not know', () async {
          for (final operation in [
            'simplelogin-offered',
            'begin-simplelogin',
            'complete-simplelogin',
            'check-simplelogin-handle',
            'sign-up-with-simplelogin',
            'begin-simplelogin-mend',
            'mend-simplelogin',
            'begin-password-key-proof',
            'unlock-keys',
            'set-first-keys',
            'begin-phrase-key-proof',
            'change-keys-password',
            'reset-keys-password',
            'set-keys-recovery',
            'start-keys-reset',
            'complete-keys-reset',
            'call-off-keys-resets',
            'set-password-proof-key',
          ]) {
            final answer = await ask(operation, {'person': ben.uuid});
            expect(answer.status, 404, reason: operation);
          }
          expect(await AuthUser.db.findById(session, ben), isNotNull);
        });
      });

      test("hands members accounts' public keys, none for an account "
          'without keys (ADR 0044, D3)', () async {
        final anna = const Uuid().v7obj();
        final device = await PasswordDevice.make(seed: 5);
        await givePassword(session, anna, device);

        final keys = await remote.publicKeysOf(session, {anna, ben});

        expect(keys.keys, [anna]);
        expect(
          Uint8List.sublistView(keys[anna]!.encryption),
          device.encryptionPublicKey,
        );
        expect(
          Uint8List.sublistView(keys[anna]!.signing),
          device.signingPublicKey,
        );
        expect(await remote.publicKeysOf(session, {}), isEmpty);
      });

      group('profiles', () {
        test('are saved, read and fixed for a member as for this server, '
            'the same handle never twice', () async {
          final anna = const Uuid().v7obj();

          final saved = await remote.saveProfile(
            session,
            anna,
            handle: 'Anna',
            displayName: ' Anna ',
            bio: 'Learning Greek.',
            links: ['https://anna.example.org'],
          );

          expect(saved.handle, 'Anna');
          expect(saved.displayName, 'Anna');
          expect(
            (await remote.profileOf(session, anna))!.toJson(),
            saved.toJson(),
          );
          expect((await profileOf(session, anna))!.toJson(), saved.toJson());
          expect(
            (await remote.profileByHandle(session, 'anna'))!.toJson(),
            saved.toJson(),
          );
          expect(await remote.personWithHandle(session, 'ANNA'), anna);
          expect((await remote.profilesOf(session, {anna, ben})).keys, [anna]);
          expect(
            await remote.checkHandle(
              session,
              anna,
              'Anna',
              network: '203.0.113.7',
            ),
            isNull,
          );
          expect(
            await remote.checkHandle(
              session,
              ben,
              'anna',
              network: '203.0.113.7',
            ),
            ProfileRefusal.handleTaken,
          );
          await expectLater(
            remote.saveProfile(
              session,
              ben,
              handle: 'anna',
              displayName: '',
              bio: '',
              links: const [],
            ),
            refused(ProfileRefusal.handleTaken),
          );

          await remote.saveProfile(
            session,
            anna,
            handle: 'Anna',
            displayName: 'Anna',
            bio: '',
            links: const [],
          );
          final removed = (await remote.removeProfile(session, anna))!;
          expect(
            (removed.handle, removed.displayName),
            ('Anna', ''),
            reason: 'removing keeps the handle, private (ADR 0020, D27)',
          );
          expect(await remote.removeProfile(session, ben), isNull);

          await remote.fixHandle(session, anna);

          expect((await remote.profileOf(session, anna))!.handleFixed, isTrue);
          await expectLater(
            remote.removeProfile(session, anna),
            refused(ProfileRefusal.published),
          );
        });

        test("not public yet are nobody's to a member's apps, while its code "
            'still finds whose a handle is (D5)', () async {
          final anna = const Uuid().v7obj();
          await remote.saveProfile(
            session,
            anna,
            handle: 'Anna',
            displayName: '',
            bio: '',
            links: const [],
            network: '198.51.100.7',
          );

          expect(await remote.profileByHandle(session, 'anna'), isNull);
          expect(await remote.personWithHandle(session, 'anna'), anna);
          expect((await remote.profileOf(session, anna))!.handle, 'Anna');
        });

        test("count a member's answers about handles on the register, by "
            "the person and the visitor's network", () async {
          final anna = const Uuid().v7obj();
          await remote.saveProfile(
            session,
            anna,
            handle: 'Anna',
            displayName: '',
            bio: '',
            links: const [],
            network: '198.51.100.7',
          );
          await remote.checkHandle(
            session,
            anna,
            'Anna_G',
            network: '198.51.100.7',
          );

          final counted = await RateLimitedRequestAttempt.db.find(
            session,
            where: (t) => t.domain.equals('profile'),
          );
          expect(
            counted.map((note) => (note.source, note.key)).toSet(),
            {
              ('handle_checks', anna.uuid),
              ('handle_checks_per_network', '198.51.100.7'),
            },
          );
          expect(counted, hasLength(4));
        });

        test('missing are said to be so', () async {
          final nobody = const Uuid().v7obj();

          expect(await remote.profileOf(session, nobody), isNull);
          expect(await remote.profileByHandle(session, 'nobody'), isNull);
          expect(await remote.personWithHandle(session, 'nobody'), isNull);
          expect(await remote.profilesOf(session, {nobody}), isEmpty);
          await expectLater(
            remote.removeAvatar(session, nobody),
            throwsA(isA<ProfileNotFoundException>()),
          );
          await expectLater(
            remote.checkLinks(session, nobody),
            throwsA(isA<ProfileNotFoundException>()),
          );
        });
      });

      group('email sign-in', () {
        test('is offered as the register offers it', () async {
          expect(await remote.emailSignInOffered(session), isTrue);
          EmailCodes.of(pod).mailer = null;
          expect(await remote.emailSignInOffered(session), isFalse);
        });

        test("counts the codes a member asks for by its device's network, "
            "not the member's", () async {
          for (var i = 0; i < 10; i++) {
            await remote.sendSignInCode(
              session,
              address: 'person$i@example.org',
              language: 'en',
              network: '203.0.113.7',
              purpose: EmailCodePurpose.signUp,
            );
          }

          await expectLater(
            remote.sendSignInCode(
              session,
              address: 'person10@example.org',
              language: 'en',
              network: '203.0.113.7',
              purpose: EmailCodePurpose.signUp,
            ),
            refused(EmailSignInRefusal.tooManyCodes),
          );
          await remote.sendSignInCode(
            session,
            address: 'person10@example.org',
            language: 'en',
            network: '198.51.100.4',
            purpose: EmailCodePurpose.signUp,
          );
          expect(mailbox.sent, hasLength(11));
        });

        test("a member's invitation is mailed with its link, and a code "
            'proves the address it went to, as the hash it keeps', () async {
          final lapsesAt = DateTime.utc(2026, 11, 25, 12);
          final hash = await remote.sendSpaceInvitation(
            session,
            address: 'Dana@example.org',
            language: 'de',
            inviter: 'Alice (@alice)',
            app: 'Halkyon Todo',
            link: Uri.parse('https://todo.example.org/join/abc'),
            lapsesAt: lapsesAt,
            network: '203.0.113.7',
          );
          expect(hash, addressHash(pod, 'dana@example.org'));
          expect(mailbox.invitations.single, (
            to: 'dana@example.org',
            inviter: 'Alice (@alice)',
            app: 'Halkyon Todo',
            link: Uri.parse('https://todo.example.org/join/abc'),
            lapsesAt: lapsesAt,
            language: 'de',
          ));

          final request = await remote.sendSignInCode(
            session,
            address: 'dana@example.org',
            language: 'en',
            network: '203.0.113.7',
            purpose: EmailCodePurpose.joinSpace,
          );
          await expectLater(
            remote.proveAddressCode(
              session,
              request: request,
              code: 'AAAA-AAAA',
              purpose: EmailCodePurpose.joinSpace,
            ),
            refused(EmailSignInRefusal.wrongCode),
          );
          expect(
            await remote.proveAddressCode(
              session,
              request: request,
              code: mailbox.codeFor('dana@example.org'),
              purpose: EmailCodePurpose.joinSpace,
            ),
            hash,
          );
        });

        test("a code to a member's person's address proves it for their "
            'password, a wrong one refusing it, and someone without a way '
            'in sets none, before the code is used', () async {
          usePasswordKeys(pod, testPasswordKeys);
          addTearDown(() => usePasswordKeys(pod, null));
          final device = await PasswordDevice.make();
          final annaOnMyrmex = await newPersonWithAddress(
            session,
            'anna@example.org',
            handle: 'anna',
          );
          final request = await remote.sendSignInCode(
            session,
            address: 'Anna@example.org',
            language: 'de',
            network: '203.0.113.7',
            purpose: EmailCodePurpose.firstPassword,
          );
          Future<int> annasPasswords() => AccountPassword.db.count(
            session,
            where: (t) => t.authUserId.equals(annaOnMyrmex),
          );

          await expectLater(
            remote.setPassword(
              session,
              network: '203.0.113.7',
              person: annaOnMyrmex,
              setup: device.setup(),
              request: request,
              code: 'AAAA-AAAA',
            ),
            refused(EmailSignInRefusal.wrongCode),
          );
          expect(await annasPasswords(), 0);
          // Someone without a way in (an account left from before, ADR
          // 0020, D25 and D36) is refused before the code is used.
          final carlOnMyrmex = const Uuid().v7obj();
          await expectLater(
            remote.setPassword(
              session,
              network: '203.0.113.7',
              person: carlOnMyrmex,
              setup: device.setup(),
              request: request,
              code: mailbox.codeFor('anna@example.org'),
            ),
            refused(PasswordRefusal.wrongCredentials),
          );
          expect(await AuthUser.db.findById(session, carlOnMyrmex), isNull);
          await remote.setPassword(
            session,
            network: '203.0.113.7',
            person: annaOnMyrmex,
            setup: device.setup(),
            request: request,
            code: mailbox.codeFor('anna@example.org'),
          );
          expect(await annasPasswords(), 1);
          expect(await remote.knownAccounts(session, {annaOnMyrmex, ben}), {
            annaOnMyrmex,
            ben,
          });
        });
      });

      group('passwords (ADR 0017)', () {
        late DateTime now;
        Future<T> atNow<T>(Future<T> Function() body) =>
            withClock(Clock(() => now), body);

        setUp(() {
          usePasswordKeys(pod, testPasswordKeys);
          now = DateTime.utc(2026, 10, 20, 12);
        });

        test('are offered as the register offers them', () async {
          expect(await remote.passwordSignInOffered(session), isTrue);
          usePasswordKeys(pod, null);
          expect(await remote.passwordSignInOffered(session), isFalse);
          await expectLater(
            remote.beginPasswordSignIn(
              session,
              address: 'ben@example.org',
              network: '203.0.113.7',
            ),
            refused(PasswordRefusal.unavailable),
          );
        });

        test("cross for a member's device, every operation, with what the "
            'register refuses', () async {
          final device = await PasswordDevice.make();
          await atNow(() async {
            final annaOnMyrmex = await newPersonWithAddress(
              session,
              'anna@example.org',
              handle: 'anna',
            );
            final request = await remote.sendSignInCode(
              session,
              address: 'anna@example.org',
              language: 'en',
              network: '203.0.113.7',
              purpose: EmailCodePurpose.firstPassword,
            );
            await remote.setPassword(
              session,
              network: '203.0.113.7',
              person: annaOnMyrmex,
              setup: device.setup(),
              request: request,
              code: mailbox.codeFor('anna@example.org'),
            );
            expect(
              (await AuthUser.db.findById(session, annaOnMyrmex))!.scopeNames,
              contains(identified.name),
            );
            await expectLater(
              remote.setPassword(
                session,
                network: '203.0.113.7',
                person: ben,
                setup: device.setup().copyWith(salt: ByteData(3)),
              ),
              refused(PasswordRefusal.invalidSetup),
            );

            final enrolment = await remote.enrolAuthenticator(
              session,
              person: annaOnMyrmex,
              name: 'Phone',
              label: 'anna@example.org',
            );
            final codes = await remote.confirmAuthenticator(
              session,
              person: annaOnMyrmex,
              authenticator: enrolment.authenticator,
              code: codeOf(enrolment),
              proof: device.ownerProof(
                await remote.beginPasswordChange(session, person: annaOnMyrmex),
                purpose: PasswordProofPurpose.firstAuthenticator,
                digest: authenticatorDigest(enrolment.authenticator),
              ),
            );
            expect(codes, hasLength(recoveryCodeCount));
            expect(
              (await remote.authenticatorsOf(session, annaOnMyrmex)).single.id,
              enrolment.authenticator,
            );
            final spare = await remote.enrolAuthenticator(
              session,
              person: annaOnMyrmex,
              name: 'Spare',
              label: '',
            );
            await expectLater(
              remote.confirmAuthenticator(
                session,
                person: annaOnMyrmex,
                authenticator: spare.authenticator,
                code: codeOf(spare),
              ),
              refused(PasswordRefusal.wrongCredentials),
            );
            now = now.add(totpPeriod);
            Future<OwnerProof> ownerProof(
              PasswordProofPurpose purpose, {
              List<int> digest = const [],
            }) async => device.ownerProof(
              await remote.beginPasswordChange(session, person: annaOnMyrmex),
              purpose: purpose,
              digest: digest,
              totpCode: codeOf(enrolment),
            );
            expect(
              await remote.confirmAuthenticator(
                session,
                person: annaOnMyrmex,
                authenticator: spare.authenticator,
                code: codeOf(spare),
                proof: await ownerProof(
                  PasswordProofPurpose.addAuthenticator,
                  digest: authenticatorDigest(spare.authenticator),
                ),
              ),
              isEmpty,
            );
            now = now.add(totpPeriod);
            await remote.removeAuthenticator(
              session,
              person: annaOnMyrmex,
              authenticator: spare.authenticator,
              proof: await ownerProof(
                PasswordProofPurpose.removeAuthenticator,
                digest: authenticatorDigest(spare.authenticator),
              ),
            );
            final ways = await remote.signInWaysOf(session, annaOnMyrmex);
            expect(ways.password && ways.authenticator, isTrue);
            expect(ways.sessionEndedForProofsAt, isNull);
            // A member's session ended for its wrong proofs: the owner's
            // warning, kept here, read and dismissed through the member.
            await remote.noteSessionEndedForProofs(session, annaOnMyrmex);
            final warned = now;
            expect(
              (await remote.signInWaysOf(
                session,
                annaOnMyrmex,
              )).sessionEndedForProofsAt,
              warned,
            );

            now = now.add(totpPeriod);
            final challenge = await remote.beginPasswordSignIn(
              session,
              address: 'anna@example.org',
              network: '203.0.113.7',
            );
            final answer = device.answer(challenge);
            final proof = await remote.completePasswordSignIn(
              session,
              challenge: challenge.challenge,
              clientValue: answer.clientValue,
              clientProof: answer.clientProof,
              totpCode: codeOf(enrolment, at: now),
              instanceUrl: testInstanceUrl,
              address: 'anna@example.org',
              language: 'en',
            );
            expect(proof.account, annaOnMyrmex);
            expect(answer.verifiesServer(proof.serverProof), isTrue);
            expect(proof.passwordKeys.toJson(), device.passwordKeys.toJson());
            expect(proof.sessionEndedForProofsAt, warned);
            // An older session of the member's dismisses nothing (the full
            // reading's L1); one made since does.
            await expectLater(
              remote.dismissSessionEndedWarning(
                session,
                annaOnMyrmex,
                sessionMadeAt: warned,
              ),
              refused(PasswordRefusal.signedInBefore),
            );
            await remote.dismissSessionEndedWarning(
              session,
              annaOnMyrmex,
              sessionMadeAt: warned.add(const Duration(seconds: 1)),
            );
            expect(
              (await remote.signInWaysOf(
                session,
                annaOnMyrmex,
              )).sessionEndedForProofsAt,
              isNull,
            );
            final again = await remote.beginPasswordSignIn(
              session,
              address: 'anna@example.org',
              network: '203.0.113.7',
            );
            final againAnswer = device.answer(again);
            await expectLater(
              remote.completePasswordSignIn(
                session,
                challenge: again.challenge,
                clientValue: againAnswer.clientValue,
                clientProof: againAnswer.clientProof,
                totpCode: codeOf(enrolment, at: now),
                instanceUrl: testInstanceUrl,
                address: 'anna@example.org',
                language: 'en',
              ),
              refused(PasswordRefusal.wrongCredentials),
            );

            now = now.add(totpPeriod);
            expect(
              await remote.newRecoveryCodes(
                session,
                person: annaOnMyrmex,
                proof: await ownerProof(PasswordProofPurpose.newRecoveryCodes),
              ),
              hasLength(recoveryCodeCount),
            );

            final keyChallenge = await remote.beginKeyProof(
              session,
              address: 'anna@example.org',
              network: '203.0.113.7',
            );
            expect(
              keyChallenge.recoveryKeys.toJson(),
              device.recoveryKeys.toJson(),
            );
            now = now.add(totpPeriod);
            final newPassword = device.newPassword();
            expect(
              await remote.resetPasswordWithPhrase(
                session,
                challenge: keyChallenge.challenge,
                signature: await device.sign(
                  keyChallenge,
                  password: newPassword,
                ),
                password: newPassword,
                totpCode: codeOf(enrolment, at: now),
                instanceUrl: testInstanceUrl,
                address: 'anna@example.org',
                language: 'en',
              ),
              (account: annaOnMyrmex, endedBefore: now),
            );
            // Every member is told to end the account's sessions too.
            await sessionNoticesDelivered();
            expect(members.sessionsTold.single, (
              _myrmex,
              annaOnMyrmex,
              now,
              null,
            ));

            final forReset = await remote.beginPasswordSignIn(
              session,
              address: 'anna@example.org',
              network: '203.0.113.7',
            );
            final resetAnswer = device.answer(
              forReset,
              purpose: PasswordProofPurpose.authenticatorReset,
            );
            final resetRequest = await remote.sendSignInCode(
              session,
              address: 'anna@example.org',
              language: 'en',
              network: '203.0.113.7',
              purpose: EmailCodePurpose.authenticatorReset,
            );
            final pending = await remote.resetAuthenticator(
              session,
              challenge: forReset.challenge,
              clientValue: resetAnswer.clientValue,
              clientProof: resetAnswer.clientProof,
              address: 'anna@example.org',
              language: 'en',
              request: resetRequest,
              code: mailbox.codeFor('anna@example.org'),
              instanceUrl: testInstanceUrl,
            );
            expect(pending.takesEffectAt, now.add(resetDelay));

            final startRequest = await remote.sendSignInCode(
              session,
              address: 'anna@example.org',
              language: 'en',
              network: '203.0.113.7',
              purpose: EmailCodePurpose.accountReset,
            );
            await remote.startAccountReset(
              session,
              address: 'anna@example.org',
              language: 'en',
              request: startRequest,
              code: mailbox.codeFor('anna@example.org'),
            );
            now = now.add(resetDelay);
            final fresh = await PasswordDevice.make(seed: 99);
            final completeRequest = await remote.sendSignInCode(
              session,
              address: 'anna@example.org',
              language: 'en',
              network: '203.0.113.7',
              purpose: EmailCodePurpose.accountReset,
            );
            expect(
              await remote.completeAccountReset(
                session,
                address: 'anna@example.org',
                request: completeRequest,
                code: mailbox.codeFor('anna@example.org'),
                setup: fresh.setup(),
              ),
              (account: annaOnMyrmex, endedBefore: now),
            );
          });
        });
      });

      group('changes while signed in (ADR 0017)', () {
        late DateTime now;
        Future<T> atNow<T>(Future<T> Function() body) =>
            withClock(Clock(() => now), body);

        setUp(() {
          usePasswordKeys(pod, testPasswordKeys);
          now = DateTime.utc(2026, 10, 20, 12);
        });

        test(
          "cross for a member's device: the password, keeping the "
          "member's session, the phrase's wrapping, and a reset's date",
          () async {
            final device = await PasswordDevice.make();
            await atNow(() async {
              final annaOnMyrmex = await newPersonWithAddress(
                session,
                'anna@example.org',
                handle: 'anna',
              );
              final annasPhone = const Uuid().v7obj();
              final request = await remote.sendSignInCode(
                session,
                address: 'anna@example.org',
                language: 'en',
                network: '203.0.113.7',
                purpose: EmailCodePurpose.firstPassword,
              );
              await remote.setPassword(
                session,
                network: '203.0.113.7',
                person: annaOnMyrmex,
                setup: device.setup(),
                request: request,
                code: mailbox.codeFor('anna@example.org'),
              );
              final enrolment = await remote.enrolAuthenticator(
                session,
                person: annaOnMyrmex,
                name: 'Phone',
                label: 'anna@example.org',
              );
              await remote.confirmAuthenticator(
                session,
                person: annaOnMyrmex,
                authenticator: enrolment.authenticator,
                code: codeOf(enrolment),
                proof: device.ownerProof(
                  await remote.beginPasswordChange(
                    session,
                    person: annaOnMyrmex,
                  ),
                  purpose: PasswordProofPurpose.firstAuthenticator,
                  digest: authenticatorDigest(enrolment.authenticator),
                ),
              );
              now = now.add(totpPeriod);

              final challenge = await remote.beginPasswordChange(
                session,
                person: annaOnMyrmex,
              );
              // The old password proves it: the device takes the new one's
              // x as it makes it.
              final old = device.privateValue;
              final newPassword = device.newPassword();
              await remote.changePassword(
                session,
                person: annaOnMyrmex,
                proof: device.ownerProof(
                  challenge,
                  purpose: PasswordProofPurpose.newPassword,
                  digest: newPasswordDigest(newPassword),
                  privateValue: old,
                  totpCode: codeOf(enrolment),
                ),
                password: newPassword,
                keepSession: annasPhone,
              );
              await sessionNoticesDelivered();
              expect(members.sessionsTold.single, (
                _myrmex,
                annaOnMyrmex,
                now,
                annasPhone,
              ));

              now = now.add(totpPeriod);
              final fresh = WrappedKeys(
                nonce: ByteData(24),
                cipherText: ByteData(wrappedKeysLength),
              );
              Future<void> newPhrase() async {
                final challenge = await remote.beginPasswordChange(
                  session,
                  person: annaOnMyrmex,
                );
                final proofKey = ByteData.sublistView(device.recoveryProofKey);
                await remote.setRecoveryKeys(
                  session,
                  person: annaOnMyrmex,
                  proof: device.ownerProof(
                    challenge,
                    purpose: PasswordProofPurpose.newPhrase,
                    digest: newPhraseDigest(fresh, proofKey),
                    totpCode: codeOf(enrolment),
                  ),
                  recoveryKeys: fresh,
                  recoveryProofKey: proofKey,
                );
              }

              await newPhrase();
              // The same step's code again.
              await expectLater(
                newPhrase(),
                refused(PasswordRefusal.wrongCredentials),
              );

              final start = await remote.sendSignInCode(
                session,
                address: 'anna@example.org',
                language: 'en',
                network: '203.0.113.7',
                purpose: EmailCodePurpose.accountReset,
              );
              final pending = await remote.startAccountReset(
                session,
                address: 'anna@example.org',
                language: 'en',
                request: start,
                code: mailbox.codeFor('anna@example.org'),
              );
              final early = await remote.sendSignInCode(
                session,
                address: 'anna@example.org',
                language: 'en',
                network: '203.0.113.7',
                purpose: EmailCodePurpose.accountReset,
              );
              await expectLater(
                remote.completeAccountReset(
                  session,
                  address: 'anna@example.org',
                  request: early,
                  code: mailbox.codeFor('anna@example.org'),
                  setup: device.setup(),
                ),
                throwsA(
                  isA<PasswordRefusedException>().having(
                    (error) => error.takesEffectAt,
                    'takesEffectAt',
                    pending.takesEffectAt,
                  ),
                ),
              );

              // The member's device is shown the reset, and its owner calls
              // it off with their proof (the full reading's H1).
              expect(
                (await remote.signInWaysOf(
                  session,
                  annaOnMyrmex,
                )).accountResetAt,
                pending.takesEffectAt,
              );
              now = now.add(totpPeriod);
              await remote.callOffResets(
                session,
                person: annaOnMyrmex,
                proof: device.ownerProof(
                  await remote.beginPasswordChange(
                    session,
                    person: annaOnMyrmex,
                  ),
                  purpose: PasswordProofPurpose.callOffResets,
                  totpCode: codeOf(enrolment),
                ),
              );
              expect(
                (await remote.signInWaysOf(
                  session,
                  annaOnMyrmex,
                )).accountResetAt,
                isNull,
              );
            });
          },
        );
      });

      group('ways in without a working password (ADR 0017)', () {
        late DateTime now;
        Future<T> atNow<T>(Future<T> Function() body) =>
            withClock(Clock(() => now), body);

        setUp(() {
          usePasswordKeys(pod, testPasswordKeys);
          now = DateTime.utc(2026, 10, 20, 12);
        });

        test("cross for a member's device: signing up with a code, and a "
            'setup never finished signing in with the password and a code, '
            'with what the register refuses', () async {
          final device = await PasswordDevice.make();
          await atNow(() async {
            Future<UuidValue> code([
              EmailCodePurpose purpose = EmailCodePurpose.signUp,
            ]) => remote.sendSignInCode(
              session,
              address: 'carla@example.org',
              language: 'en',
              network: '203.0.113.7',
              purpose: purpose,
            );
            final carla = await remote.signUpWithCode(
              session,
              request: await code(),
              code: mailbox.codeFor('carla@example.org'),
              setup: device.setup(),
              handle: 'carla',
              network: '203.0.113.7',
            );
            expect(
              (await AuthUser.db.findById(session, carla))!.scopeNames,
              contains(identified.name),
            );
            await expectLater(
              remote.signUpWithCode(
                session,
                request: await code(),
                code: mailbox.codeFor('carla@example.org'),
                setup: device.setup(),
                handle: 'carla_again',
                network: '203.0.113.7',
              ),
              refused(PasswordRefusal.passwordExists),
            );

            final challenge = await remote.beginPasswordSignIn(
              session,
              address: 'carla@example.org',
              network: '203.0.113.7',
            );
            final answer = device.answer(challenge);
            final proof = await remote.completePasswordSignIn(
              session,
              challenge: challenge.challenge,
              clientValue: answer.clientValue,
              clientProof: answer.clientProof,
              request: await code(EmailCodePurpose.finishSetup),
              code: mailbox.codeFor('carla@example.org'),
              instanceUrl: testInstanceUrl,
              address: 'carla@example.org',
              language: 'en',
            );
            expect(proof.account, carla);
            expect(proof.needsAuthenticator, isTrue);
          });
        });
      });

      group("accounts waiting for the operator (Halkyon's ADR 0021)", () {
        tearDown(() => useSignUpMode(pod, null));

        test("tells a member who may sign up, and an account's wait with a "
            'pass for its device', () async {
          useSignUpMode(pod, SignUpMode.approval);
          expect(await remote.signUpMode(session), SignUpMode.approval);
          expect(await remote.waitOf(session, ben), isNull);
          await WaitingAccount.db.insertRow(
            session,
            WaitingAccount(
              authUserId: ben,
              since: clock.now(),
              words: 'abandon ability able about',
              suspendedAt: clock.now(),
            ),
          );

          final waiting = (await remote.waitOf(session, ben))!;

          expect(waiting.words, ['abandon', 'ability', 'able', 'about']);
          expect(waiting.suspended, isTrue);
          expect(
            await remote.lookWhileWaiting(session, waiting.pass),
            WaitingState.suspended,
          );
          expect(
            await remote.deleteWaitingAccount(session, waiting.pass),
            isFalse,
          );
          await remote.forgetWaitingPass(session, waiting.pass);
          expect(
            await remote.lookWhileWaiting(session, waiting.pass),
            WaitingState.unknown,
          );
        });

        test(
          "tells a member the account a new account's pass may set up its "
          'first authenticator for, and refuses as the register does',
          () async {
            await WaitingAccount.db.insertRow(
              session,
              WaitingAccount(
                authUserId: ben,
                since: clock.now(),
                words: 'abandon ability able about',
              ),
            );
            final waiting = (await remote.waitOf(session, ben))!;

            expect(
              await remote.accountWaitingFirstAuthenticator(
                session,
                waiting.pass,
              ),
              ben,
            );
            await expectLater(
              remote.accountWaitingFirstAuthenticator(session, 'another'),
              throwsA(
                isA<PasswordRefusedException>().having(
                  (e) => e.reason,
                  'reason',
                  PasswordRefusal.sessionEnded,
                ),
              ),
            );
          },
        );

        test('passes on a refused sign-up as itself', () {
          for (final reason in SignUpRefusal.values) {
            expect(
              refusalFrom(
                refusalJson(SignUpRefusedException(reason: reason)),
              ),
              isA<SignUpRefusedException>().having(
                (e) => e.reason,
                'reason',
                reason,
              ),
            );
          }
        });
      });

      group('deleting an account', () {
        test('deletes it here and tells every member, keeping no notice '
            'once they confirmed', () async {
          await remote.deleteAccount(session, ben);

          expect(await AuthUser.db.findById(session, ben), isNull);
          expect(await EmailIdentity.db.count(session), 0);
          expect(await GitHubAccount.db.count(session), 0);
          expect(members.told, [(_myrmex, ben)]);
          expect(await AccountDeletionNotice.db.count(session), 0);
          expect(await remote.knownAccounts(session, {ben}), isEmpty);
        });

        test(
          'tells a member that does not answer again until it does',
          () async {
            members.answers = (member) => member != _myrmex;

            await remote.deleteAccount(session, ben);

            expect(await AuthUser.db.findById(session, ben), isNull);
            final kept = await AccountDeletionNotice.db.find(session);
            expect(kept.single.account, ben);
            expect(kept.single.member, '$_myrmex');
            expect(kept.single.attempts, 1);
            expect(kept.single.lastAttemptAt, isNotNull);

            expect(await deliverDeletionNotices(session), 0);
            expect(
              (await AccountDeletionNotice.db.find(session)).single.attempts,
              2,
            );

            members.answers = (_) => true;
            expect(await deliverDeletionNotices(session), 1);
            expect(await AccountDeletionNotice.db.count(session), 0);
            expect(members.told, [
              (_myrmex, ben),
              (_myrmex, ben),
              (_myrmex, ben),
            ]);
          },
        );

        test('tells the members of an account this server no longer has, '
            'as one may still hold its data', () async {
          final gone = const Uuid().v7obj();

          await remote.deleteAccount(session, gone);

          expect(members.told, [(_myrmex, gone)]);
        });

        test('tells nobody of an anonymous account left from before, a member '
            'never having had it', () async {
          final anna = await newAnonymousPerson(session);

          await remote.deleteAccount(session, anna);

          expect(await AuthUser.db.findById(session, anna), isNull);
          expect(members.told, isEmpty);
          expect(await AccountDeletionNotice.db.count(session), 0);
        });

        test(
          'drops the notices of a member the operator no longer names',
          () async {
            members.answers = (_) => false;
            useBase(
              sessionBuilder,
              accounts: HoldsRegister(members: [_myrmex, _train]),
            );
            await remote.deleteAccount(session, ben);
            expect(await AccountDeletionNotice.db.count(session), 2);

            useBase(sessionBuilder, accounts: HoldsRegister(members: [_train]));
            await deliverDeletionNotices(session);

            expect(
              (await AccountDeletionNotice.db.find(session)).single.member,
              '$_train',
            );
            useBase(sessionBuilder);
            await deliverDeletionNotices(session);
            expect(await AccountDeletionNotice.db.count(session), 0);
          },
        );
      });
    },
  );

  group('A member asking the register', () {
    late List<http.Request> requests;

    /// A register answering every request with [status] and [body].
    RemoteRegister answering(int status, String body) {
      requests = [];
      return RemoteRegister(
        Uri.parse('http://learn.test:8082'),
        secret: _secret,
        client: () => MockClient((request) async {
          requests.add(request);
          return http.Response(body, status);
        }),
      );
    }

    test(
      'posts JSON to the operation with the secret as its bearer token',
      () async {
        final person = const Uuid().v7obj();
        final register = answering(200, '{"person": "${person.uuid}"}');

        expect(await register.personWithHandle(_noSession, 'ben'), person);
        final request = requests.single;
        expect(request.method, 'POST');
        expect(
          '${request.url}',
          'http://learn.test:8082/halkyon-base/register/person-with-handle',
        );
        expect(request.headers['authorization'], 'Bearer $_secret');
        expect(jsonDecode(request.body), {'handle': 'ben'});
      },
    );

    test(
      'fails as unavailable for an answer it cannot take, never guessing',
      () async {
        for (final (status, body) in [
          (500, '{}'),
          (401, '{"error": "secret"}'),
          (200, 'not JSON'),
          (200, '[]'),
          (409, '{"refusal": {"kind": "email", "reason": "unheardOf"}}'),
          (409, '{"refusal": "no"}'),
          (404, '{"error": "not here"}'),
        ]) {
          await expectLater(
            answering(status, body).personWithHandle(_noSession, 'ben'),
            throwsA(isA<RegisterUnavailableException>()),
            reason: '$status $body',
          );
        }
        await expectLater(
          RemoteRegister(
            Uri.parse('http://learn.test:8082'),
            secret: _secret,
            client: () => MockClient(
              (_) async => throw http.ClientException('Connection refused'),
            ),
          ).personWithHandle(_noSession, 'ben'),
          throwsA(isA<RegisterUnavailableException>()),
        );
      },
    );
  });

  group('The register telling a member', () {
    test("posts the account to the member's path with the secret, and "
        'counts only a 200 as confirmed', () async {
      final account = const Uuid().v7obj();
      final requests = <http.Request>[];
      var status = 200;
      final notifier = HttpMemberNotifier(
        secret: _secret,
        client: MockClient((request) async {
          requests.add(request);
          return http.Response('{}', status);
        }),
      );

      expect(await notifier.accountGone(_myrmex, account), isTrue);
      final request = requests.single;
      expect(request.method, 'POST');
      expect('${request.url}', 'http://todo.test:8082$accountGonePath');
      expect(request.headers['authorization'], 'Bearer $_secret');
      expect(jsonDecode(request.body), {'account': account.uuid});

      status = 401;
      expect(await notifier.accountGone(_myrmex, account), isFalse);
    });

    test('counts a failed request as not confirmed, and sends nothing '
        'without a secret', () async {
      final account = const Uuid().v7obj();
      var sent = 0;

      expect(
        await HttpMemberNotifier(
          secret: _secret,
          client: MockClient((_) {
            sent++;
            return Future.error(http.ClientException('Connection refused'));
          }),
        ).accountGone(_myrmex, account),
        isFalse,
      );
      expect(
        await HttpMemberNotifier(
          secret: null,
          client: MockClient((_) async {
            sent++;
            return http.Response('{}', 200);
          }),
        ).accountGone(_myrmex, account),
        isFalse,
      );
      expect(sent, 1);
    });
  });
}

/// No session: [RemoteRegister] only passes it on.
final Session _noSession = _NoSession();

final class _NoSession implements Session {
  @override
  Object? noSuchMethod(Invocation invocation) =>
      throw UnsupportedError('no session in this test');
}

Future<void> _deleteAll(Session session) async {
  await SignInChallenge.db.deleteWhere(
    session,
    where: (t) => t.id.notEquals(null),
  );
  await AccountReset.db.deleteWhere(session, where: (t) => t.id > 0);
  await RecoveryCode.db.deleteWhere(session, where: (t) => t.id > 0);
  await TotpAuthenticator.db.deleteWhere(
    session,
    where: (t) => t.id.notEquals(null),
  );
  await AccountPassword.db.deleteWhere(session, where: (t) => t.id > 0);
  await AccountDeletionNotice.db.deleteWhere(session, where: (t) => t.id > 0);
  await WaitingPass.db.deleteWhere(session, where: (t) => t.id > 0);
  await WaitingAccount.db.deleteWhere(session, where: (t) => t.id > 0);
  await PublicProfile.db.deleteWhere(session, where: (t) => t.id > 0);
  await RateLimitedRequestAttempt.db.deleteWhere(
    session,
    where: (t) => t.id.notEquals(null),
  );
  await EmailCodeRequest.db.deleteWhere(
    session,
    where: (t) => t.id.notEquals(null),
  );
  await SecretChallenge.db.deleteWhere(
    session,
    where: (t) => t.id.notEquals(null),
  );
  await EmailIdentity.db.deleteWhere(
    session,
    where: (t) => t.id.notEquals(null),
  );
  await AuthUser.db.deleteWhere(session, where: (t) => t.id.notEquals(null));
}
