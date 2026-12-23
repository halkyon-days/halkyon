import 'dart:math';
import 'dart:typed_data';

import 'package:clock/clock.dart';
import 'package:cryptography/cryptography.dart';
import 'package:halkyone_base_client/srp.dart' as srp;
import 'package:halkyone_base_server/base.dart';
import 'package:halkyone_base_server/src/password/passwords.dart'
    show passwordRowOf;
import 'package:serverpod/serverpod.dart';

/// The base URL devices address the tests' server by: its `apiServer`'s
/// public scheme, host and port (config/test.yaml), which SRP's identity
/// and the phrase's proofs are bound to.
const testInstanceUrl = 'http://localhost:8080/';

/// The instance keys the tests' register holds (ADR 0017).
const testPasswordKeys = (
  totpKey: 'a TOTP key of the tests, 32 characters at least',
  recoveryCodeKey: 'a recovery code key of the tests, long enough',
  decoyKey: 'a decoy key of the tests, also long enough here',
);

/// A device with an account's password, as halkyone_keys makes one, without
/// libsodium: SRP's x and the account's keys random, the signing key and the
/// recovery phrase's proof key real Ed25519 pairs, so it can sign and prove
/// the phrase. What the register checks is all here; what only a device
/// opens (the wrapped keys) is random bytes of the right length.
final class PasswordDevice {
  PasswordDevice._(
    this._random,
    this.signingKeys,
    this.signingPublicKey,
    this.proofKeys,
    this.recoveryProofKey,
  ) : salt = _bytes(_random, 16),
      privateValue = numberOf(_bytes(_random, 32)),
      encryptionPublicKey = _bytes(_random, 32);

  /// A new device's password, from [seed].
  static Future<PasswordDevice> make({int seed = 17}) async {
    final random = Random(seed);
    final keys = await Ed25519().newKeyPairFromSeed(_bytes(random, 32));
    final public = await keys.extractPublicKey();
    final proof = await Ed25519().newKeyPairFromSeed(_bytes(random, 32));
    final proofPublic = await proof.extractPublicKey();
    return PasswordDevice._(
      random,
      keys,
      Uint8List.fromList(public.bytes),
      proof,
      Uint8List.fromList(proofPublic.bytes),
    );
  }

  final Random _random;

  /// The account's signing key pair, which the password and the recovery
  /// phrase open, and every signed-in device keeps.
  final SimpleKeyPair signingKeys;
  final Uint8List signingPublicKey;
  final Uint8List encryptionPublicKey;

  /// The recovery phrase's own proof key, from the phrase alone.
  SimpleKeyPair proofKeys;
  Uint8List recoveryProofKey;

  /// The password's salt and x, as Argon2id would make them.
  Uint8List salt;
  BigInt privateValue;

  final _clientGroup = srp.SrpGroup.rfc5054Group3072;

  /// v = g^x mod N, as long as N.
  ByteData get verifier => ByteData.sublistView(
    padded(
      srp.srpVerifier(_clientGroup, privateValue),
      passwordGroup.length,
    ),
  );

  WrappedKeys _wrapped() => WrappedKeys(
    nonce: ByteData.sublistView(_bytes(_random, 24)),
    cipherText: ByteData.sublistView(_bytes(_random, wrappedKeysLength)),
  );

  /// The password's keys as the setup wrapped them.
  late final WrappedKeys passwordKeys = _wrapped();
  late final WrappedKeys recoveryKeys = _wrapped();

  /// The setup the device sends for this password.
  PasswordSetup setup() => PasswordSetup(
    salt: ByteData.sublistView(salt),
    costs: newPasswordCosts,
    verifier: verifier,
    encryptionPublicKey: ByteData.sublistView(encryptionPublicKey),
    signingPublicKey: ByteData.sublistView(signingPublicKey),
    passwordKeys: passwordKeys,
    recoveryKeys: recoveryKeys,
    recoveryProofKey: ByteData.sublistView(recoveryProofKey),
  );

  /// A new recovery phrase for the same keys: its wrapping of them and its
  /// proof key, which become the device's.
  Future<({WrappedKeys recoveryKeys, ByteData recoveryProofKey})>
  newPhrase() async {
    proofKeys = await Ed25519().newKeyPairFromSeed(_bytes(_random, 32));
    recoveryProofKey = Uint8List.fromList(
      (await proofKeys.extractPublicKey()).bytes,
    );
    return (
      recoveryKeys: _wrapped(),
      recoveryProofKey: ByteData.sublistView(recoveryProofKey),
    );
  }

  /// A new password for the same keys: the device's salt and x change.
  NewPassword newPassword() {
    salt = _bytes(_random, 16);
    privateValue = numberOf(_bytes(_random, 32));
    return NewPassword(
      salt: ByteData.sublistView(salt),
      costs: newPasswordCosts,
      verifier: verifier,
      passwordKeys: _wrapped(),
    );
  }

  /// The device's answer to [challenge] (A and M1) on [instanceUrl], for
  /// [purpose] with the [digest] of what it sets, with its password or the
  /// [privateValue] of another; and whether a register's M2 is the one that
  /// answer expects.
  ({
    ByteData clientValue,
    ByteData clientProof,
    bool Function(ByteData serverProof) verifiesServer,
  })
  answer(
    PasswordChallenge challenge, {
    BigInt? privateValue,
    String instanceUrl = testInstanceUrl,
    PasswordProofPurpose purpose = PasswordProofPurpose.signIn,
    List<int> digest = const [],
  }) {
    final client = srp.SrpClient(_clientGroup, random: _random);
    final step = client.respond(
      identity: srp.passwordIdentity(
        challenge.challenge.toBytes(),
        instanceUrl,
        // As the device names it: the register's and the device's purposes
        // are one list (key_proof_test).
        purpose: srp.PasswordProofPurpose.values.byName(purpose.name),
        digest: digest,
      ),
      salt: Uint8List.sublistView(challenge.salt),
      privateValue: privateValue ?? this.privateValue,
      serverValue: numberOf(Uint8List.sublistView(challenge.serverValue)),
    );
    final proof = step as srp.SrpClientProof;
    return (
      clientValue: ByteData.sublistView(
        padded(client.publicValue, passwordGroup.length),
      ),
      clientProof: ByteData.sublistView(proof.proof),
      verifiesServer: (serverProof) =>
          proof.verifiesServer(Uint8List.sublistView(serverProof)),
    );
  }

  /// The owner's proof for [challenge] (a change's), made for [purpose]
  /// with the [digest] of what it sets: the device's answer with its
  /// password, or the [privateValue] of another, and a [totpCode] or
  /// [recoveryCode].
  OwnerProof ownerProof(
    PasswordChallenge challenge, {
    required PasswordProofPurpose purpose,
    List<int> digest = const [],
    String? totpCode,
    String? recoveryCode,
    BigInt? privateValue,
    String instanceUrl = testInstanceUrl,
  }) {
    final reply = answer(
      challenge,
      privateValue: privateValue,
      instanceUrl: instanceUrl,
      purpose: purpose,
      digest: digest,
    );
    return OwnerProof(
      challenge: challenge.challenge,
      clientValue: reply.clientValue,
      clientProof: reply.clientProof,
      instanceUrl: instanceUrl,
      totpCode: totpCode,
      recoveryCode: recoveryCode,
    );
  }

  /// The signature proving the recovery phrase for [challenge] on
  /// [instanceUrl]:
  /// for the new [password] it sets, or for an authenticator's reset
  /// without one; by the phrase's proof key, or [keys]' where given.
  Future<ByteData> sign(
    KeyProofChallenge challenge, {
    SimpleKeyPair? keys,
    NewPassword? password,
    String instanceUrl = testInstanceUrl,
  }) async {
    final signature = await Ed25519().sign(
      keyProofMessage(
        challenge.challenge,
        Uint8List.sublistView(challenge.nonce),
        instanceUrl: instanceUrl,
        purpose: password == null
            ? KeyProofPurpose.authenticatorReset
            : KeyProofPurpose.passwordReset,
        digest: password == null ? const [] : newPasswordDigest(password),
      ),
      keyPair: keys ?? proofKeys,
    );
    return ByteData.sublistView(Uint8List.fromList(signature.bytes));
  }
}

/// [person]'s password and keys as [device] made them, written straight
/// into the register's table, as a sign-up would leave them: for tests whose
/// subject is what the keys are for, not how the account got them.
Future<void> givePassword(
  Session session,
  UuidValue person,
  PasswordDevice device,
) => AccountPassword.db.insertRow(
  session,
  passwordRowOf(person, device.setup(), now: clock.now().toUtc()),
);

/// Another signing key pair than any account's.
Future<SimpleKeyPair> otherSigningKeys() =>
    Ed25519().newKeyPairFromSeed(List.filled(32, 7));

/// The code [enrolment]'s authenticator shows at [at] (now by default).
String codeOf(AuthenticatorEnrolment enrolment, {DateTime? at}) => totpCode(
  base32Decode(Uri.parse(enrolment.uri).queryParameters['secret']!),
  step: totpStepAt(at ?? clock.now()),
);

Uint8List _bytes(Random random, int length) =>
    Uint8List.fromList([for (var i = 0; i < length; i++) random.nextInt(256)]);
