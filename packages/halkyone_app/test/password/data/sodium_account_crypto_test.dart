import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_base_client/halkyone_base_client.dart' as protocol;
import 'package:halkyone_base_client/srp.dart' as srp;
import 'package:halkyone_browser/worker_task.dart';
import 'package:halkyone_keys/halkyone_keys.dart' show recoveryProofPublicKeyOf;
import 'package:sodium/sodium_sumo.dart';

Matcher failsWith(PasswordProblem problem) => throwsA(
  isA<PasswordFailed>().having((failed) => failed.problem, 'problem', problem),
);

BigInt _numberOf(List<int> bytes) =>
    bytes.fold(BigInt.zero, (value, byte) => (value << 8) | BigInt.from(byte));

/// The account's cryptography on the device, with libsodium as its build
/// hook compiles it: Argon2id at the costs new passwords take, so each
/// derivation takes a moment.
void main() {
  for (final (way, crypto) in <(String, AccountCrypto)>[
    ('on isolates', SodiumAccountCrypto()),
    // Each step's argument, result and refusal through its codec, as the
    // crypto worker runs it in a browser.
    (
      "through the crypto worker's tasks (ADR 0046, D17)",
      TaskAccountCrypto(TasksHere(accountHandlers)),
    ),
  ]) {
    group(way, () => _suite(crypto));
  }
}

void _suite(AccountCrypto crypto) {
  late NewAccountMaterial account;

  setUpAll(() async {
    account = await crypto.newAccount('correct horse battery staple');
  });

  Future<PasswordUnlock> unlock(String password, [protocol.PasswordSetup? of]) {
    final setup = of ?? account.setup;
    return crypto.unlock(
      password,
      salt: Uint8List.sublistView(setup.salt),
      costs: setup.costs,
    );
  }

  Future<UnlockedAccountKeys> open(
    PasswordUnlock unlocked,
    protocol.WrappedKeys wrapped,
  ) => crypto.openKeys(
    unlocked,
    wrapped,
    encryptionPublicKey: account.keys.encryptionPublicKey,
    signingPublicKey: account.keys.signingPublicKey,
  );

  test("refuses costs an instance mustn't ask for, before deriving "
      'anything: below the floor, or beyond what a device can spare', () async {
    for (final costs in [
      protocol.PasswordCosts(
        algorithm: 'argon2id13',
        opsLimit: 1,
        memLimit: 8 * 1024 * 1024,
      ),
      protocol.PasswordCosts(
        algorithm: 'argon2id13',
        opsLimit: 3,
        memLimit: 100 * 1024 * 1024 * 1024,
      ),
    ]) {
      await expectLater(
        crypto.unlock(
          'correct horse battery staple',
          salt: Uint8List.sublistView(account.setup.salt),
          costs: costs,
        ),
        failsWith(PasswordProblem.unsafeCosts),
        reason: '${costs.memLimit}',
      );
    }
  });

  test('a new account: what the register takes, its keys opening with the '
      'password on another device, the verifier made of the same x', () async {
    final setup = account.setup;
    expect(setup.salt.lengthInBytes, 16);
    expect(setup.costs.algorithm, 'argon2id13');
    expect(setup.costs.opsLimit, 3);
    expect(setup.costs.memLimit, 64 * 1024 * 1024);
    expect(setup.verifier.lengthInBytes, 384);
    expect(setup.passwordKeys.nonce.lengthInBytes, 24);
    expect(setup.passwordKeys.cipherText.lengthInBytes, 112);
    expect(setup.recoveryKeys.cipherText.lengthInBytes, 112);
    expect(account.phrase.split(' '), hasLength(24));

    final unlocked = await unlock('correct horse battery staple');
    expect(await open(unlocked, setup.passwordKeys), account.keys);
    final group = srp.SrpGroup.rfc5054Group3072;
    expect(
      _numberOf(Uint8List.sublistView(setup.verifier)),
      srp.srpVerifier(group, _numberOf(unlocked.srpSecret)),
    );
  });

  test(
    'a new password has at least 12 characters, for a new account, a '
    'reset keeping the keys and a change alike; signing in takes any',
    () async {
      Matcher tooShort() => throwsA(
        isA<PasswordFailed>().having(
          (failed) => failed.problem,
          'problem',
          PasswordProblem.passwordTooShort,
        ),
      );
      await expectLater(crypto.newAccount('eleven char'), tooShort());
      await expectLater(
        crypto.keepingKeys('eleven char', account.keys, phrase: account.phrase),
        tooShort(),
      );
      await expectLater(
        crypto.newPassword('eleven char', account.keys),
        tooShort(),
      );
      // A password set before the minimum (none outside development) still
      // unlocks: unlocking checks no length.
      expect(await unlock('short'), isA<PasswordUnlock>());
    },
  );

  test('a wrong password opens nothing; an empty one is refused', () async {
    await expectLater(
      open(
        await unlock('correct horse battery stable'),
        account.setup.passwordKeys,
      ),
      failsWith(PasswordProblem.instanceUnproven),
    );
    await expectLater(unlock(''), failsWith(PasswordProblem.passwordUnusable));
  });

  test('the recovery phrase opens the keys; another phrase, or no phrase, '
      'opens nothing', () async {
    final opened = await crypto.openWithPhrase(
      account.phrase.toUpperCase(),
      account.setup.recoveryKeys,
      encryptionPublicKey: account.keys.encryptionPublicKey,
      signingPublicKey: account.keys.signingPublicKey,
    );
    expect(opened, account.keys);

    final other = (await crypto.newPhrase(account.keys)).phrase;
    await expectLater(
      crypto.openWithPhrase(
        other,
        account.setup.recoveryKeys,
        encryptionPublicKey: account.keys.encryptionPublicKey,
        signingPublicKey: account.keys.signingPublicKey,
      ),
      failsWith(PasswordProblem.phraseDoesNotFit),
    );
    await expectLater(
      crypto.openWithPhrase(
        'not a phrase at all',
        account.setup.recoveryKeys,
        encryptionPublicKey: account.keys.encryptionPublicKey,
        signingPublicKey: account.keys.signingPublicKey,
      ),
      failsWith(PasswordProblem.notAPhrase),
    );
  });

  test('a new password wraps the same keys; keeping the keys through a reset '
      'keeps the phrase too', () async {
    final changed = await crypto.newPassword('a better one', account.keys);
    final unlocked = await crypto.unlock(
      'a better one',
      salt: Uint8List.sublistView(changed.salt),
      costs: changed.costs,
    );
    expect(await open(unlocked, changed.passwordKeys), account.keys);

    final reset = await crypto.keepingKeys(
      'after a reset',
      account.keys,
      phrase: account.phrase,
    );
    expect(reset.keys, account.keys);
    expect(
      await crypto.openWithPhrase(
        account.phrase,
        reset.setup.recoveryKeys,
        encryptionPublicKey: account.keys.encryptionPublicKey,
        signingPublicKey: account.keys.signingPublicKey,
      ),
      account.keys,
    );
  });

  test(
    "signs the key proof with the phrase's own proof key, whose public "
    "half the setup carries, for the instance's base URL and the password "
    "it sets: never the account's key, which a signed-in device keeps",
    () async {
      final challenge = protocol.KeyProofChallenge(
        challenge: protocol.UuidValue.fromString(
          '01994a3c-7b2e-7c00-8a1b-0123456789ab',
        ),
        nonce: ByteData.sublistView(Uint8List.fromList(List.filled(32, 9))),
        encryptionPublicKey: ByteData.sublistView(
          account.keys.encryptionPublicKey,
        ),
        signingPublicKey: ByteData.sublistView(account.keys.signingPublicKey),
        recoveryKeys: account.setup.recoveryKeys,
      );

      final password = await crypto.newPassword(
        'another battery staple',
        account.keys,
      );
      final signature = await crypto.signKeyProof(
        account.phrase,
        challenge,
        instanceUrl: 'https://learn.halkyon.eu/',
        password: password,
      );

      final sodium = await SodiumSumoInit.init();
      bool verifies(
        Uint8List publicKey, {
        String instanceUrl = 'https://learn.halkyon.eu/',
        List<int>? digest,
      }) => sodium.crypto.sign.verifyDetached(
        message: srp.keyProofMessage(
          challenge.challenge.toBytes(),
          List.filled(32, 9),
          instanceUrl: instanceUrl,
          purpose: srp.KeyProofPurpose.passwordReset,
          digest:
              digest ??
              srp.newPasswordDigest(
                salt: Uint8List.sublistView(password.salt),
                algorithm: password.costs.algorithm,
                opsLimit: password.costs.opsLimit,
                memLimit: password.costs.memLimit,
                verifier: Uint8List.sublistView(password.verifier),
                keysNonce: Uint8List.sublistView(password.passwordKeys.nonce),
                keysCipherText: Uint8List.sublistView(
                  password.passwordKeys.cipherText,
                ),
              ),
        ),
        signature: Uint8List.sublistView(signature),
        publicKey: publicKey,
      );
      final proofKey = Uint8List.sublistView(account.setup.recoveryProofKey);
      expect(verifies(proofKey), isTrue);
      expect(verifies(account.keys.signingPublicKey), isFalse);
      expect(
        verifies(proofKey, instanceUrl: 'https://learn.evil.example/'),
        isFalse,
      );
      expect(verifies(proofKey, digest: List.filled(32, 0)), isFalse);
      await expectLater(
        crypto.signKeyProof(
          'not a phrase',
          challenge,
          instanceUrl: 'https://learn.halkyon.eu/',
        ),
        throwsA(
          isA<PasswordFailed>().having(
            (failed) => failed.problem,
            'problem',
            PasswordProblem.notAPhrase,
          ),
        ),
      );
    },
  );

  test("a new phrase carries its proof key's public half, which its "
      'signatures verify under', () async {
    final made = await crypto.newPhrase(account.keys);
    final sodium = await SodiumSumoInit.init();
    expect(
      Uint8List.sublistView(made.recoveryProofKey),
      recoveryProofPublicKeyOf(sodium, made.phrase),
    );
    expect(
      Uint8List.sublistView(made.recoveryProofKey),
      isNot(Uint8List.sublistView(account.setup.recoveryProofKey)),
    );
  });

  test("answers SRP's first step with A as long as N", () async {
    final unlocked = await unlock('correct horse battery staple');
    final group = srp.SrpGroup.rfc5054Group3072;
    final answer = await crypto.answer(
      unlocked,
      protocol.PasswordChallenge(
        challenge: protocol.UuidValue.fromString(
          '01994a3c-7b2e-7c00-8a1b-0123456789ab',
        ),
        salt: account.setup.salt,
        costs: account.setup.costs,
        // g^5: any value of the group stands in for B here.
        serverValue: ByteData.sublistView(
          Uint8List.fromList([
            ...List.filled(383, 0),
            32,
          ]),
        ),
      ),
      instanceUrl: 'https://learn.halkyon.eu/',
    );

    expect(answer.clientValue.lengthInBytes, group.length);
    expect(answer.clientProof.lengthInBytes, 32);
    expect(answer.verifiesServer(ByteData(32)), isFalse);
  });

  test('what an instance sends of the wrong length fails the step, never '
      'escaping it', () async {
    expect(
      crypto.unlock(
        'correct horse battery staple',
        salt: Uint8List(15),
        costs: account.setup.costs,
      ),
      failsWith(PasswordProblem.failed),
    );
    // After the password proved right: the instance isn't trusted.
    final unlocked = await unlock('correct horse battery staple');
    expect(
      open(
        unlocked,
        protocol.WrappedKeys(
          nonce: ByteData(23),
          cipherText: account.setup.passwordKeys.cipherText,
        ),
      ),
      failsWith(PasswordProblem.instanceUnproven),
    );
  });

  test('keys wrapped for a passkey open with its output alone, and never as '
      "another account's (ADR 0084, D15)", () async {
    final prf = Uint8List.fromList(List.generate(32, (i) => i));
    final id = Uint8List.fromList([7, 8, 9]);
    final wrapped = await crypto.wrapForPasskey(prf, id, account.keys);

    Future<UnlockedAccountKeys> openAs(
      Uint8List prf,
      Uint8List id, {
      Uint8List? encryptionPublicKey,
    }) => crypto.openWithPasskey(
      prf,
      id,
      wrapped,
      encryptionPublicKey:
          encryptionPublicKey ?? account.keys.encryptionPublicKey,
      signingPublicKey: account.keys.signingPublicKey,
    );

    expect(await openAs(prf, id), account.keys);
    await expectLater(
      openAs(Uint8List(32), id),
      failsWith(PasswordProblem.instanceUnproven),
    );
    await expectLater(
      openAs(prf, Uint8List.fromList([1])),
      failsWith(PasswordProblem.instanceUnproven),
    );
    await expectLater(
      openAs(prf, id, encryptionPublicKey: Uint8List(32)),
      failsWith(PasswordProblem.instanceUnproven),
    );
  });
}
