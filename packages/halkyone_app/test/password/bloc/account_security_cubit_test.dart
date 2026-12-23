import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_app/testing.dart';

import 'states.dart';

void main() {
  late FakeAuthGateway auth;
  late FakePasswordGateway gateway;
  late FakeAccountCrypto crypto;
  late PasswordRepository passwords;
  late FakePasswordAccount anna;

  setUp(() async {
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
    gateway.calls.clear();
  });
  tearDown(() => passwords.dispose());

  group('what keeps the account', () {
    test('is read, and read anew after a change made through the '
        'repository wherever it was made', () async {
      final cubit = AccountSecurityCubit(passwords);
      addTearDown(cubit.close);

      expect(await statesOf(cubit, cubit.load), [
        isA<AccountSecurityState>()
            .having((state) => state.failed, 'failed', isFalse)
            .having((state) => state.security?.hasPassword, 'password', isTrue)
            .having((state) => state.security?.finished, 'finished', isTrue)
            .having((state) => state.security?.keysHere, 'keys here', isTrue)
            .having(
              (state) => state.security?.authenticators,
              'authenticators',
              hasLength(1),
            ),
      ]);

      final added = await passwords.enrol(name: 'Laptop', label: 'anna');
      await passwords.confirm(
        added.id,
        fakeTotpCode,
        password: 'correct horse',
        existingCode: fakeTotpCode,
      );
      await pumpEventQueue();

      expect(cubit.state.security?.authenticators, hasLength(2));
    });

    test('says it failed, keeping what it read before', () async {
      final cubit = AccountSecurityCubit(passwords);
      addTearDown(cubit.close);
      await cubit.load();
      final before = cubit.state.security;

      gateway.failing = const PasswordFailed(PasswordProblem.failed);
      await cubit.load();

      expect(cubit.state.failed, isTrue);
      expect(cubit.state.security, before);
    });

    test('carries the warning that a session was ended for its wrong '
        'proofs, until it is dismissed', () async {
      final ended = DateTime.utc(2026, 10, 19, 8, 30);
      anna.sessionEndedForProofsAt = ended;
      final cubit = AccountSecurityCubit(passwords);
      addTearDown(cubit.close);
      await cubit.load();
      expect(cubit.state.security?.sessionEndedAt, ended);

      await passwords.dismissSessionEndedWarning();
      await pumpEventQueue();

      expect(gateway.calls, contains('dismissSessionEndedWarning'));
      expect(anna.sessionEndedForProofsAt, isNull);
      expect(cubit.state.security?.sessionEndedAt, isNull);
    });

    test('carries the resets waiting, each with when it takes effect, '
        'until called off with the password and a code', () async {
      anna
        ..authenticatorReset = DateTime.utc(2026, 10, 24, 12)
        ..accountReset = DateTime.utc(2026, 10, 25, 12);
      final cubit = AccountSecurityCubit(passwords);
      addTearDown(cubit.close);
      await cubit.load();
      expect(
        cubit.state.security?.authenticatorResetAt,
        DateTime.utc(2026, 10, 24, 12),
      );
      expect(
        cubit.state.security?.accountResetAt,
        DateTime.utc(2026, 10, 25, 12),
      );

      await expectLater(
        passwords.callOffResets(password: 'correct horse', code: '000000'),
        throwsA(isA<PasswordFailed>()),
      );
      await passwords.callOffResets(
        password: 'correct horse',
        code: fakeTotpCode,
      );
      await pumpEventQueue();
      expect(cubit.state.security?.authenticatorResetAt, isNull);
      expect(cubit.state.security?.accountResetAt, isNull);
    });
  });

  group('a step of the account section', () {
    test('is busy, then holds its result', () async {
      final cubit = SecurityStepCubit<int>();
      addTearDown(cubit.close);

      expect(await statesOf(cubit, () => cubit.run(() async => 7)), [
        const SecurityStepState<int>(busy: true),
        const SecurityStepState<int>(result: 7),
      ]);
    });

    test('is busy, then shows its refusal', () async {
      final cubit = SecurityStepCubit<int>();
      addTearDown(cubit.close);

      final went = await cubit.run(
        () async => throw const PasswordFailed(PasswordProblem.wrongCode),
      );

      expect(went, isFalse);
      expect(
        cubit.state,
        const SecurityStepState<int>(
          problem: PasswordFailed(PasswordProblem.wrongCode),
        ),
      );
    });

    test('says two entries differ', () async {
      final cubit = SecurityStepCubit<bool>();
      addTearDown(cubit.close);

      expect(await statesNow(cubit, cubit.mismatched), [
        const SecurityStepState<bool>(mismatch: true),
      ]);
    });
  });

  group('adding an authenticator', () {
    /// A state of adding one at [step], [busy] or not, with [problem] or
    /// none.
    Matcher at(
      AddAuthenticatorStep step, {
      bool busy = false,
      PasswordProblem? problem,
    }) => isA<AddAuthenticatorState>()
        .having((state) => state.step, 'step', step)
        .having((state) => state.busy, 'busy', busy)
        .having((state) => state.problem?.problem, 'problem', problem);

    test("takes its code and the owner's proof (the password and a code "
        'from an authenticator added before), refusing a wrong one, nothing '
        'added meanwhile', () async {
      final cubit = AddAuthenticatorCubit(
        passwords,
        label: 'anna@example.org',
        name: 'Laptop',
        needsExistingCode: true,
      );
      addTearDown(cubit.close);

      expect(await statesOf(cubit, cubit.start), [
        at(AddAuthenticatorStep.enrolling, busy: true),
        at(AddAuthenticatorStep.code),
      ]);
      expect(cubit.state.setup?.uri, startsWith('otpauth://totp/'));

      expect(
        await statesOf(
          cubit,
          () => cubit.codeEntered(
            fakeTotpCode,
            password: 'correct horse',
            existingCode: '000000',
          ),
        ),
        [
          at(AddAuthenticatorStep.code, busy: true),
          at(
            AddAuthenticatorStep.code,
            problem: PasswordProblem.wrongCredentials,
          ),
        ],
      );
      await cubit.codeEntered(
        fakeTotpCode,
        password: 'wrong',
        existingCode: fakeTotpCode,
      );
      expect(
        cubit.state,
        at(
          AddAuthenticatorStep.code,
          problem: PasswordProblem.wrongCredentials,
        ),
      );
      await cubit.codeEntered(
        '000000',
        password: 'correct horse',
        existingCode: fakeTotpCode,
      );
      expect(
        cubit.state,
        at(AddAuthenticatorStep.code, problem: PasswordProblem.wrongCode),
      );
      expect(anna.authenticators.where((each) => each.confirmed), hasLength(1));

      expect(
        await statesOf(
          cubit,
          () => cubit.codeEntered(
            fakeTotpCode,
            password: 'correct horse',
            existingCode: fakeTotpCode,
          ),
        ),
        [
          at(AddAuthenticatorStep.code, busy: true),
          at(AddAuthenticatorStep.done),
        ],
      );
      expect(anna.authenticators.where((each) => each.confirmed), hasLength(2));
    });

    test('the first after a reset brings recovery codes, with the password '
        "alone (the fourth reading), without another's code", () async {
      anna.authenticators.clear();
      final cubit = AddAuthenticatorCubit(
        passwords,
        label: 'anna@example.org',
        name: 'Phone',
        needsExistingCode: false,
      );
      addTearDown(cubit.close);
      await cubit.start();

      await cubit.codeEntered(
        fakeTotpCode,
        password: 'wrong horse',
        existingCode: 'ignored',
      );
      expect(
        cubit.state,
        at(
          AddAuthenticatorStep.code,
          problem: PasswordProblem.wrongCredentials,
        ),
      );
      await cubit.codeEntered(
        fakeTotpCode,
        password: 'correct horse',
        existingCode: 'ignored',
      );

      expect(cubit.state, at(AddAuthenticatorStep.recoveryCodes));
      expect(cubit.state.recoveryCodes, hasLength(10));
    });

    test("says so where it can't be enrolled", () async {
      gateway.failing = const PasswordFailed(
        PasswordProblem.tooManyAuthenticators,
      );
      final cubit = AddAuthenticatorCubit(
        passwords,
        label: 'anna@example.org',
        name: 'Laptop',
        needsExistingCode: true,
      );
      addTearDown(cubit.close);

      await cubit.start();

      expect(
        cubit.state,
        at(
          AddAuthenticatorStep.enrolling,
          problem: PasswordProblem.tooManyAuthenticators,
        ),
      );
    });
  });

  group('a new recovery phrase', () {
    /// A state of making one at [step], [busy] or not, with [problem] or
    /// none.
    Matcher at(
      NewPhraseStep step, {
      bool busy = false,
      PasswordProblem? problem,
      bool phraseWrong = false,
    }) => isA<NewPhraseState>()
        .having((state) => state.step, 'step', step)
        .having((state) => state.busy, 'busy', busy)
        .having((state) => state.problem?.problem, 'problem', problem)
        .having((state) => state.phraseWrong, 'phraseWrong', phraseWrong);

    /// The words the check asks for, typed back right.
    List<String> wordsAsked(NewPhraseState state) => [
      for (final position in state.checked) wordsOf(state.phrase)[position],
    ];

    test('is shown, three words typed back, then kept for the password and '
        'a code alone; the old one opens nothing any more', () async {
      final cubit = NewPhraseCubit(passwords);
      addTearDown(cubit.close);
      final before = anna.recoveryKeys;

      expect(await statesOf(cubit, cubit.start), [
        at(NewPhraseStep.making, busy: true),
        at(NewPhraseStep.shown),
      ]);
      expect(cubit.state.phrase, otherFakePhrase);
      expect(cubit.state.toString(), isNot(contains('zoo')));

      expect(await statesNow(cubit, cubit.writtenDown), [
        at(NewPhraseStep.check),
      ]);
      expect(cubit.state.checked, hasLength(3));

      await cubit.checked(
        ['wrong', 'wrong', 'wrong'],
        password: 'correct horse',
        code: fakeTotpCode,
      );
      expect(cubit.state, at(NewPhraseStep.check, phraseWrong: true));
      // Nothing reached the instance before the words were right.
      expect(gateway.calls, isNot(contains('beginChange')));

      expect(
        await statesOf(
          cubit,
          () => cubit.checked(
            wordsAsked(cubit.state),
            password: 'wrong',
            code: fakeTotpCode,
          ),
        ),
        [
          at(NewPhraseStep.check, busy: true),
          at(NewPhraseStep.check, problem: PasswordProblem.wrongCredentials),
        ],
      );
      await cubit.checked(
        wordsAsked(cubit.state),
        password: 'correct horse',
        code: '000000',
      );
      expect(
        cubit.state,
        at(NewPhraseStep.check, problem: PasswordProblem.wrongCredentials),
      );
      expect(anna.recoveryKeys, same(before));

      expect(
        await statesOf(
          cubit,
          () => cubit.checked(
            wordsAsked(cubit.state),
            password: 'correct horse',
            code: fakeTotpCode,
          ),
        ),
        [
          at(NewPhraseStep.check, busy: true),
          at(NewPhraseStep.done),
        ],
      );
      expect(anna.recoveryKeys, isNot(same(before)));
    });

    test('is made only where the keys are on the device', () async {
      final elsewhere = PasswordRepository(
        gateway,
        crypto,
        MemoryAccountKeyStore(),
        auth,
        MemorySignInAddresses(),
      );
      addTearDown(elsewhere.dispose);
      final cubit = NewPhraseCubit(elsewhere);
      addTearDown(cubit.close);

      await cubit.start();

      expect(
        cubit.state,
        at(NewPhraseStep.making, problem: PasswordProblem.keysMissing),
      );
    });
  });
}
