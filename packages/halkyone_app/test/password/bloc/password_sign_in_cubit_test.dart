import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_app/testing.dart';

import 'states.dart';

/// A state of signing in at [step], [busy] or not, with [problem] or none.
Matcher at(
  PasswordSignInStep step, {
  bool busy = false,
  PasswordProblem? problem,
}) => isA<PasswordSignInState>()
    .having((state) => state.step, 'step', step)
    .having((state) => state.busy, 'busy', busy)
    .having((state) => state.problem?.problem, 'problem', problem);

void main() {
  late FakeAuthGateway auth;
  late FakePasswordGateway gateway;
  late FakeAccountCrypto crypto;
  late PasswordRepository passwords;
  late PasswordSignInCubit cubit;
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
    cubit = PasswordSignInCubit(passwords, language: 'en');
  });
  tearDown(() async {
    await cubit.close();
    await passwords.dispose();
  });

  /// Runs [body] at [now], which a test moves on.
  Future<void> atNow(Future<void> Function() body) =>
      withClock(Clock(() => now), body);

  FakePasswordAccount anna({bool finished = true}) => gateway.addAccount(
    'anna@example.org',
    password: 'correct horse',
    crypto: crypto,
    finished: finished,
  );

  /// Whether [unlock] was wiped, and so spent (the short reading).
  bool wiped(PasswordUnlock unlock) => unlock.isForgotten;

  test(
    'wipes what the password unlocked once signed in, once another '
    'password replaced it, and as it closes (the reading of the fixes)',
    () async {
      anna();
      await cubit.credentialsEntered('anna@example.org', 'wrong horse!');
      await cubit.credentialsEntered('anna@example.org', 'correct horse');
      expect(wiped(crypto.unlocks.first), isTrue, reason: 'replaced');
      expect(wiped(crypto.unlocks.last), isFalse, reason: 'a code to come');

      await cubit.codeEntered(fakeTotpCode);
      expect(cubit.state.step, PasswordSignInStep.done);
      expect(crypto.unlocks.every(wiped), isTrue);

      final other = PasswordSignInCubit(passwords, language: 'en');
      await other.credentialsEntered('anna@example.org', 'correct horse');
      await other.close();
      expect(crypto.unlocks.every(wiped), isTrue, reason: 'closed');
    },
  );

  test('signs in with the address, the password and a code: the code asked '
      'for once the password is unlocked, signed in only at the end', () async {
    final account = anna();

    expect(
      await statesOf(
        cubit,
        () => cubit.credentialsEntered(' anna@example.org', 'correct horse'),
      ),
      [
        at(PasswordSignInStep.credentials, busy: true),
        at(PasswordSignInStep.secondFactor, busy: true),
        at(PasswordSignInStep.secondFactor),
      ],
    );
    expect(cubit.state.address, 'anna@example.org');
    expect(auth.status, const SignedOut());

    expect(await statesOf(cubit, () => cubit.codeEntered(fakeTotpCode)), [
      at(PasswordSignInStep.secondFactor, busy: true),
      at(PasswordSignInStep.done, busy: true),
      at(PasswordSignInStep.done),
    ]);
    expect(
      auth.status,
      SignedIn(authUserId: account.person, isIdentified: true),
    );
  });

  group('warns before signing in that a session was ended for its wrong '
      'proofs', () {
    late FakePasswordAccount account;
    final ended = DateTime.utc(2026, 10, 19, 8, 30);

    setUp(() async {
      account = anna()..sessionEndedForProofsAt = ended;
      await cubit.credentialsEntered('anna@example.org', 'correct horse');
    });

    test('with when, the sign-in held back until it is read', () async {
      expect(await statesOf(cubit, () => cubit.codeEntered(fakeTotpCode)), [
        at(PasswordSignInStep.secondFactor, busy: true),
        at(PasswordSignInStep.sessionEndedWarning, busy: true),
        at(PasswordSignInStep.sessionEndedWarning),
      ]);
      expect(cubit.state.sessionEndedAt, ended);
      expect(auth.status, const SignedOut());
    });

    test('dismissed: signed in, the warning gone', () async {
      await cubit.codeEntered(fakeTotpCode);

      expect(await statesOf(cubit, cubit.warningDismissed), [
        at(PasswordSignInStep.sessionEndedWarning, busy: true),
        at(PasswordSignInStep.done, busy: true),
        at(PasswordSignInStep.done),
      ]);
      expect(account.sessionEndedForProofsAt, isNull);
      expect(
        auth.status,
        SignedIn(authUserId: account.person, isIdentified: true),
      );
    });

    test('kept for later: signed in, the warning kept', () async {
      await cubit.codeEntered(fakeTotpCode);

      expect(await statesOf(cubit, cubit.warningKept), [
        at(PasswordSignInStep.sessionEndedWarning, busy: true),
        at(PasswordSignInStep.done, busy: true),
        at(PasswordSignInStep.done),
      ]);
      expect(account.sessionEndedForProofsAt, ended);
      expect(
        auth.status,
        SignedIn(authUserId: account.person, isIdentified: true),
      );
    });

    test('a dismissal the instance refuses stays on the warning, signing '
        'nobody in', () async {
      await cubit.codeEntered(fakeTotpCode);
      gateway.failing = const PasswordFailed(PasswordProblem.failed);

      expect(await statesOf(cubit, cubit.warningDismissed), [
        at(PasswordSignInStep.sessionEndedWarning, busy: true),
        at(
          PasswordSignInStep.sessionEndedWarning,
          problem: PasswordProblem.failed,
        ),
      ]);
      expect(auth.status, const SignedOut());
    });
  });

  test('refuses a wrong password and a wrong code alike, on the code, '
      'signing nobody in', () async {
    anna();
    await cubit.credentialsEntered('anna@example.org', 'wrong');

    expect(await statesOf(cubit, () => cubit.codeEntered(fakeTotpCode)), [
      at(PasswordSignInStep.secondFactor, busy: true),
      at(
        PasswordSignInStep.secondFactor,
        problem: PasswordProblem.wrongCredentials,
      ),
    ]);

    expect(await statesNow(cubit, cubit.backToCredentials), [
      at(PasswordSignInStep.credentials),
    ]);
    await cubit.credentialsEntered('anna@example.org', 'correct horse');
    expect(await statesOf(cubit, () => cubit.codeEntered('000000')), [
      at(PasswordSignInStep.secondFactor, busy: true),
      at(
        PasswordSignInStep.secondFactor,
        problem: PasswordProblem.wrongCredentials,
      ),
    ]);
    expect(auth.status, const SignedOut());
  });

  test('says when codes are taken again once too many were wrong, the '
      'address and language sent so its owner can be told', () async {
    final account = anna()..codesWaitUntil = DateTime.utc(2026, 10, 20, 13);
    await cubit.credentialsEntered(' anna@example.org', 'correct horse');

    await atNow(() => cubit.codeEntered(fakeTotpCode));

    expect(cubit.state.problem?.problem, PasswordProblem.codesWait);
    expect(cubit.state.problem?.takesEffectAt, account.codesWaitUntil);
    expect(gateway.lastCompletedFor, (
      address: 'anna@example.org',
      language: 'en',
    ));
    expect(auth.status, const SignedOut());
  });

  test('signs in with a recovery code, chosen in place of the '
      "authenticator's, which goes once used", () async {
    final account = anna();
    await cubit.credentialsEntered('anna@example.org', 'correct horse');

    expect(
      await statesNow(cubit, () => cubit.recoveryCodeChosen(chosen: true)),
      [
        isA<PasswordSignInState>()
            .having(
              (state) => state.step,
              'step',
              PasswordSignInStep.secondFactor,
            )
            .having((state) => state.recoveryCode, 'recoveryCode', isTrue),
      ],
    );
    await cubit.codeEntered('aaaa-0001');

    expect(cubit.state, at(PasswordSignInStep.done));
    expect(account.recoveryCodes, isNot(contains('AAAA-0001')));
  });

  test("refuses an instance that can't prove it knows the password, "
      'signing nobody in', () async {
    anna();
    gateway.provesPassword = false;
    await cubit.credentialsEntered('anna@example.org', 'correct horse');

    await cubit.codeEntered(fakeTotpCode);

    expect(
      cubit.state,
      at(
        PasswordSignInStep.secondFactor,
        problem: PasswordProblem.instanceUnproven,
      ),
    );
    expect(auth.status, const SignedOut());
  });

  test('says so without a connection, on the step it was on', () async {
    anna();
    gateway.failing = const PasswordFailed(PasswordProblem.failed);

    expect(
      await statesOf(
        cubit,
        () => cubit.credentialsEntered('anna@example.org', 'correct horse'),
      ),
      [
        at(PasswordSignInStep.credentials, busy: true),
        at(PasswordSignInStep.credentials, problem: PasswordProblem.failed),
      ],
    );
  });

  test('an account never finished, as one that waited for the operator '
      "before 22 Nov 2026: 'No authenticator yet?' takes no code and mails "
      'one, which goes on to the authenticator', () async {
    anna(finished: false);
    await cubit.credentialsEntered('anna@example.org', 'correct horse');

    await cubit.noAuthenticatorYet();

    expect(cubit.state, at(PasswordSignInStep.mailCode));
    expect(gateway.mailed.single.address, 'anna@example.org');
  });

  test('a step started twice at once runs once: one code mailed (22 Nov '
      '2026)', () async {
    anna(finished: false);
    await cubit.credentialsEntered('anna@example.org', 'correct horse');

    await Future.wait([cubit.noAuthenticatorYet(), cubit.noAuthenticatorYet()]);

    expect(gateway.mailed, hasLength(1));
    expect(cubit.state, at(PasswordSignInStep.mailCode));
  });

  test("an account with an authenticator is refused 'No authenticator yet?' "
      'as a wrong code, mailing nothing: it tells no more than a code '
      'would', () async {
    anna();
    await cubit.credentialsEntered('anna@example.org', 'correct horse');

    await cubit.noAuthenticatorYet();

    expect(
      cubit.state,
      at(
        PasswordSignInStep.secondFactor,
        problem: PasswordProblem.wrongCredentials,
      ),
    );
    expect(gateway.mailed, isEmpty);
    expect(auth.status, const SignedOut());
  });

  test('an account never finished: a code by mail signs in, then an '
      'authenticator is set up and its recovery codes shown before the '
      'session is put in place', () async {
    final account = anna(finished: false);
    await cubit.credentialsEntered('anna@example.org', 'correct horse');

    expect(await statesOf(cubit, () => cubit.codeEntered(fakeTotpCode)), [
      at(PasswordSignInStep.secondFactor, busy: true),
      at(PasswordSignInStep.mailCode, busy: true),
      at(PasswordSignInStep.mailCode),
    ]);
    expect(gateway.mailed.single.address, 'anna@example.org');

    expect(await statesOf(cubit, () => cubit.mailCodeEntered('CODE-9')), [
      at(PasswordSignInStep.mailCode, busy: true),
      at(PasswordSignInStep.mailCode, problem: PasswordProblem.wrongMailCode),
    ]);
    expect(
      await statesOf(
        cubit,
        () => cubit.mailCodeEntered(gateway.codeFor('anna@example.org')),
      ),
      [
        at(PasswordSignInStep.mailCode, busy: true),
        at(PasswordSignInStep.authenticator, busy: true),
        at(PasswordSignInStep.authenticator),
      ],
    );
    expect(cubit.state.authenticator?.uri, startsWith('otpauth://totp/'));
    expect(auth.status, const SignedOut());

    expect(
      await statesOf(cubit, () => cubit.authenticatorCodeEntered('000000')),
      [
        at(PasswordSignInStep.authenticator, busy: true),
        at(
          PasswordSignInStep.authenticator,
          problem: PasswordProblem.wrongCode,
        ),
      ],
    );
    expect(
      await statesOf(
        cubit,
        () => cubit.authenticatorCodeEntered(fakeTotpCode),
      ),
      [
        at(PasswordSignInStep.authenticator, busy: true),
        at(PasswordSignInStep.recoveryCodes, busy: true),
        at(PasswordSignInStep.recoveryCodes),
      ],
    );
    expect(cubit.state.recoveryCodes, hasLength(10));
    expect(auth.status, const SignedOut());

    expect(await statesOf(cubit, cubit.recoveryCodesKept), [
      at(PasswordSignInStep.recoveryCodes, busy: true),
      at(PasswordSignInStep.done, busy: true),
      at(PasswordSignInStep.done),
    ]);
    expect(
      auth.status,
      SignedIn(authUserId: account.person, isIdentified: true),
    );
    expect(account.finished, isTrue);
  });

  test(
    'a lost authenticator: its reset asked for with a code by mail says '
    'when it takes effect; without a code nothing signs in until then, '
    'and after it the password alone does, an authenticator set up '
    'first',
    () => atNow(() async {
      final account = anna();
      await cubit.credentialsEntered('anna@example.org', 'correct horse');

      expect(await statesNow(cubit, cubit.authenticatorLost), [
        at(PasswordSignInStep.lostAuthenticator),
      ]);
      expect(await statesOf(cubit, cubit.resetByMailChosen), [
        at(PasswordSignInStep.lostAuthenticator, busy: true),
        at(PasswordSignInStep.resetMailCode, busy: true),
        at(PasswordSignInStep.resetMailCode),
      ]);
      expect(
        await statesOf(cubit, () => cubit.resetMailCodeEntered('CODE-9')),
        [
          at(PasswordSignInStep.resetMailCode, busy: true),
          at(
            PasswordSignInStep.resetMailCode,
            problem: PasswordProblem.wrongMailCode,
          ),
        ],
      );
      await cubit.resetMailCodeEntered(gateway.codeFor('anna@example.org'));
      expect(cubit.state, at(PasswordSignInStep.resetRequested));
      expect(cubit.state.resetAt, now.add(fakeResetDelay));

      await cubit.withoutCodeChosen();
      expect(
        cubit.state,
        at(PasswordSignInStep.resetRequested, problem: PasswordProblem.notDue),
      );
      expect(cubit.state.problem?.takesEffectAt, now.add(fakeResetDelay));
      expect(auth.status, const SignedOut());

      now = now.add(fakeResetDelay);
      await cubit.withoutCodeChosen();
      expect(cubit.state, at(PasswordSignInStep.authenticator));
      expect(account.authenticators.where((each) => each.confirmed), isEmpty);
      await cubit.authenticatorCodeEntered(fakeTotpCode);
      await cubit.recoveryCodesKept();

      expect(cubit.state, at(PasswordSignInStep.done));
      expect(
        auth.status,
        SignedIn(authUserId: account.person, isIdentified: true),
      );
    }),
  );

  test(
    "a lost authenticator's reset asked for with the recovery phrase, "
    'which a wrong one refuses',
    () => atNow(() async {
      anna();
      await cubit.credentialsEntered('anna@example.org', 'correct horse');
      cubit
        ..authenticatorLost()
        ..resetByPhraseChosen();
      expect(cubit.state, at(PasswordSignInStep.resetPhrase));

      expect(
        await statesOf(
          cubit,
          () => cubit.resetPhraseEntered(otherFakePhrase),
        ),
        [
          at(PasswordSignInStep.resetPhrase, busy: true),
          at(
            PasswordSignInStep.resetPhrase,
            problem: PasswordProblem.phraseDoesNotFit,
          ),
        ],
      );
      await cubit.resetPhraseEntered('three words only');
      expect(
        cubit.state,
        at(PasswordSignInStep.resetPhrase, problem: PasswordProblem.notAPhrase),
      );

      await cubit.resetPhraseEntered(fakePhraseForTests);

      expect(cubit.state, at(PasswordSignInStep.resetRequested));
      expect(cubit.state.resetAt, now.add(fakeResetDelay));
    }),
  );
}
