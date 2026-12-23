import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_app/testing.dart';
import 'package:halkyone_base_client/halkyone_base_client.dart' as protocol;

import 'states.dart';

/// Cryptography failing as nothing above expects: an instance's salt of
/// another length once made libsodium's wrapper throw an `ArgumentError`,
/// a keyring a `PlatformException`.
class _BrokenCrypto() extends FakeAccountCrypto {
  @override
  Future<PasswordUnlock> unlock(
    String password, {
    required Uint8List salt,
    required protocol.PasswordCosts costs,
  }) async => throw ArgumentError.value(15, 'salt', 'must be 16 bytes');

  @override
  Future<NewAccountMaterial> newAccount(String password) async =>
      throw StateError('no memory for Argon2id');

  @override
  Future<UnlockedAccountKeys> openWithPhrase(
    String phrase,
    protocol.WrappedKeys wrapped, {
    required Uint8List encryptionPublicKey,
    required Uint8List signingPublicKey,
  }) async => throw RangeError('a nonce of 23 bytes');
}

/// A gateway failing as nothing above expects.
class _BrokenGateway(super.auth) extends FakePasswordGateway {
  @override
  Future<bool> offers() async =>
      throw const FormatException('an answer no client reads');
}

/// A refusal of [PasswordProblem.failed].
Matcher get failedGenerally => isA<PasswordFailed>().having(
  (failed) => failed.problem,
  'problem',
  PasswordProblem.failed,
);

void main() {
  late FakeAuthGateway auth;
  late PasswordRepository passwords;

  PasswordRepository repository({
    FakePasswordGateway? gateway,
    FakeAccountCrypto? crypto,
  }) => PasswordRepository(
    gateway ?? FakePasswordGateway(auth),
    crypto ?? _BrokenCrypto(),
    MemoryAccountKeyStore(),
    auth,
    MemorySignInAddresses(),
  );

  setUp(() {
    auth = FakeAuthGateway(status: const SignedOut());
    passwords = repository();
  });
  tearDown(() => passwords.dispose());

  test('signing in: the sheet is never left busy, whatever fails', () async {
    final cubit = PasswordSignInCubit(passwords, language: 'en');
    addTearDown(cubit.close);

    await cubit.credentialsEntered('anna@example.org', 'correct horse');

    expect(cubit.state.busy, isFalse, reason: 'the sheet closes again');
    expect(cubit.state.problem, failedGenerally);
    expect(cubit.state.step, PasswordSignInStep.credentials);
  });

  test('setting up: the sheet is never left busy, whatever fails', () async {
    final cubit = AccountSetupCubit(
      passwords,
      mode: AccountSetupMode.signUp,
      language: 'en',
    );
    addTearDown(cubit.close);
    cubit.addressEntered('anna@example.org');

    await cubit.passwordEntered(
      'correct horse battery',
      'correct horse battery',
    );

    expect(cubit.state.busy, isFalse);
    expect(cubit.state.problem, failedGenerally);
    expect(cubit.state.step, AccountSetupStep.password);
  });

  test('getting back in: the sheet is never left busy, whatever '
      'fails', () async {
    final gateway = _BrokenGateway(auth)
      ..addAccount(
        'anna@example.org',
        password: 'forgotten',
        crypto: FakeAccountCrypto(),
      );
    final broken = repository(gateway: gateway);
    addTearDown(broken.dispose);
    final cubit = AccountRecoveryCubit(broken, language: 'en');
    addTearDown(cubit.close);

    await cubit.phraseEntered(
      address: 'anna@example.org',
      phrase: 'the phrase',
      password: 'a new password',
      again: 'a new password',
      code: fakeTotpCode,
    );

    expect(cubit.state.busy, isFalse);
    expect(cubit.state.problem, failedGenerally);
  });

  test('a step of the account section is never left busy, and what it '
      'reads shows as failed', () async {
    final step = SecurityStepCubit<void>();
    addTearDown(step.close);
    expect(
      await step.run(() async => throw StateError('keyring locked')),
      isFalse,
    );
    expect(step.state.busy, isFalse);
    expect(step.state.problem, failedGenerally);

    final gateway = _BrokenGateway(auth);
    final broken = repository(gateway: gateway, crypto: FakeAccountCrypto());
    addTearDown(broken.dispose);
    auth.signIn('ada');
    final section = AccountSecurityCubit(broken);
    addTearDown(section.close);
    final states = await statesOf(section, section.load);
    expect(states.last.failed, isTrue);
  });
}
