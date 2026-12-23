import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_app/testing.dart';

import 'states.dart';

/// A state of getting back in at [step], [busy] or not, with [problem] or
/// none.
Matcher at(
  AccountRecoveryStep step, {
  bool busy = false,
  PasswordProblem? problem,
}) => isA<AccountRecoveryState>()
    .having((state) => state.step, 'step', step)
    .having((state) => state.busy, 'busy', busy)
    .having((state) => state.problem?.problem, 'problem', problem);

void main() {
  late FakeAuthGateway auth;
  late FakePasswordGateway gateway;
  late FakeAccountCrypto crypto;
  late PasswordRepository passwords;
  late AccountRecoveryCubit cubit;
  late FakePasswordAccount anna;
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
    cubit = AccountRecoveryCubit(passwords, language: 'en');
    anna = gateway.addAccount(
      'anna@example.org',
      password: 'forgotten',
      crypto: crypto,
    );
  });
  tearDown(() async {
    await cubit.close();
    await passwords.dispose();
  });

  Future<void> withPhrase({
    String phrase = fakePhraseForTests,
    String password = 'a new horse here',
    String? again,
    String code = fakeTotpCode,
  }) => cubit.phraseEntered(
    address: ' anna@example.org',
    phrase: phrase,
    password: password,
    again: again ?? password,
    code: code,
  );

  group('with the recovery phrase', () {
    test('a new password and a code sign in, the keys kept', () async {
      final keysBefore = anna.passwordKeys;
      expect(
        await statesNow(
          cubit,
          () => cubit.chosen(AccountRecoveryStep.withPhrase),
        ),
        [at(AccountRecoveryStep.withPhrase)],
      );

      expect(
        await statesOf(cubit, withPhrase),
        [
          isA<AccountRecoveryState>().having(
            (state) => state.address,
            'address',
            'anna@example.org',
          ),
          at(AccountRecoveryStep.withPhrase, busy: true),
          at(AccountRecoveryStep.done, busy: true),
          at(AccountRecoveryStep.done),
        ],
      );
      expect(anna.password, 'a new horse here');
      expect(anna.passwordKeys, isNot(same(keysBefore)));
      expect(
        auth.status,
        SignedIn(authUserId: anna.person, isIdentified: true),
      );
    });

    test('is refused for passwords that differ, a wrong code, a phrase '
        "that is none or not the account's, nothing changing", () async {
      cubit.chosen(AccountRecoveryStep.withPhrase);

      await withPhrase(again: 'new hrose');
      expect(cubit.state.passwordsDiffer, isTrue);
      expect(gateway.calls, isEmpty);

      expect(await statesOf(cubit, () => withPhrase(code: '000000')), [
        isA<AccountRecoveryState>().having(
          (state) => state.passwordsDiffer,
          'passwordsDiffer',
          isFalse,
        ),
        at(AccountRecoveryStep.withPhrase, busy: true),
        at(
          AccountRecoveryStep.withPhrase,
          problem: PasswordProblem.wrongCredentials,
        ),
      ]);
      await withPhrase(phrase: otherFakePhrase);
      expect(
        cubit.state,
        at(
          AccountRecoveryStep.withPhrase,
          problem: PasswordProblem.phraseDoesNotFit,
        ),
      );
      await withPhrase(phrase: 'three words only');
      expect(
        cubit.state,
        at(AccountRecoveryStep.withPhrase, problem: PasswordProblem.notAPhrase),
      );

      expect(anna.password, 'forgotten');
      expect(auth.status, const SignedOut());
    });

    test("takes a recovery code in place of the authenticator's", () async {
      cubit
        ..chosen(AccountRecoveryStep.withPhrase)
        ..recoveryCodeChosen(chosen: true);
      expect(cubit.state.recoveryCode, isTrue);

      await withPhrase(code: 'AAAA-0002');

      expect(cubit.state, at(AccountRecoveryStep.done));
      expect(anna.recoveryCodes, isNot(contains('AAAA-0002')));
    });
  });

  group('without the recovery phrase', () {
    Future<void> atNow(Future<void> Function() body) =>
        withClock(Clock(() => now), body);

    test(
      "a code by mail starts the account's reset, saying when it takes "
      'effect',
      () => atNow(() async {
        cubit.chosen(AccountRecoveryStep.startAddress);

        expect(
          await statesOf(
            cubit,
            () => cubit.startAddressEntered(' anna@example.org'),
          ),
          [
            at(AccountRecoveryStep.startAddress, busy: true),
            at(AccountRecoveryStep.startCode, busy: true),
            at(AccountRecoveryStep.startCode),
          ],
        );
        expect(await statesOf(cubit, () => cubit.startCodeEntered('CODE-9')), [
          at(AccountRecoveryStep.startCode, busy: true),
          at(
            AccountRecoveryStep.startCode,
            problem: PasswordProblem.wrongMailCode,
          ),
        ]);
        expect(
          await statesOf(
            cubit,
            () => cubit.startCodeEntered(gateway.codeFor('anna@example.org')),
          ),
          [
            at(AccountRecoveryStep.startCode, busy: true),
            at(AccountRecoveryStep.started, busy: true),
            at(AccountRecoveryStep.started),
          ],
        );
        expect(cubit.state.resetAt, now.add(fakeResetDelay));
        expect(anna.accountReset, now.add(fakeResetDelay));
        expect(anna.password, 'forgotten');
      }),
    );

    test('is refused for an address without a password, and for what is '
        'no address', () async {
      cubit.chosen(AccountRecoveryStep.startAddress);
      await cubit.startAddressEntered('ben');
      expect(
        cubit.state,
        at(
          AccountRecoveryStep.startAddress,
          problem: PasswordProblem.notAnAddress,
        ),
      );

      await cubit.startAddressEntered('ben@example.org');
      await cubit.startCodeEntered(gateway.codeFor('ben@example.org'));

      expect(
        cubit.state,
        at(AccountRecoveryStep.startCode, problem: PasswordProblem.noPassword),
      );
    });
  });
}
