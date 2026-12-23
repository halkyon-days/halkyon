import 'dart:convert';
import 'dart:typed_data';

import 'package:halkyone_app/src/password/data/account_crypto.dart';
import 'package:halkyone_app/src/password/model/password_failed.dart';
import 'package:halkyone_base_client/halkyone_base_client.dart' as protocol;
import 'package:halkyone_base_client/srp.dart' as srp;
import 'package:halkyone_content/halkyone_content.dart';

/// The recovery phrase [FakeAccountCrypto] makes first, of 24 words.
const fakePhrase =
    'abandon ability able about above absent absorb abstract absurd abuse '
    'access accident account accuse achieve acid acoustic acquire across '
    'act action actor actress actual';

/// The one it makes next ([FakeAccountCrypto.newPhrase]).
const otherFakePhrase =
    'zoo zone zero youth young yellow year wrong write wrist worth world '
    'work word wool wood wolf witness wise wire winter wing wine window';

/// [AccountCrypto] without libsodium, at once: what a password "unlocks" is
/// the password itself, SRP's proof is the password's bytes, which the
/// fake gateway compares, and keys are "wrapped" with the password or
/// phrase that opens them written beside them. So a wrong password or
/// phrase fails as it would, and tests run under a fake clock.
class FakeAccountCrypto() implements AccountCrypto {
  var _accounts = 0;

  /// What each password unlocked, as [unlock] made it, in order: tests see
  /// it wiped once done with.
  final unlocks = <PasswordUnlock>[];

  /// The keys of a new account, numbered so each differs.
  UnlockedAccountKeys keysNumbered(int number) => UnlockedAccountKeys(
    encryptionPublicKey: Uint8List.fromList(List.filled(32, number)),
    encryptionSecretKey: Uint8List.fromList(List.filled(32, number + 1)),
    signingPublicKey: Uint8List.fromList(List.filled(32, number + 2)),
    signingSecretKey: Uint8List.fromList(List.filled(64, number + 3)),
  );

  /// [keys] wrapped so that [opener] opens them.
  static protocol.WrappedKeys wrap(String opener, UnlockedAccountKeys keys) =>
      protocol.WrappedKeys(
        nonce: ByteData(24),
        cipherText: ByteData.sublistView(
          utf8.encode(jsonEncode({'opener': opener, 'keys': keys.toJson()})),
        ),
      );

  /// The public half of [phrase]'s proof key, as the fake makes it.
  static ByteData proofKeyOf(String phrase) => ByteData.sublistView(
    utf8.encode('proof key of ${_words(phrase)}'),
  );

  /// The signature of [phrase]'s proof key, as the fake makes it.
  static ByteData signatureOf(String phrase) =>
      ByteData.sublistView(utf8.encode('signed by ${_words(phrase)}'));

  /// Whether [signature] is by the proof key whose public half is
  /// [proofKey].
  static bool proves(ByteData signature, ByteData? proofKey) {
    if (proofKey == null) {
      return false;
    }
    final signed = utf8.decode(Uint8List.sublistView(signature));
    final key = utf8.decode(Uint8List.sublistView(proofKey));
    return signed.startsWith('signed by ') &&
        key == 'proof key of ${signed.substring('signed by '.length)}';
  }

  static String _words(String phrase) =>
      phrase.trim().toLowerCase().split(RegExp(r'\s+')).join(' ');

  static UnlockedAccountKeys _open(
    String opener,
    protocol.WrappedKeys wrapped,
    PasswordProblem refusal,
  ) {
    final json = jsonDecode(
      utf8.decode(Uint8List.sublistView(wrapped.cipherText)),
    ) as Map<String, Object?>;
    if (json['opener'] != opener) {
      throw PasswordFailed(refusal);
    }
    return UnlockedAccountKeys.fromJson(json['keys']! as Map<String, Object?>);
  }

  static protocol.PasswordCosts get _costs => protocol.PasswordCosts(
    algorithm: 'argon2id13',
    opsLimit: 3,
    memLimit: 64 * 1024 * 1024,
  );

  static void _check(String password) {
    if (password.isEmpty) {
      throw const PasswordFailed(PasswordProblem.passwordUnusable);
    }
  }

  /// As the device checks a new password: at least 12 characters.
  static void _checkNew(String password) {
    _check(password);
    if (password.runes.length < 12) {
      throw const PasswordFailed(PasswordProblem.passwordTooShort);
    }
  }

  NewAccountMaterial _material(
    String password,
    UnlockedAccountKeys keys,
    String phrase,
  ) => NewAccountMaterial(
    setup: protocol.PasswordSetup(
      salt: ByteData(16),
      costs: _costs,
      verifier: ByteData.sublistView(utf8.encode(password)),
      encryptionPublicKey: ByteData.sublistView(keys.encryptionPublicKey),
      signingPublicKey: ByteData.sublistView(keys.signingPublicKey),
      passwordKeys: wrap(password, keys),
      recoveryKeys: wrap(phrase, keys),
      recoveryProofKey: proofKeyOf(phrase),
    ),
    phrase: phrase,
    keys: keys,
  );

  @override
  Future<NewAccountMaterial> newAccount(String password) async {
    _checkNew(password);
    return _material(password, keysNumbered(10 * ++_accounts), fakePhrase);
  }

  @override
  Future<NewAccountMaterial> keepingKeys(
    String password,
    UnlockedAccountKeys keys, {
    String? phrase,
  }) async {
    _checkNew(password);
    return _material(password, keys, phrase ?? fakePhrase);
  }

  @override
  Future<PasswordUnlock> unlock(
    String password, {
    required Uint8List salt,
    required protocol.PasswordCosts costs,
  }) async {
    _check(password);
    final unlock = PasswordUnlock(
      salt: salt,
      costs: costs,
      srpSecret: Uint8List.fromList(utf8.encode(password)),
      keyEncryptionKey: Uint8List.fromList(utf8.encode(password)),
    );
    unlocks.add(unlock);
    return unlock;
  }

  @override
  Future<SrpAnswer> answer(
    PasswordUnlock unlock,
    protocol.PasswordChallenge challenge, {
    required String instanceUrl,
    srp.PasswordProofPurpose purpose = srp.PasswordProofPurpose.signIn,
    List<int> digest = const [],
  }) async => SrpAnswer(
    clientValue: ByteData.sublistView(bindingOf(purpose, digest)),
    // A copy, as a real proof is new bytes: the unlock is wiped after.
    clientProof: ByteData.sublistView(Uint8List.fromList(unlock.srpSecret)),
    verifies: (serverProof) =>
        utf8.decode(Uint8List.sublistView(serverProof)) == 'M2',
  );

  /// What a fake answer carries in place of SRP's A: what it was made for
  /// ([purpose]) and the [digest] of what it sets, as SRP's identity binds
  /// them, for `FakePasswordGateway` to check as the register does.
  static Uint8List bindingOf(
    srp.PasswordProofPurpose purpose,
    List<int> digest,
  ) => utf8.encode(
    '${purpose.name}:${[for (final byte in digest) byte.toRadixString(16).padLeft(2, '0')].join()}',
  );

  /// Whether [answer] was made for [purpose] with [digest] ([bindingOf]).
  static bool binds(
    SrpAnswer answer, {
    required srp.PasswordProofPurpose purpose,
    required List<int> digest,
  }) =>
      utf8.decode(Uint8List.sublistView(answer.clientValue)) ==
      utf8.decode(bindingOf(purpose, digest));

  @override
  Future<UnlockedAccountKeys> openKeys(
    PasswordUnlock unlock,
    protocol.WrappedKeys wrapped, {
    required Uint8List encryptionPublicKey,
    required Uint8List signingPublicKey,
  }) async => _open(
    utf8.decode(unlock.keyEncryptionKey),
    wrapped,
    PasswordProblem.instanceUnproven,
  );

  @override
  Future<protocol.NewPassword> newPassword(
    String password,
    UnlockedAccountKeys keys,
  ) async {
    _checkNew(password);
    return protocol.NewPassword(
      salt: ByteData(16),
      costs: _costs,
      verifier: ByteData.sublistView(utf8.encode(password)),
      passwordKeys: wrap(password, keys),
    );
  }

  @override
  Future<UnlockedAccountKeys> openWithPhrase(
    String phrase,
    protocol.WrappedKeys wrapped, {
    required Uint8List encryptionPublicKey,
    required Uint8List signingPublicKey,
  }) async {
    final words = phrase.trim().split(RegExp(r'\s+'));
    if (words.length != 24) {
      throw const PasswordFailed(PasswordProblem.notAPhrase);
    }
    return _open(
      words.join(' ').toLowerCase(),
      wrapped,
      PasswordProblem.phraseDoesNotFit,
    );
  }

  @override
  Future<ByteData> signKeyProof(
    String phrase,
    protocol.KeyProofChallenge challenge, {
    required String instanceUrl,
    protocol.NewPassword? password,
  }) async {
    if (phrase.trim().split(RegExp(r'\s+')).length != 24) {
      throw const PasswordFailed(PasswordProblem.notAPhrase);
    }
    return signatureOf(phrase);
  }

  @override
  Future<NewPhraseMaterial> newPhrase(UnlockedAccountKeys keys) async => (
    phrase: otherFakePhrase,
    recoveryKeys: wrap(otherFakePhrase, keys),
    recoveryProofKey: proofKeyOf(otherFakePhrase),
  );

  static String _passkeyOpener(Uint8List prf, Uint8List passkeyId) =>
      'passkey ${base64Encode(passkeyId)} ${base64Encode(prf)}';

  @override
  Future<protocol.WrappedKeys> wrapForPasskey(
    Uint8List prf,
    Uint8List passkeyId,
    UnlockedAccountKeys keys,
  ) async => wrap(_passkeyOpener(prf, passkeyId), keys);

  @override
  Future<UnlockedAccountKeys> openWithPasskey(
    Uint8List prf,
    Uint8List passkeyId,
    protocol.WrappedKeys wrapped, {
    required Uint8List encryptionPublicKey,
    required Uint8List signingPublicKey,
  }) async => _open(
    _passkeyOpener(prf, passkeyId),
    wrapped,
    PasswordProblem.instanceUnproven,
  );
}
