import 'dart:typed_data';

import 'package:halkyone_base_client/halkyone_base_client.dart' as protocol;
import 'package:halkyone_base_client/srp.dart' as srp;

// The digests of what the owner's proofs set (ADR 0017; the full reading's
// device medium 1), from the protocol's objects as the device sends them:
// SRP's identity carries them, so whoever stands between the device and
// the register can swap nothing in around a proof. halkyone_base_server's
// `key_proof.dart` makes the same bytes from what it receives.

/// The digest of a new [password] (its salt, costs, verifier and wrapping).
Uint8List newPasswordDigestOf(protocol.NewPassword password) =>
    srp.newPasswordDigest(
      salt: Uint8List.sublistView(password.salt),
      algorithm: password.costs.algorithm,
      opsLimit: password.costs.opsLimit,
      memLimit: password.costs.memLimit,
      verifier: Uint8List.sublistView(password.verifier),
      keysNonce: Uint8List.sublistView(password.passwordKeys.nonce),
      keysCipherText: Uint8List.sublistView(password.passwordKeys.cipherText),
    );

/// The digest of a new recovery phrase: the keys wrapped under it
/// ([recoveryKeys]) and its proof key's public half ([proofKey]).
Uint8List newPhraseDigestOf(
  protocol.WrappedKeys recoveryKeys,
  ByteData proofKey,
) => srp.newPhraseDigest(
  keysNonce: Uint8List.sublistView(recoveryKeys.nonce),
  keysCipherText: Uint8List.sublistView(recoveryKeys.cipherText),
  proofKey: Uint8List.sublistView(proofKey),
);

/// The digest of a passkey just made: its [ceremony], its answer
/// ([response]) and the account's keys wrapped for it ([keys]).
Uint8List passkeyDigestOf(
  String ceremony,
  String response,
  protocol.WrappedKeys keys,
) => srp.passkeyDigest(
  ceremony: protocol.UuidValue.fromString(ceremony).toBytes(),
  response: response,
  keysNonce: Uint8List.sublistView(keys.nonce),
  keysCipherText: Uint8List.sublistView(keys.cipherText),
);

/// The digest of the passkey whose ID is [id], to remove it.
Uint8List passkeyRemovalDigestOf(String id) =>
    srp.passkeyRemovalDigest(protocol.UuidValue.fromString(id).toBytes());

/// The digest of the authenticator whose ID is [id].
Uint8List authenticatorDigestOf(String id) =>
    srp.authenticatorDigest(protocol.UuidValue.fromString(id).toBytes());
