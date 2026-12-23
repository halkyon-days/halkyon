import 'dart:typed_data';

import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_app/testing.dart';

import 'states.dart';

/// A state of setting up at [step], [busy] or not, with [problem] or none.
Matcher at(
  AccountSetupStep step, {
  bool busy = false,
  PasswordProblem? problem,
}) => isA<AccountSetupState>()
    .having((state) => state.step, 'step', step)
    .having((state) => state.busy, 'busy', busy)
    .having((state) => state.problem?.problem, 'problem', problem);

void main() {
  late FakeAuthGateway auth;
  late FakePasswordGateway gateway;
  late FakeAccountCrypto crypto;
  late PasswordRepository passwords;
  late DateTime now;

  setUp(() {
    now = DateTime.utc(2026, 10, 20, 12);
    auth = FakeAuthGateway(status: const SignedOut());
    gateway = FakePasswordGateway(auth);
    crypto = FakeAccountCrypto();
    passwords = PasswordRepository(
      gateway,
      crypto,
      MemoryAccountKeyStore(),
      auth,
      MemorySignInAddresses(),
    );
  });
  tearDown(() => passwords.dispose());

  AccountSetupCubit setUpAs(
    AccountSetupMode mode, {
    String? address,
    bool hasHandle = false,
    String? phrase,
  }) {
    final cubit = AccountSetupCubit(
      passwords,
      mode: mode,
      language: 'en',
      address: address,
      hasHandle: hasHandle,
      phrase: phrase,
    );
    addTearDown(cubit.close);
    return cubit;
  }

  /// The words the check asks for, typed back right.
  List<String> wordsAsked(AccountSetupState state) => [
    for (final position in state.checked) wordsOf(state.phrase)[position],
  ];

  test('the words checked twice at once, as Enter in the last field and '
      'the button, mail one code: a step under way takes no other (22 Nov '
      '2026: the code came twice)', () async {
    final cubit = setUpAs(AccountSetupMode.signUp)
      ..addressEntered('anna@example.org');
    await cubit.passwordEntered('correct horse', 'correct horse');
    cubit.phraseWrittenDown();

    await Future.wait([
      cubit.phraseChecked(wordsAsked(cubit.state)),
      cubit.phraseChecked(wordsAsked(cubit.state)),
    ]);

    expect(gateway.calls, ['sendCode']);
    expect(cubit.state, at(AccountSetupStep.handle));
  });

  test('creates an account: the address, the password twice, the phrase '
      'shown and three words typed back, then the handle while the code '
      'mailed travels (ADR 0020, D29), the code, the authenticator and the '
      'recovery codes, signed in only at the end', () async {
    final cubit = setUpAs(AccountSetupMode.signUp);
    expect(cubit.state, at(AccountSetupStep.address));

    expect(await statesNow(cubit, () => cubit.addressEntered('anna')), [
      at(AccountSetupStep.address, problem: PasswordProblem.notAnAddress),
    ]);
    expect(
      await statesNow(cubit, () => cubit.addressEntered(' anna@example.org ')),
      [at(AccountSetupStep.password)],
    );
    expect(cubit.state.address, 'anna@example.org');

    // Shorter than 12 characters: refused on the device, nothing sent.
    await cubit.passwordEntered('short horse', 'short horse');
    expect(cubit.state.step, AccountSetupStep.password);
    expect(cubit.state.problem?.problem, PasswordProblem.passwordTooShort);
    expect(gateway.calls, isEmpty);
    await cubit.passwordEntered('correct horse', 'correct hrose');
    expect(cubit.state.passwordsDiffer, isTrue);
    expect(gateway.calls, isEmpty);
    expect(
      await statesOf(
        cubit,
        () => cubit.passwordEntered('correct horse', 'correct horse'),
      ),
      [
        isA<AccountSetupState>().having(
          (state) => state.passwordsDiffer,
          'passwordsDiffer',
          isFalse,
        ),
        at(AccountSetupStep.password, busy: true),
        at(AccountSetupStep.phrase, busy: true),
        at(AccountSetupStep.phrase),
      ],
    );
    expect(cubit.state.phrase, fakePhrase);

    cubit.phraseWrittenDown();
    expect(cubit.state, at(AccountSetupStep.phraseCheck));
    expect(cubit.state.checked, hasLength(3));
    await cubit.phraseChecked(['wrong', 'wrong', 'wrong']);
    expect(cubit.state.phraseWrong, isTrue);
    // Nothing reached the instance before the phrase was checked.
    expect(gateway.calls, isEmpty);

    expect(
      await statesOf(cubit, () => cubit.phraseChecked(wordsAsked(cubit.state))),
      [
        isA<AccountSetupState>().having(
          (state) => state.phraseWrong,
          'phraseWrong',
          isFalse,
        ),
        at(AccountSetupStep.phraseCheck, busy: true),
        at(AccountSetupStep.handle, busy: true),
        at(AccountSetupStep.handle),
      ],
    );
    expect(gateway.calls, ['sendCode']);

    // Checked as it is typed, against the code mailed for it.
    expect(await cubit.checkHandle('admin'), HandleProblem.reserved);
    expect(await cubit.checkHandle('anna'), isNull);
    expect(gateway.calls, [
      'sendCode',
      'checkSignUpHandle',
      'checkSignUpHandle',
    ]);
    cubit.handleEntered(' @ ');
    expect(
      cubit.state,
      at(AccountSetupStep.handle, problem: PasswordProblem.handleInvalid),
    );
    cubit.handleEntered(' @anna ');
    expect(cubit.state, at(AccountSetupStep.mailCode));
    expect(cubit.state.handle, 'anna');

    await cubit.mailCodeEntered('CODE-9');
    expect(
      cubit.state,
      at(AccountSetupStep.mailCode, problem: PasswordProblem.wrongMailCode),
    );
    expect(
      await statesOf(
        cubit,
        () => cubit.mailCodeEntered(gateway.codeFor('anna@example.org')),
      ),
      [
        at(AccountSetupStep.mailCode, busy: true),
        at(AccountSetupStep.authenticator, busy: true),
        at(AccountSetupStep.authenticator),
      ],
    );
    expect(auth.status, const SignedOut());

    await cubit.authenticatorCodeEntered('000000');
    expect(
      cubit.state,
      at(AccountSetupStep.authenticator, problem: PasswordProblem.wrongCode),
    );
    await cubit.authenticatorCodeEntered(fakeTotpCode);
    expect(cubit.state, at(AccountSetupStep.recoveryCodes));
    expect(cubit.state.recoveryCodes, hasLength(10));
    expect(auth.status, const SignedOut());

    expect(await statesOf(cubit, cubit.recoveryCodesKept), [
      at(AccountSetupStep.recoveryCodes, busy: true),
      at(AccountSetupStep.done, busy: true),
      at(AccountSetupStep.done),
    ]);
    final account = gateway.accounts['anna@example.org']!;
    expect(
      auth.status,
      SignedIn(authUserId: account.person, isIdentified: true),
    );
    expect(account.password, 'correct horse');
    expect(gateway.handles[account.person], 'anna');
  });

  test('a handle taken meanwhile goes back to the handle, saying so, the '
      'code left for the next', () async {
    final cubit = setUpAs(AccountSetupMode.signUp)
      ..addressEntered('anna@example.org');
    await cubit.passwordEntered('correct horse', 'correct horse');
    cubit.phraseWrittenDown();
    await cubit.phraseChecked(wordsAsked(cubit.state));
    expect(await cubit.checkHandle('anna'), isNull);
    cubit.handleEntered('anna');
    gateway.handles['someone-else'] = 'Anna';
    final code = gateway.codeFor('anna@example.org');

    await cubit.mailCodeEntered(code);
    expect(
      cubit.state,
      at(AccountSetupStep.handle, problem: PasswordProblem.handleTaken),
    );
    expect(gateway.accounts, isEmpty);

    cubit.handleEntered('anna_m');
    await cubit.mailCodeEntered(code);
    expect(cubit.state, at(AccountSetupStep.authenticator));
    expect(
      gateway.handles[gateway.accounts['anna@example.org']!.person],
      'anna_m',
    );
  });

  test('an address that has an account already goes back to the address, '
      'saying so', () async {
    gateway.addAccount(
      'anna@example.org',
      password: 'correct horse',
      crypto: crypto,
    );
    final cubit = setUpAs(AccountSetupMode.signUp)
      ..addressEntered('anna@example.org');
    await cubit.passwordEntered('another horse', 'another horse');
    cubit.phraseWrittenDown();
    await cubit.phraseChecked(wordsAsked(cubit.state));
    cubit.handleEntered('anna');

    await cubit.mailCodeEntered(gateway.codeFor('anna@example.org'));

    expect(
      cubit.state,
      at(AccountSetupStep.address, problem: PasswordProblem.passwordExists),
    );
    expect(auth.status, const SignedOut());
  });

  /// Signs in the person of an account at [address] without a password,
  /// as codes by mail left accounts; their id.
  Future<String> signedInWithAddress(String address) async {
    final person = gateway.addAddressOnly(address).person;
    await auth.useSession(SessionGrant(person, 'session-1'));
    return person;
  }

  test('gives a signed-in person with an address a password, a code mailed '
      'there proving them, the session staying theirs, and their first '
      'handle (ADR 0020, D28)', () async {
    final person = await signedInWithAddress('anna@example.org');
    // The device doesn't know the address: it asks for it.
    final cubit = setUpAs(AccountSetupMode.setPassword)
      ..addressEntered('anna@example.org');
    await cubit.passwordEntered('correct horse', 'correct horse');
    cubit.phraseWrittenDown();
    await cubit.phraseChecked(wordsAsked(cubit.state));
    expect(cubit.state, at(AccountSetupStep.handle));
    // Checked as theirs: no code request names a sign-up.
    expect(await cubit.checkHandle('anna'), isNull);
    expect(gateway.calls.last, 'checkHandle');
    cubit.handleEntered('anna');
    expect(cubit.state, at(AccountSetupStep.mailCode));
    expect(gateway.mailed.last.purpose, MailCodePurpose.firstPassword);

    await cubit.mailCodeEntered(gateway.codeFor('anna@example.org'));
    await cubit.authenticatorCodeEntered(fakeTotpCode);
    await cubit.recoveryCodesKept();

    expect(cubit.state, at(AccountSetupStep.done));
    expect(gateway.accountOf(person).finished, isTrue);
    expect((auth.status as SignedIn).authUserId, person);
    expect(gateway.handles[person], 'anna');
  });

  test('asks no handle of a signed-in person who has one, and sends '
      'none', () async {
    final person = await signedInWithAddress('anna@example.org');
    gateway.handles[person] = 'anna';
    final cubit = setUpAs(AccountSetupMode.setPassword, hasHandle: true)
      ..addressEntered('anna@example.org');
    await cubit.passwordEntered('correct horse', 'correct horse');
    cubit.phraseWrittenDown();
    await cubit.phraseChecked(wordsAsked(cubit.state));
    expect(cubit.state, at(AccountSetupStep.mailCode));

    await cubit.mailCodeEntered(gateway.codeFor('anna@example.org'));
    expect(cubit.state, at(AccountSetupStep.authenticator));
    expect(gateway.handles[person], 'anna');
  });

  test('where the device knows the address, starts at the password and '
      'mails the code there for a first password', () async {
    final person = await signedInWithAddress('anna@example.org');
    gateway.handles[person] = 'anna';

    final cubit = setUpAs(
      AccountSetupMode.setPassword,
      address: 'anna@example.org',
      hasHandle: true,
    );
    expect(cubit.state, at(AccountSetupStep.password));
    await cubit.passwordEntered('another horse', 'another horse');
    cubit.phraseWrittenDown();
    await cubit.phraseChecked(wordsAsked(cubit.state));

    expect(cubit.state, at(AccountSetupStep.mailCode));
    expect(gateway.mailed.last.purpose, MailCodePurpose.firstPassword);
    await cubit.mailCodeEntered(gateway.codeFor('anna@example.org'));
    expect(cubit.state, at(AccountSetupStep.authenticator));
    expect(gateway.accountOf(person).password, 'another horse');
  });

  test('asks for the address a signed-in person has where the device '
      "doesn't know it", () {
    final cubit = setUpAs(AccountSetupMode.setPassword);
    expect(cubit.state, at(AccountSetupStep.address));
  });

  test('refuses a password to a signed-in person without an address, '
      'whatever address they type: a code mailed to their own is the only '
      'proof (ADR 0020, D36)', () async {
    // Someone with no account at an address, as GitHub alone left them.
    await auth.useSession(const SessionGrant('person-1', 'session-1'));
    final cubit = setUpAs(AccountSetupMode.setPassword)
      ..addressEntered('gina@example.org');
    await cubit.passwordEntered('correct horse', 'correct horse');
    cubit.phraseWrittenDown();
    await cubit.phraseChecked(wordsAsked(cubit.state));
    cubit.handleEntered('gina');

    await cubit.mailCodeEntered(gateway.codeFor('gina@example.org'));

    expect(
      cubit.state,
      at(AccountSetupStep.mailCode, problem: PasswordProblem.wrongCredentials),
    );
    expect(gateway.accounts, isEmpty);
    expect(gateway.handles, isEmpty);
  });

  test('refuses another address than their own to a signed-in person, back '
      'at the address', () async {
    gateway.addAccount(
      'anna@example.org',
      password: 'correct horse',
      crypto: crypto,
    );
    final person = await signedInWithAddress('ben@example.org');
    final cubit = setUpAs(AccountSetupMode.setPassword)
      ..addressEntered('anna@example.org');
    await cubit.passwordEntered('another horse', 'another horse');
    cubit.phraseWrittenDown();
    await cubit.phraseChecked(wordsAsked(cubit.state));
    cubit.handleEntered('ben');

    await cubit.mailCodeEntered(gateway.codeFor('anna@example.org'));

    expect(
      cubit.state,
      at(AccountSetupStep.address, problem: PasswordProblem.otherAddressLinked),
    );
    expect(gateway.accountOf(person).password, isNull);
  });

  group("finishing an account's reset", () {
    late FakePasswordAccount account;

    setUp(() async {
      account = gateway.addAccount(
        'anna@example.org',
        password: 'forgotten',
        crypto: crypto,
      );
      await withClock(Clock(() => now), () async {
        final request = await passwords.sendCode(
          'anna@example.org',
          language: 'en',
          purpose: MailCodePurpose.accountReset,
        );
        await passwords.startAccountReset(
          address: 'anna@example.org',
          language: 'en',
          request: request,
          code: gateway.codeFor('anna@example.org'),
        );
      });
    });

    Future<void> atNow(Future<void> Function() body) =>
        withClock(Clock(() => now), body);

    test(
      'is refused before it is due, saying when, and after it gives new '
      'keys, a new phrase and an authenticator, then signs in',
      () => atNow(
        () async {
          final cubit = setUpAs(
            AccountSetupMode.finishReset,
            address: 'anna@example.org',
          );
          expect(cubit.state, at(AccountSetupStep.password));
          await cubit.passwordEntered('a new horse here', 'a new horse here');
          expect(cubit.state, at(AccountSetupStep.phrase));
          cubit.phraseWrittenDown();
          await cubit.phraseChecked(wordsAsked(cubit.state));

          await cubit.mailCodeEntered(gateway.codeFor('anna@example.org'));
          expect(
            cubit.state,
            at(AccountSetupStep.mailCode, problem: PasswordProblem.notDue),
          );
          expect(cubit.state.problem?.takesEffectAt, now.add(fakeResetDelay));

          now = now.add(fakeResetDelay);
          await cubit.mailCodeResent();
          await cubit.mailCodeEntered(gateway.codeFor('anna@example.org'));
          expect(cubit.state, at(AccountSetupStep.authenticator));
          await cubit.authenticatorCodeEntered(fakeTotpCode);
          await cubit.recoveryCodesKept();

          expect(cubit.state, at(AccountSetupStep.done));
          expect(account.password, 'a new horse here');
          expect(
            auth.status,
            SignedIn(authUserId: account.person, isIdentified: true),
          );
        },
      ),
    );

    test(
      'with the recovery phrase keeps the old keys: no new phrase to '
      'write down',
      () => atNow(() async {
        final keysBefore = Uint8List.sublistView(account.encryptionPublicKey);
        now = now.add(fakeResetDelay);
        final cubit = setUpAs(
          AccountSetupMode.finishReset,
          address: 'anna@example.org',
          phrase: fakePhraseForTests,
        );

        expect(
          await statesOf(
            cubit,
            () => cubit.passwordEntered('a new horse here', 'a new horse here'),
          ),
          [
            // A cubit's first state goes out even when it equals the one it
            // started with.
            at(AccountSetupStep.password),
            at(AccountSetupStep.password, busy: true),
            at(AccountSetupStep.mailCode, busy: true),
            at(AccountSetupStep.mailCode),
          ],
        );
        await cubit.mailCodeEntered(gateway.codeFor('anna@example.org'));
        await cubit.authenticatorCodeEntered(fakeTotpCode);
        await cubit.recoveryCodesKept();

        expect(cubit.state, at(AccountSetupStep.done));
        expect(Uint8List.sublistView(account.encryptionPublicKey), keysBefore);
        expect(account.password, 'a new horse here');
      }),
    );
  });

  group("where new accounts wait for the instance's operator (Halkyon "
      "Halkyon's ADR 0021, D19, D31)", () {
    /// A sign-up up to the code mailed, with the handle `anna`.
    Future<AccountSetupCubit> upToTheCode() async {
      final cubit = setUpAs(AccountSetupMode.signUp)
        ..addressEntered('anna@example.org');
      await cubit.passwordEntered('correct horse', 'correct horse');
      cubit.phraseWrittenDown();
      await cubit.phraseChecked(wordsAsked(cubit.state));
      cubit.handleEntered('anna');
      return cubit;
    }

    test('the new account waits: the setup goes on to its authenticator and '
        "recovery codes with the wait's pass (22 Nov 2026), and the device "
        'keeps its wait in place of a session only once the codes are '
        'kept', () async {
      auth.offeredSignUps = SignUps.approval;
      final cubit = await upToTheCode();

      await cubit.mailCodeEntered(gateway.codeFor('anna@example.org'));

      final account = gateway.accounts['anna@example.org']!;
      expect(cubit.state, at(AccountSetupStep.authenticator));
      expect(auth.status, const SignedOut());

      await cubit.authenticatorCodeEntered(fakeTotpCode);

      expect(cubit.state.step, AccountSetupStep.recoveryCodes);
      expect(cubit.state.recoveryCodes, isNotEmpty);
      expect(account.finished, isTrue);
      expect(auth.status, const SignedOut());

      await cubit.recoveryCodesKept();

      expect(
        auth.status,
        Waiting(fakeWaitOf(account.person, handle: 'anna')),
      );
      expect(auth.usedSessions, isEmpty);
      expect(cubit.state.step, AccountSetupStep.done);
    });

    test('closed, the code proves the address first, then the sign-up is '
        'refused, and nothing is made', () async {
      auth.offeredSignUps = SignUps.closed;
      final cubit = await upToTheCode();

      await cubit.mailCodeEntered(gateway.codeFor('anna@example.org'));

      expect(
        cubit.state,
        at(AccountSetupStep.mailCode, problem: PasswordProblem.signUpsClosed),
      );
      expect(gateway.accounts, isEmpty);
      expect(auth.status, const SignedOut());
    });

    test('closed, an account of before (an address, no password) still takes '
        'its password', () async {
      auth.offeredSignUps = SignUps.closed;
      gateway.addAddressOnly('anna@example.org');
      final cubit = await upToTheCode();

      await cubit.mailCodeEntered(gateway.codeFor('anna@example.org'));

      expect(cubit.state, at(AccountSetupStep.authenticator));
    });
  });
}
