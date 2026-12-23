import 'package:clock/clock.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_app/testing.dart';

/// A keyring the system won't read: locked, or its service gone.
final class _UnreadableKeys() implements AccountKeyStore {
  @override
  Future<void> keep(String person, UnlockedAccountKeys keys) async {}

  @override
  Future<UnlockedAccountKeys?> read(String person) =>
      Future.error(PlatformException(code: 'locked'));

  @override
  Future<void> forgetAllBut(String? person) async {}
}

/// A keyring that can't be read while the device is locked: forgetting
/// fails.
final class _LockedKeyring() extends MemoryAccountKeyStore {
  @override
  Future<void> forgetAllBut(String? person) =>
      Future.error(PlatformException(code: 'locked'));
}

Matcher failsWith(PasswordProblem problem) => throwsA(
  isA<PasswordFailed>().having((failed) => failed.problem, 'problem', problem),
);

void main() {
  late FakeAuthGateway auth;
  late FakePasswordGateway gateway;
  late FakeAccountCrypto crypto;
  late MemoryAccountKeyStore keys;
  late MemorySignInAddresses addresses;
  late FakePasskeys passkeys;
  late PasswordRepository passwords;

  setUp(() {
    auth = FakeAuthGateway(status: const SignedOut());
    gateway = FakePasswordGateway(auth);
    crypto = FakeAccountCrypto();
    keys = MemoryAccountKeyStore();
    addresses = MemorySignInAddresses();
    passkeys = FakePasskeys();
    passwords = PasswordRepository(
      gateway,
      crypto,
      keys,
      auth,
      addresses,
      passkeys: passkeys,
    );
  });
  tearDown(() => passwords.dispose());

  /// Lets the keys' forgetting, which follows the status, run.
  Future<void> settle() => Future<void>.delayed(Duration.zero);

  test('a keyring locked as someone signs in or out is left as it is: the '
      'app goes on (the short reading, L5)', () async {
    final locked = PasswordRepository(
      gateway,
      crypto,
      _LockedKeyring(),
      auth,
      addresses,
    );
    addTearDown(locked.dispose);

    auth.signIn('ada');
    await settle();
    await auth.signOut();
    await settle();
  });

  group('a passkey (ADR 0084, D15)', () {
    late FakePasswordAccount anna;

    setUp(() async {
      anna = gateway.addAccount(
        'anna@example.org',
        password: 'correct horse',
        crypto: crypto,
      );
      await passwords.enter(
        await passwords.signIn(
          await passwords.unlock('anna@example.org', 'correct horse'),
          totpCode: fakeTotpCode,
          language: 'en',
        ),
      );
      await settle();
    });

    Future<void> add() async => await passwords.keepPasskey(
      await passwords.makePasskey(),
      password: 'correct horse',
      code: fakeTotpCode,
    );

    test('signs in and opens the keys without an address, a password or a '
        'code; the remembered address stays', () async {
      await add();
      final had = keys.kept[anna.person];
      await auth.signOut();
      await settle();
      expect(keys.kept, isEmpty);
      final remembered = {...addresses.addresses};

      final pending = await passwords.signInWithPasskey();
      expect(pending.address, isNull);
      expect(auth.status, const SignedOut());
      await passwords.enter(pending);
      await settle();

      expect(
        auth.status,
        SignedIn(authUserId: anna.person, isIdentified: true),
      );
      expect(keys.kept[anna.person], had);
      expect(addresses.addresses, remembered);
    });

    test('a password manager giving its output only on use is asked again, '
        'for the passkey just made alone', () async {
      await add();
      expect(passkeys.asked, ['create', 'get']);
      expect(passkeys.lastAllowed, hasLength(1));
    });

    test('one giving it at creation is asked once', () async {
      passkeys.prfAtCreation = true;
      await add();
      expect(passkeys.asked, ['create']);
    });

    test('is not kept without an output, the right password or the right '
        'code', () async {
      passkeys.givesPrf = false;
      await expectLater(
        passwords.makePasskey(),
        failsWith(PasswordProblem.passkeyNoPrf),
      );
      passkeys.givesPrf = true;
      final made = await passwords.makePasskey();
      await expectLater(
        passwords.keepPasskey(made, password: 'wrong', code: fakeTotpCode),
        failsWith(PasswordProblem.wrongCredentials),
      );
      await expectLater(
        passwords.keepPasskey(made, password: 'correct horse', code: '000000'),
        failsWith(PasswordProblem.wrongCredentials),
      );
      expect(anna.passkeys, isEmpty);
    });

    test('needs the keys on this device', () async {
      await keys.forgetAllBut(null);
      await expectLater(
        passwords.makePasskey(),
        failsWith(PasswordProblem.keysMissing),
      );
      expect(passkeys.asked, isEmpty);
    });

    test('once removed, or its sheet closed, signs nobody in', () async {
      await add();
      await passwords.removePasskey(
        anna.passkeys.values.single.passkey.id,
        password: 'correct horse',
        code: fakeTotpCode,
      );
      await auth.signOut();
      await expectLater(
        passwords.signInWithPasskey(),
        failsWith(PasswordProblem.passkeyRefused),
      );
      passkeys.refuse = PasskeyRefusal.cancelled;
      await expectLater(
        passwords.signInWithPasskey(),
        failsWith(PasswordProblem.passkeyCancelled),
      );
      expect(auth.status, const SignedOut());
    });

    test('keys the instance swapped for others are refused', () async {
      await add();
      final id = anna.passkeys.keys.single;
      anna.passkeys[id] = (
        passkey: anna.passkeys[id]!.passkey,
        keys: FakeAccountCrypto.wrap('mallory', crypto.keysNumbered(99)),
      );
      await auth.signOut();
      await expectLater(
        passwords.signInWithPasskey(),
        failsWith(PasswordProblem.instanceUnproven),
      );
      expect(auth.status, const SignedOut());
    });
  });

  group('signing in', () {
    late FakePasswordAccount anna;

    setUp(() {
      anna = gateway.addAccount(
        'anna@example.org',
        password: 'correct horse',
        crypto: crypto,
      );
    });

    test('with the password and a code opens the keys, and entering puts the '
        'session, the keys and the address in place', () async {
      final unlocked = await passwords.unlock(
        ' anna@example.org',
        'correct horse',
      );
      final pending = await passwords.signIn(
        unlocked,
        totpCode: fakeTotpCode,
        language: 'en',
      );

      expect(pending.needsAuthenticator, isFalse);
      expect(pending.grant!.authUserId, anna.person);
      expect(auth.status, const SignedOut());
      expect(keys.kept, isEmpty);

      await passwords.enter(pending);
      await settle();

      expect(
        auth.status,
        SignedIn(authUserId: anna.person, isIdentified: true),
      );
      expect(keys.kept.keys, [anna.person]);
      expect(keys.kept[anna.person], pending.keys);
      expect(addresses.addresses[anna.person], 'anna@example.org');
    });

    test("an account waiting for the instance's operator signs in to its "
        "wait (Halkyon's ADR 0021, D31): the device keeps it, with no "
        "session, and nobody's keys", () async {
      await keys.keep('ada', crypto.keysNumbered(1));
      final wait = fakeWaitOf(
        anna.person,
      ).standing(AccountWaitState.suspended);
      gateway.accountWaits[anna.person] = wait;
      final unlocked = await passwords.unlock(
        'anna@example.org',
        'correct horse',
      );

      await expectLater(
        passwords.signIn(unlocked, totpCode: fakeTotpCode, language: 'en'),
        throwsA(isA<AccountWaits>().having((w) => w.wait, 'wait', wait)),
      );
      await settle();

      expect(auth.status, Waiting(wait));
      expect(auth.usedSessions, isEmpty);
      expect(keys.kept, isEmpty);
    });

    test('is refused alike for a wrong password or code, signing nobody in, '
        'and begins a new challenge for the next try', () async {
      final wrong = await passwords.unlock('anna@example.org', 'wrong');
      await expectLater(
        passwords.signIn(wrong, totpCode: fakeTotpCode, language: 'en'),
        failsWith(PasswordProblem.wrongCredentials),
      );
      final right = await passwords.unlock(
        'anna@example.org',
        'correct horse',
      );
      await expectLater(
        passwords.signIn(right, totpCode: '000000', language: 'en'),
        failsWith(PasswordProblem.wrongCredentials),
      );

      await passwords.signIn(right, totpCode: fakeTotpCode, language: 'en');

      expect(gateway.calls.where((call) => call == 'begin'), hasLength(3));
      expect(auth.status, const SignedOut());
      expect(keys.kept, isEmpty);
    });

    test('begins a new challenge once the old one has grown old', () async {
      final unlocked = await withClock(
        Clock.fixed(DateTime.utc(2026, 10, 20, 12)),
        () => passwords.unlock('anna@example.org', 'correct horse'),
      );

      await withClock(
        Clock.fixed(DateTime.utc(2026, 10, 20, 12, 2)),
        () =>
            passwords.signIn(unlocked, totpCode: fakeTotpCode, language: 'en'),
      );

      expect(gateway.calls, ['begin', 'begin', 'complete']);
    });

    test('trusts nothing of an instance that cannot prove it holds the '
        "password's verifier", () async {
      gateway.provesPassword = false;
      final unlocked = await passwords.unlock(
        'anna@example.org',
        'correct horse',
      );

      await expectLater(
        passwords.signIn(unlocked, totpCode: fakeTotpCode, language: 'en'),
        failsWith(PasswordProblem.instanceUnproven),
      );
    });

    test('of a setup never finished takes a code by mail, an authenticator '
        'then set up with the pending session', () async {
      final carla = gateway.addAccount(
        'carla@example.org',
        password: 'battery staple',
        crypto: crypto,
        finished: false,
      );
      final unlocked = await passwords.unlock(
        'carla@example.org',
        'battery staple',
      );
      await expectLater(
        passwords.signIn(unlocked, language: 'en'),
        failsWith(PasswordProblem.setupIncomplete),
      );
      final request = await passwords.sendCode(
        'carla@example.org',
        language: 'en',
        purpose: MailCodePurpose.finishSetup,
      );

      final pending = await passwords.signIn(
        unlocked,
        request: request,
        code: gateway.codeFor('carla@example.org'),
        language: 'en',
      );
      expect(pending.needsAuthenticator, isTrue);
      final setup = await passwords.enrol(
        name: 'Phone',
        label: 'carla@example.org',
        pending: pending,
      );
      // The pending session alone confirms none (the fourth reading).
      await expectLater(
        passwords.confirm(setup.id, '123 456', pending: pending),
        throwsA(const PasswordFailed(PasswordProblem.wrongCredentials)),
      );
      final codes = await passwords.confirm(
        setup.id,
        '123 456',
        unlocked: unlocked,
        pending: pending,
      );

      expect(codes, hasLength(10));
      expect(carla.finished, isTrue);
      expect(auth.status, const SignedOut());
    });
  });

  test('an account whose setup never finished deletes itself with the '
      'password and a code by mail asked for deleting, nothing less', () async {
    gateway.addAccount(
      'carla@example.org',
      password: 'battery staple',
      crypto: crypto,
      finished: false,
    );
    final unlocked = await passwords.unlock(
      'carla@example.org',
      'battery staple',
    );
    final request = await passwords.sendCode(
      'carla@example.org',
      language: 'en',
      purpose: MailCodePurpose.finishSetup,
    );
    await passwords.enter(
      await passwords.signIn(
        unlocked,
        request: request,
        code: gateway.codeFor('carla@example.org'),
        language: 'en',
      ),
    );
    await settle();

    await expectLater(
      passwords.deleteAccount(password: 'battery staple'),
      failsWith(PasswordProblem.wrongCredentials),
    );
    final mailed = await passwords.mailDeletionCode(language: 'en');
    expect(mailed.address, 'carla@example.org');
    expect(gateway.mailed.last.purpose, MailCodePurpose.deletion);
    await passwords.deleteAccount(
      password: 'battery staple',
      request: mailed.request,
      code: gateway.codeFor('carla@example.org'),
    );
    expect(gateway.accounts, isNot(contains('carla@example.org')));
  });

  group('signing up', () {
    test('makes the account with the address a code proves, pending until '
        'its authenticator is set up', () async {
      final material = await passwords.makePassword('a new password');
      final request = await passwords.sendCode(
        'ben@example.org',
        language: 'de',
        purpose: MailCodePurpose.signUp,
      );

      final pending = await passwords.signUp(
        material,
        address: 'ben@example.org',
        request: request,
        code: gateway.codeFor('ben@example.org'),
        handle: 'ben',
      );

      expect(pending.needsAuthenticator, isTrue);
      expect(pending.keys, material.keys);
      expect(gateway.mailed.single.language, 'de');
      expect(
        gateway.accounts['ben@example.org']!.password,
        'a new password',
      );
    });

    test('is refused for an address with a password already', () async {
      gateway.addAccount('anna@example.org', password: 'x', crypto: crypto);
      final request = await passwords.sendCode(
        'anna@example.org',
        language: 'en',
        purpose: MailCodePurpose.signUp,
      );

      await expectLater(
        passwords.signUp(
          await passwords.makePassword('another password'),
          address: 'anna@example.org',
          request: request,
          code: gateway.codeFor('anna@example.org'),
          handle: 'anna_again',
        ),
        failsWith(PasswordProblem.passwordExists),
      );
    });

    test('checks the handle against the code mailed for the sign-up, and '
        'for nothing else (ADR 0020, D29)', () async {
      final request = await passwords.sendCode(
        'ben@example.org',
        language: 'en',
        purpose: MailCodePurpose.signUp,
      );
      gateway.handles['someone-else'] = 'anna';

      expect(
        await passwords.checkSignUpHandle(request: request, handle: 'ben'),
        isNull,
      );
      expect(
        await passwords.checkSignUpHandle(request: request, handle: 'Anna'),
        HandleProblem.taken,
      );
      final reset = await passwords.sendCode(
        'ben@example.org',
        language: 'en',
        purpose: MailCodePurpose.accountReset,
      );
      await expectLater(
        passwords.checkSignUpHandle(request: reset, handle: 'ben'),
        failsWith(PasswordProblem.mailCodeExpired),
      );
      expect(gateway.handlesChecked, ['ben', 'Anna']);
    });

    test('is refused a handle taken meanwhile before the code is used, '
        'which signs up with another', () async {
      final material = await passwords.makePassword('a new password');
      final request = await passwords.sendCode(
        'ben@example.org',
        language: 'en',
        purpose: MailCodePurpose.signUp,
      );
      gateway.handles['someone-else'] = 'ben';
      final code = gateway.codeFor('ben@example.org');

      await expectLater(
        passwords.signUp(
          material,
          address: 'ben@example.org',
          request: request,
          code: code,
          handle: 'ben',
        ),
        failsWith(PasswordProblem.handleTaken),
      );
      expect(gateway.accounts, isEmpty);

      await passwords.signUp(
        material,
        address: 'ben@example.org',
        request: request,
        code: code,
        handle: 'ben_k',
      );
      expect(
        gateway.handles[gateway.accounts['ben@example.org']!.person],
        'ben_k',
      );
    });
  });

  group('signed in', () {
    test('one with an address and no password given one keeps the account, '
        'a code mailed there proving them, the keys and the address '
        'kept', () async {
      final dana = gateway.addAddressOnly('dana@example.org').person;
      auth.signIn(dana);
      final request = await passwords.sendCode(
        'dana@example.org',
        language: 'en',
        purpose: MailCodePurpose.firstPassword,
      );

      final material = await passwords.makePassword('her password');
      // Without the handle it lacks, before the code is used (ADR 0020,
      // D28).
      await expectLater(
        passwords.setPassword(
          material,
          address: 'dana@example.org',
          request: request,
          code: gateway.codeFor('dana@example.org'),
        ),
        failsWith(PasswordProblem.handleInvalid),
      );
      await passwords.setPassword(
        material,
        address: 'dana@example.org',
        request: request,
        code: gateway.codeFor('dana@example.org'),
        handle: 'dana',
      );

      expect(auth.status, SignedIn(authUserId: dana, isIdentified: true));
      expect(keys.kept[dana], material.keys);
      expect(addresses.addresses[dana], 'dana@example.org');
      expect(gateway.handles[dana], 'dana');
    });

    test('someone signed up anew gets new keys, never the keys kept on the '
        'device for another', () async {
      await keys.keep('someone-else', crypto.keysNumbered(1));

      final material = await passwords.makePassword('a new password');

      expect(material.keys, isNot(crypto.keysNumbered(1)));
    });

    test("keeps only the signed-in person's keys: another signing in, or "
        'signing out, takes the others away', () async {
      auth.signIn('ada');
      await keys.keep('ada', crypto.keysNumbered(1));
      await keys.keep('someone-else', crypto.keysNumbered(2));

      await auth.signOut();
      await settle();

      expect(keys.kept, isEmpty);
    });

    group('with a password and an authenticator', () {
      late FakePasswordAccount anna;

      setUp(() async {
        anna = gateway.addAccount(
          'anna@example.org',
          password: 'correct horse',
          crypto: crypto,
        );
        final pending = await passwords.signIn(
          await passwords.unlock('anna@example.org', 'correct horse'),
          totpCode: fakeTotpCode,
          language: 'en',
        );
        await passwords.enter(pending);
        await settle();
      });

      test('changes the password with the old one and a code, the keys '
          'staying', () async {
        await passwords.changePassword(
          oldPassword: 'correct horse',
          newPassword: 'better horse',
          totpCode: fakeTotpCode,
        );

        expect(anna.password, 'better horse');
        final unlocked = await passwords.unlock(
          'anna@example.org',
          'better horse',
        );
        final again = await passwords.signIn(
          unlocked,
          totpCode: fakeTotpCode,
          language: 'en',
        );
        expect(again.keys, keys.kept[anna.person]);
      });

      test('refuses a change with a wrong old password, and without the '
          'keys on the device', () async {
        await expectLater(
          passwords.changePassword(
            oldPassword: 'wrong',
            newPassword: 'better horse',
            totpCode: fakeTotpCode,
          ),
          failsWith(PasswordProblem.wrongCredentials),
        );
        keys.kept.clear();
        await expectLater(
          passwords.changePassword(
            oldPassword: 'correct horse',
            newPassword: 'better horse',
            totpCode: fakeTotpCode,
          ),
          failsWith(PasswordProblem.keysMissing),
        );
        expect(anna.password, 'correct horse');
      });

      test("takes no address while signed in: a device that doesn't know it "
          'changes the password, and asks for one only to mail a code for '
          'deleting', () async {
        addresses.addresses.clear();
        await passwords.changePassword(
          oldPassword: 'correct horse',
          newPassword: 'better horses',
          totpCode: fakeTotpCode,
        );
        expect(anna.password, 'better horses');

        final calls = gateway.calls.length;
        await expectLater(
          passwords.mailDeletionCode(language: 'en'),
          failsWith(PasswordProblem.addressUnknown),
        );
        expect(gateway.calls, hasLength(calls));
        expect(
          (await passwords.mailDeletionCode(
            language: 'en',
            address: ' anna@example.org ',
          )).address,
          'anna@example.org',
        );
      });

      test('deletes the account with the password and a code alone, then '
          'signed out here; a wrong one or none deletes nothing', () async {
        await expectLater(
          passwords.deleteAccount(
            password: 'wrong',
            totpCode: fakeTotpCode,
          ),
          failsWith(PasswordProblem.wrongCredentials),
        );
        await expectLater(
          passwords.deleteAccount(password: 'correct horse'),
          failsWith(PasswordProblem.wrongCredentials),
        );
        expect(gateway.accounts, contains('anna@example.org'));
        expect(auth.status, isA<SignedIn>());

        await passwords.deleteAccount(
          password: 'correct horse',
          totpCode: fakeTotpCode,
        );

        expect(gateway.accounts, isNot(contains('anna@example.org')));
        expect(auth.status, const SignedOut());
      });

      test('makes a new recovery phrase, which the instance takes for the '
          'password and a code alone', () async {
        final phrase = await passwords.newPhrase();
        final before = anna.recoveryKeys;
        await expectLater(
          passwords.keepPhrase(
            phrase,
            password: 'correct horse',
            code: '000000',
          ),
          failsWith(PasswordProblem.wrongCredentials),
        );
        await expectLater(
          passwords.keepPhrase(
            phrase,
            password: 'wrong',
            code: fakeTotpCode,
          ),
          failsWith(PasswordProblem.wrongCredentials),
        );
        expect(anna.recoveryKeys, same(before));

        await passwords.keepPhrase(
          phrase,
          password: 'correct horse',
          code: fakeTotpCode,
        );

        await auth.signOut();
        final pending = await passwords.resetPassword(
          address: 'anna@example.org',
          phrase: otherFakePhrase,
          newPassword: 'after the phrase',
          totpCode: fakeTotpCode,
          language: 'en',
        );
        expect(pending.grant!.authUserId, anna.person);
      });

      test('says what keeps the account', () async {
        final security = await passwords.security();

        expect(security.offered, isTrue);
        expect(security.hasPassword, isTrue);
        expect(security.finished, isTrue);
        expect(security.keysHere, isTrue);
      });

      test("says what keeps the account where the keyring can't be read, "
          'the keys counted as not here (the reading of the fixes)', () async {
        final unreadable = PasswordRepository(
          gateway,
          crypto,
          _UnreadableKeys(),
          auth,
          addresses,
        );
        addTearDown(unreadable.dispose);

        final security = await unreadable.security();

        expect(security.hasPassword, isTrue);
        expect(security.keysHere, isFalse);
      });
    });
  });

  group('getting back in', () {
    late FakePasswordAccount anna;

    setUp(() {
      anna = gateway.addAccount(
        'anna@example.org',
        password: 'correct horse',
        crypto: crypto,
      );
    });

    test('with the recovery phrase sets a new password, the keys '
        'staying; a wrong phrase opens nothing', () async {
      await expectLater(
        passwords.resetPassword(
          address: 'anna@example.org',
          phrase: otherFakePhrase,
          newPassword: 'a new password',
          totpCode: fakeTotpCode,
          language: 'en',
        ),
        failsWith(PasswordProblem.phraseDoesNotFit),
      );
      await expectLater(
        passwords.resetPassword(
          address: 'anna@example.org',
          phrase: 'too short',
          newPassword: 'a new password',
          totpCode: fakeTotpCode,
          language: 'en',
        ),
        failsWith(PasswordProblem.notAPhrase),
      );

      final pending = await passwords.resetPassword(
        address: 'anna@example.org',
        phrase: fakePhrase,
        newPassword: 'a new password',
        totpCode: fakeTotpCode,
        language: 'en',
      );

      expect(anna.password, 'a new password');
      expect(pending.keys, crypto.keysNumbered(200));
    });

    test('a lost authenticator: the password and a code by mail ask, 72 '
        'hours on', () async {
      final now = DateTime.utc(2026, 10, 20, 12);
      final unlocked = await passwords.unlock(
        'anna@example.org',
        'correct horse',
      );
      final request = await passwords.sendCode(
        'anna@example.org',
        language: 'en',
        purpose: MailCodePurpose.authenticatorReset,
      );

      final at = await withClock(
        Clock.fixed(now),
        () => passwords.resetAuthenticator(
          unlocked,
          language: 'en',
          request: request,
          code: gateway.codeFor('anna@example.org'),
        ),
      );

      expect(at, now.add(fakeResetDelay));
      await expectLater(
        withClock(
          Clock.fixed(now),
          () => passwords.signIn(unlocked, language: 'en'),
        ),
        throwsA(
          isA<PasswordFailed>()
              .having((f) => f.problem, 'problem', PasswordProblem.notDue)
              .having((f) => f.takesEffectAt, 'takesEffectAt', at),
        ),
      );
      final pending = await withClock(
        Clock.fixed(at),
        () => passwords.signIn(unlocked, language: 'en'),
      );
      expect(pending.needsAuthenticator, isTrue);
    });

    test('a lost password without the phrase: the account reset, 72 hours '
        'on, with new keys or, with the phrase, the old', () async {
      final now = DateTime.utc(2026, 10, 20, 12);
      Future<({String request, String code})> mailed() async {
        final request = await passwords.sendCode(
          'anna@example.org',
          language: 'en',
          purpose: MailCodePurpose.accountReset,
        );
        return (request: request, code: gateway.codeFor('anna@example.org'));
      }

      final start = await mailed();
      final at = await withClock(
        Clock.fixed(now),
        () => passwords.startAccountReset(
          address: 'anna@example.org',
          language: 'en',
          request: start.request,
          code: start.code,
        ),
      );
      final kept = await passwords.keepKeys(
        address: 'anna@example.org',
        phrase: fakePhrase,
        newPassword: 'after the reset',
      );
      final early = await mailed();
      await expectLater(
        withClock(
          Clock.fixed(now),
          () => passwords.completeAccountReset(
            kept,
            address: 'anna@example.org',
            request: early.request,
            code: early.code,
          ),
        ),
        throwsA(
          isA<PasswordFailed>().having(
            (f) => f.takesEffectAt,
            'takesEffectAt',
            at,
          ),
        ),
      );

      final due = await mailed();
      final pending = await withClock(
        Clock.fixed(at),
        () => passwords.completeAccountReset(
          kept,
          address: 'anna@example.org',
          request: due.request,
          code: due.code,
        ),
      );

      expect(pending.needsAuthenticator, isTrue);
      expect(pending.keys, crypto.keysNumbered(200));
      expect(anna.password, 'after the reset');
      expect(anna.finished, isFalse);
    });
  });
}
