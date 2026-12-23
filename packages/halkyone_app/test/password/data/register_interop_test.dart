import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_base_client/halkyone_base_client.dart' as protocol;
import 'package:halkyone_base_client/srp.dart' as device;
import 'package:halkyone_base_server/base.dart' as register;
import 'package:halkyone_browser/worker_task.dart';
import 'package:serverpod_client/serverpod_client.dart' show UuidValue;

/// The device's real cryptography (libsodium, as its build hook compiles
/// it, on isolates of its own) against the register's own checks, byte for
/// byte: what the app makes is what the register takes, and the proofs it
/// makes check there. The register's tests use made-up bytes for the
/// device's side; this is where both meet.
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
  const password = 'correct horse battery';
  const instanceUrl = 'https://Learn.Halkyon.EU';
  final challengeId = UuidValue.fromString(
    '01994a3c-7b2e-7c00-8a1b-0123456789ab',
  );
  late NewAccountMaterial made;
  late register.PasswordSetup setup;

  setUpAll(() async {
    made = await crypto.newAccount(password);
    setup = register.PasswordSetup.fromJson(made.setup.toJson());
  });

  test("a new account's setup is one the register takes", () {
    expect(register.isPasswordSetup(setup), isTrue);
  });

  test(
    "signing in: the device's A and M1 check with the register, whose M2 "
    'the device checks; bound to the instance and to what it is for',
    () async {
      final verifier = register.numberOf(Uint8List.sublistView(setup.verifier));
      final challenge = register.srpChallenge(register.passwordGroup, verifier);
      final unlock = await crypto.unlock(
        password,
        salt: Uint8List.sublistView(made.setup.salt),
        costs: made.setup.costs,
      );
      final answer = await crypto.answer(
        unlock,
        protocol.PasswordChallenge(
          challenge: challengeId,
          salt: made.setup.salt,
          costs: made.setup.costs,
          serverValue: ByteData.sublistView(
            register.padded(
              challenge.publicValue,
              register.passwordGroup.length,
            ),
          ),
        ),
        instanceUrl: instanceUrl,
      );

      register.SrpVerification verify(
        String url, {
        register.PasswordProofPurpose purpose =
            register.PasswordProofPurpose.signIn,
      }) => register.srpVerify(
        register.passwordGroup,
        identity: register.passwordIdentity(challengeId, url, purpose: purpose),
        salt: Uint8List.sublistView(setup.salt),
        verifier: verifier,
        challenge: challenge,
        clientValue: register.numberOf(
          Uint8List.sublistView(answer.clientValue),
        ),
        clientProof: Uint8List.sublistView(answer.clientProof),
      );

      final verified = verify('https://learn.halkyon.eu/');
      expect(verified, isA<register.SrpAccepted>());
      final serverProof = (verified as register.SrpAccepted).serverProof;
      expect(answer.verifiesServer(ByteData.sublistView(serverProof)), isTrue);
      expect(
        answer.verifiesServer(
          ByteData.sublistView(Uint8List.fromList(serverProof)..[0] ^= 1),
        ),
        isFalse,
      );
      // Relayed by another instance, or taken for a change: refused.
      expect(verify('https://learn.evil.example/'), isA<register.SrpRefused>());
      expect(
        verify(
          'https://learn.halkyon.eu/',
          purpose: register.PasswordProofPurpose.newPassword,
        ),
        isA<register.SrpRefused>(),
      );

      // The keys open with the password's wrapping, as they were made.
      final keys = await crypto.openKeys(
        unlock,
        made.setup.passwordKeys,
        encryptionPublicKey: Uint8List.sublistView(
          made.setup.encryptionPublicKey,
        ),
        signingPublicKey: Uint8List.sublistView(made.setup.signingPublicKey),
      );
      expect(keys, made.keys);
    },
  );

  test(
    "a new password is one the register takes, and the phrase's proof "
    "for it checks against the phrase's own key, never the account's",
    () async {
      final newPassword = await crypto.newPassword(
        'another horse battery',
        made.keys,
      );
      expect(
        register.isNewPassword(
          register.NewPassword.fromJson(newPassword.toJson()),
        ),
        isTrue,
      );

      final nonce = Uint8List.fromList(List.filled(32, 7));
      final signature = await crypto.signKeyProof(
        made.phrase,
        protocol.KeyProofChallenge(
          challenge: challengeId,
          nonce: ByteData.sublistView(nonce),
          encryptionPublicKey: made.setup.encryptionPublicKey,
          signingPublicKey: made.setup.signingPublicKey,
          recoveryKeys: made.setup.recoveryKeys,
        ),
        instanceUrl: instanceUrl,
        password: newPassword,
      );
      final message = register.keyProofMessage(
        challengeId,
        nonce,
        instanceUrl: 'https://learn.halkyon.eu/',
        purpose: register.KeyProofPurpose.passwordReset,
        digest: register.newPasswordDigest(
          register.NewPassword.fromJson(newPassword.toJson()),
        ),
      );
      Future<bool> checks(ByteData publicKey, [List<int>? signed]) =>
          register.isAccountSignature(
            signed ?? message,
            signature: Uint8List.sublistView(signature),
            publicKey: Uint8List.sublistView(publicKey),
          );

      expect(await checks(setup.recoveryProofKey), isTrue);
      expect(await checks(setup.signingPublicKey), isFalse);
      // Another new password, or another instance: not what was signed.
      expect(
        await checks(
          setup.recoveryProofKey,
          register.keyProofMessage(
            challengeId,
            nonce,
            instanceUrl: 'https://learn.evil.example/',
            purpose: register.KeyProofPurpose.passwordReset,
            digest: register.newPasswordDigest(
              register.NewPassword.fromJson(newPassword.toJson()),
            ),
          ),
        ),
        isFalse,
      );
      // The device's framing of the message is the register's.
      expect(
        device.keyProofMessage(
          challengeId.toBytes(),
          nonce,
          instanceUrl: 'https://learn.halkyon.eu/',
          purpose: device.KeyProofPurpose.passwordReset,
          digest: register.newPasswordDigest(
            register.NewPassword.fromJson(newPassword.toJson()),
          ),
        ),
        message,
      );
    },
  );
}
