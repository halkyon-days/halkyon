import 'dart:convert';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';

// What the device proves and signs with, bound to the instance it addresses
// and to what the proof is for (ADR 0017; the second reading's M6, the full
// reading's device medium 1): a hostile instance a person was lured into
// adding can't relay a sign-in or a phrase's proof to the real one, which
// takes them only for its own base URL; nobody between the device and the
// register can swap in a password, a phrase or an authenticator of their
// own around the owner's proof, nor take a proof made for one change to
// make another. halkyone_base_server's `key_proof.dart` makes the same bytes.

/// What a proof of the password is made for: the words SRP's identity
/// carries ([label]). The register takes a proof only for the purpose it
/// works out from the call that brings it, so a proof made for one never
/// counts for another.
enum PasswordProofPurpose(final String label) {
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
  deleteAccount('delete account'),
}

/// SRP's identity I for the [challenge] (its 16 bytes) on [instanceUrl],
/// the instance's base URL as the device addresses it
/// ([canonicalInstanceUrl]), for [purpose], with the [digest] of what the
/// proof sets (none where it sets nothing). SRP's x comes from Argon2id
/// over the password and salt alone, so I only binds the proof: to this
/// challenge, this instance, this purpose and this change.
Uint8List passwordIdentity(
  List<int> challenge,
  String instanceUrl, {
  PasswordProofPurpose purpose = PasswordProofPurpose.signIn,
  List<int> digest = const [],
}) => _framed([
  utf8.encode('halkyon srp identity v2'),
  challenge,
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

/// What proving the recovery phrase is for, by the words the message
/// carries ([label]). The purposes only SimpleLogin's accounts had went with
/// them (ADR 0055, D7).
enum KeyProofPurpose(final String label) {
  /// Asking for the reset of a lost authenticator.
  authenticatorReset('authenticator reset'),

  /// Setting a new password, the keys staying.
  passwordReset('password reset'),
}

/// What the device signs with the recovery phrase's proof key to prove the
/// phrase: a label naming the format, the challenge's ID (its 16 bytes),
/// the register's nonce, the [instanceUrl] the device addresses
/// ([canonicalInstanceUrl]), the [purpose], and the [digest] of what it
/// sets ([newPasswordDigest] for a new password; none for a reset of the
/// authenticators), each framed by its length.
Uint8List keyProofMessage(
  List<int> challenge,
  List<int> nonce, {
  required String instanceUrl,
  required KeyProofPurpose purpose,
  List<int> digest = const [],
}) => _framed([
  utf8.encode('halkyon key proof v3'),
  challenge,
  nonce,
  utf8.encode(canonicalInstanceUrl(instanceUrl)),
  utf8.encode(purpose.label),
  digest,
]);

/// The SHA-256 of a new password as the device sends it (the salt,
/// Argon2id's costs, SRP's verifier, the keys wrapped under it), framed:
/// what a proof for a new password binds, so nobody between the device and
/// the register can swap in another.
Uint8List newPasswordDigest({
  required List<int> salt,
  required String algorithm,
  required int opsLimit,
  required int memLimit,
  required List<int> verifier,
  required List<int> keysNonce,
  required List<int> keysCipherText,
}) => _sha256([
  utf8.encode('halkyon new password v1'),
  salt,
  utf8.encode(algorithm),
  utf8.encode('$opsLimit'),
  utf8.encode('$memLimit'),
  verifier,
  keysNonce,
  keysCipherText,
]);

/// The SHA-256 of a new recovery phrase as the device sends it (the keys
/// wrapped under it and its proof key's public half), framed: what the
/// owner's proof for it binds.
Uint8List newPhraseDigest({
  required List<int> keysNonce,
  required List<int> keysCipherText,
  required List<int> proofKey,
}) => _sha256([
  utf8.encode('halkyon new phrase v1'),
  keysNonce,
  keysCipherText,
  proofKey,
]);

/// The SHA-256 of an authenticator's ID (its 16 bytes), framed: what the
/// owner's proof for confirming or removing it binds.
Uint8List authenticatorDigest(List<int> id) =>
    _sha256([utf8.encode('halkyon authenticator v1'), id]);

/// The SHA-256 of a passkey as the device sends it, framed: the [ceremony]'s
/// ID (its 16 bytes), the answer whole ([response]) and the account's keys
/// sealed under it; what the owner's proof for keeping it binds.
Uint8List passkeyDigest({
  required List<int> ceremony,
  required String response,
  required List<int> keysNonce,
  required List<int> keysCipherText,
}) => _sha256([
  utf8.encode('halkyon passkey v1'),
  ceremony,
  utf8.encode(response),
  keysNonce,
  keysCipherText,
]);

/// The SHA-256 of a passkey's ID (its 16 bytes), framed: what the owner's
/// proof for removing it binds.
Uint8List passkeyRemovalDigest(List<int> id) =>
    _sha256([utf8.encode('halkyon passkey removal v1'), id]);

Uint8List _sha256(List<List<int>> parts) =>
    Uint8List.fromList(sha256.convert(_framed(parts)).bytes);

/// [parts], each after its length in four bytes, big-endian, so no part
/// can run into the next.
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
