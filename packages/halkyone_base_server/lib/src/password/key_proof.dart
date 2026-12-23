import 'dart:convert';
import 'dart:typed_data';

import 'package:crypto/crypto.dart' as hashes;
import 'package:cryptography/cryptography.dart';
import 'package:halkyone_base_server/src/generated/protocol.dart';
import 'package:serverpod/serverpod.dart';

// What a device proves and signs, bound to the instance it addresses and
// to what the proof is for (ADR 0017; the second reading's M6, the full
// reading's device medium 1): SRP's identity and the recovery phrase's
// proof carry the instance's base URL the device addressed, so a hostile
// instance a person was lured into adding can't relay them to the real
// one, which takes them only for its own; the owner's proof carries what it
// is for and the digest of what it sets, so nobody between can swap in a
// password, a phrase or an authenticator of their own, nor take a proof
// made for one change to make another; and a phrase's proof for a new
// password signs that password. The phrase's proof key is the phrase's own
// (`recoveryProofKey`), never the account's signing key.
// halkyone_base_client's `key_proof.dart` makes the same bytes.

/// What a proof of the password is made for: the words SRP's identity
/// carries. Worked out from the call that brings the proof, never sent.
enum PasswordProofPurpose {
  /// Signing in.
  signIn('sign in'),

  /// Asking for the reset of a lost authenticator.
  authenticatorReset('authenticator reset'),

  /// A new password while signed in.
  newPassword('new password'),

  /// A new recovery phrase while signed in.
  newPhrase('new phrase'),

  /// New recovery codes in place of the old.
  newRecoveryCodes('new recovery codes'),

  /// Confirming the account's first authenticator.
  firstAuthenticator('first authenticator'),

  /// Confirming another authenticator.
  addAuthenticator('add authenticator'),

  /// Removing a confirmed authenticator.
  removeAuthenticator('remove authenticator'),

  /// Keeping a passkey just made.
  addPasskey('add passkey'),

  /// Removing a passkey.
  removePasskey('remove passkey'),

  /// Calling off the account's resets waiting.
  callOffResets('call off resets'),

  /// Deleting the account.
  deleteAccount('delete account');

  PasswordProofPurpose(this.label);

  /// The words SRP's identity carries.
  final String label;
}

/// SRP's identity I for [challenge] on [instanceUrl] (the instance's base
/// URL the device addressed, [canonicalInstanceUrl]), for [purpose], with
/// the [digest] of what the proof sets: x comes from Argon2id over the
/// password and salt alone, so I only binds the proof, to this challenge,
/// this instance, this purpose and this change.
Uint8List passwordIdentity(
  UuidValue challenge,
  String instanceUrl, {
  PasswordProofPurpose purpose = PasswordProofPurpose.signIn,
  List<int> digest = const [],
}) => _framed([
  utf8.encode('halkyon srp identity v2'),
  challenge.toBytes(),
  utf8.encode(canonicalInstanceUrl(instanceUrl)),
  utf8.encode(purpose.label),
  digest,
]);

/// [url], an instance's base URL, as proofs bind it: the scheme and host in
/// lower case, the port only where it isn't the scheme's own, the path
/// ending in `/`, nothing after it. Refused ([FormatException]) for what is
/// no HTTP or HTTPS address of a host, or names someone in it.
String canonicalInstanceUrl(String url) {
  final uri = Uri.tryParse(url.trim());
  final scheme = uri?.scheme.toLowerCase();
  if (uri == null ||
      (scheme != 'https' && scheme != 'http') ||
      uri.host.isEmpty ||
      uri.userInfo.isNotEmpty) {
    throw FormatException("Not an instance's base URL", url);
  }
  final host = uri.host.toLowerCase();
  final shownHost = host.contains(':') ? '[$host]' : host;
  final ownPort = scheme == 'https' ? 443 : 80;
  final port = uri.hasPort && uri.port != ownPort ? ':${uri.port}' : '';
  final path = uri.path.endsWith('/') ? uri.path : '${uri.path}/';
  return '$scheme://$shownHost$port$path';
}

/// What proving the recovery phrase is for. The purposes only SimpleLogin's
/// accounts had, which proved their password with a proof key of its own
/// (unlocking the keys, a new password or phrase, deleting the account,
/// calling off a reset, mending a link), went with them (ADR 0055, D7).
enum KeyProofPurpose {
  /// Asking for the reset of a lost authenticator.
  authenticatorReset('authenticator reset'),

  /// Setting a new password, the keys staying.
  passwordReset('password reset');

  KeyProofPurpose(this.label);

  /// The words the message carries.
  final String label;
}

/// What the device signs with the phrase's proof key: a label naming the
/// format, the challenge's ID (its 16 bytes), its nonce, the [instanceUrl]
/// the device addressed ([canonicalInstanceUrl]), the [purpose] and the
/// [digest] of what it sets ([newPasswordDigest]), each framed by its
/// length; so a signature made for one challenge, instance, purpose or
/// password never counts for another.
Uint8List keyProofMessage(
  UuidValue challenge,
  List<int> nonce, {
  required String instanceUrl,
  required KeyProofPurpose purpose,
  List<int> digest = const [],
}) => _framed([
  utf8.encode('halkyon key proof v3'),
  challenge.toBytes(),
  nonce,
  utf8.encode(canonicalInstanceUrl(instanceUrl)),
  utf8.encode(purpose.label),
  digest,
]);

/// The SHA-256 of [password] as the device sent it, framed: what a proof
/// for it binds (the owner's, or a phrase's).
Uint8List newPasswordDigest(NewPassword password) => _sha256([
  utf8.encode('halkyon new password v1'),
  Uint8List.sublistView(password.salt),
  utf8.encode(password.costs.algorithm),
  utf8.encode('${password.costs.opsLimit}'),
  utf8.encode('${password.costs.memLimit}'),
  Uint8List.sublistView(password.verifier),
  Uint8List.sublistView(password.passwordKeys.nonce),
  Uint8List.sublistView(password.passwordKeys.cipherText),
]);

/// The SHA-256 of a new recovery phrase as the device sent it (the keys
/// wrapped under it, [recoveryKeys], and its proof key's public half,
/// [proofKey]), framed: what the owner's proof for it binds.
Uint8List newPhraseDigest(WrappedKeys recoveryKeys, ByteData proofKey) =>
    _sha256([
      utf8.encode('halkyon new phrase v1'),
      Uint8List.sublistView(recoveryKeys.nonce),
      Uint8List.sublistView(recoveryKeys.cipherText),
      Uint8List.sublistView(proofKey),
    ]);

/// The SHA-256 of authenticator [id] (its 16 bytes), framed: what the
/// owner's proof for confirming or removing it binds.
Uint8List authenticatorDigest(UuidValue id) =>
    _sha256([utf8.encode('halkyon authenticator v1'), id.toBytes()]);

/// The SHA-256 of a passkey as the device sends it, framed: the [ceremony] it
/// was made in, its [response] whole (so its public key can't be swapped) and
/// the account's keys sealed under it ([keys]); what the owner's proof for
/// keeping it binds.
Uint8List passkeyDigest(
  UuidValue ceremony,
  String response,
  WrappedKeys keys,
) => _sha256([
  utf8.encode('halkyon passkey v1'),
  ceremony.toBytes(),
  utf8.encode(response),
  Uint8List.sublistView(keys.nonce),
  Uint8List.sublistView(keys.cipherText),
]);

/// The SHA-256 of passkey [id] (its 16 bytes), framed: what the owner's
/// proof for removing it binds.
Uint8List passkeyRemovalDigest(UuidValue id) =>
    _sha256([utf8.encode('halkyon passkey removal v1'), id.toBytes()]);

Uint8List _sha256(List<List<int>> parts) =>
    Uint8List.fromList(hashes.sha256.convert(_framed(parts)).bytes);

/// [parts], each after its length in four bytes, big-endian.
Uint8List _framed(List<List<int>> parts) {
  final bytes = BytesBuilder(copy: false);
  for (final part in parts) {
    bytes
      ..addByte((part.length >> 24) & 0xff)
      ..addByte((part.length >> 16) & 0xff)
      ..addByte((part.length >> 8) & 0xff)
      ..addByte(part.length & 0xff)
      ..add(part);
  }
  return bytes.takeBytes();
}

/// The base URL a device addressed this server by ([claimed]), which its
/// proofs are bound to ([canonicalInstanceUrl]): where the server runs for
/// real, only its own public one ([publicUrl], `apiServer`'s public scheme,
/// host and port; Serverpod serves at the root, so its path is `/`),
/// refused otherwise ([PasswordRefusal.otherInstance]: the instance is
/// configured under another address than the device reaches it by, or
/// the device names another instance); in development whatever the device
/// names, as an emulator reaches the developer's machine as 10.0.2.2 and a
/// phone on the network by its address. A relaying instance gains nothing
/// either way: the device's proof names the instance it addressed, and the
/// real one checks it for its own.
String deviceInstanceUrl({
  required String runMode,
  required String publicUrl,
  required String claimed,
}) {
  final String url;
  try {
    url = canonicalInstanceUrl(claimed);
  } on FormatException {
    throw PasswordRefusedException(reason: PasswordRefusal.otherInstance);
  }
  if (runMode != ServerpodRunMode.development &&
      url != canonicalInstanceUrl(publicUrl)) {
    throw PasswordRefusedException(reason: PasswordRefusal.otherInstance);
  }
  return url;
}

/// [pod]'s own base URL, as devices address it: `apiServer`'s public
/// scheme, host and port, at the root.
String publicInstanceUrlOf(Serverpod pod) {
  final api = pod.config.apiServer;
  return canonicalInstanceUrl(
    '${api.publicScheme}://${api.publicHost}:${api.publicPort}/',
  );
}

/// [deviceInstanceUrl] on [pod].
String deviceInstanceUrlOn(Serverpod pod, String claimed) => deviceInstanceUrl(
  runMode: pod.runMode,
  publicUrl: publicInstanceUrlOf(pod),
  claimed: claimed,
);

/// Whether [signature] is the account's Ed25519 signature ([publicKey], 32
/// bytes) over [message]; false for anything malformed.
Future<bool> isAccountSignature(
  List<int> message, {
  required List<int> signature,
  required List<int> publicKey,
}) async {
  if (signature.length != 64 || publicKey.length != 32) {
    return false;
  }
  try {
    return await Ed25519().verify(
      message,
      signature: Signature(
        signature,
        publicKey: SimplePublicKey(publicKey, type: KeyPairType.ed25519),
      ),
    );
  } on Object {
    // A public key that isn't a point of the curve, say.
    return false;
  }
}

/// An Ed25519 public key made from [seed] (32 bytes): a decoy's, which is a
/// point of the curve as an account's is.
Future<Uint8List> ed25519PublicKeyFromSeed(List<int> seed) async {
  final pair = await Ed25519().newKeyPairFromSeed(seed);
  return Uint8List.fromList((await pair.extractPublicKey()).bytes);
}

/// An X25519 public key made from [seed] (32 bytes, clamped as a scalar): a
/// decoy's, which is a point of the prime-order subgroup as an account's
/// is; random bytes would be one only one time in sixteen, telling a decoy
/// from an account.
Future<Uint8List> x25519PublicKeyFromSeed(List<int> seed) async {
  final pair = await X25519().newKeyPairFromSeed(seed);
  return Uint8List.fromList((await pair.extractPublicKey()).bytes);
}
