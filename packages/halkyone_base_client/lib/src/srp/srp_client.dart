import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:halkyone_base_client/src/srp/srp_group.dart';
import 'package:halkyone_base_client/src/srp/srp_math.dart';
import 'package:meta/meta.dart';

/// The verifier a register keeps for a password, v = g^x mod N, made on the
/// device at sign-up from [privateValue] (x), which only the device can make
/// (halkyone_keys derives it from the password with Argon2id). The verifier
/// can't sign in in the password's place; guessing the password from it
/// costs an Argon2id per guess.
BigInt srpVerifier(SrpGroup group, BigInt privateValue) =>
    group.g.modPow(privateValue, group.n);

/// RFC 5054's x = H(s | H(I | ":" | P)), only to check this implementation
/// against RFC 5054's test vectors. Halkyon never hashes a password so: its
/// x comes from Argon2id (halkyone_keys), and no password reaches this
/// package.
@visibleForTesting
BigInt rfc5054PrivateValue(
  SrpGroup group, {
  required List<int> salt,
  required String identity,
  required String password,
}) => numberOf(
  hashOf(group, [
    salt,
    hashOf(group, [utf8.encode('$identity:$password')]),
  ]),
);

/// SRP-6a's client side for one sign-in: it makes A ([publicValue]) from a
/// fresh secret a, then, given the register's salt and B, proves that it
/// knows the password (M1) without sending it, and checks the register's
/// proof (M2) in turn. A sign-in that fails starts anew with a new client.
final class SrpClient._(
  /// The group it computes in.
  final SrpGroup group,
  final BigInt _secret,
) {
  /// A client with a fresh secret a of 256 bits from [random] (the system's
  /// secure one by default).
  factory(SrpGroup group, {Random? random}) =>
      SrpClient._(group, randomExponent(random ?? Random.secure()));

  /// A client with the secret [a] given, only for RFC 5054's test vectors.
  @visibleForTesting
  factory withSecret(SrpGroup group, BigInt a) => SrpClient._(group, a);

  /// A = g^a mod N, sent to the register first.
  late final BigInt publicValue = group.g.modPow(_secret, group.n);

  /// Answers the register's [serverValue] (B) for the account [identity]
  /// with the [salt] it gave, from the [privateValue] x the device derived
  /// from the password: the proof M1 to send, or the refusal of a B that
  /// would give the password away.
  SrpClientStep respond({
    required List<int> identity,
    required List<int> salt,
    required BigInt privateValue,
    required BigInt serverValue,
  }) {
    if (!isPublicValue(group, serverValue)) {
      return const SrpClientRefused(SrpClientRefusal.invalidServerValue);
    }
    final scrambler = scramblerOf(group, publicValue, serverValue);
    if (scrambler == BigInt.zero) {
      return const SrpClientRefused(SrpClientRefusal.invalidServerValue);
    }
    final premasterSecret = premasterSecretOf(
      privateValue: privateValue,
      serverValue: serverValue,
      scrambler: scrambler,
    );
    final sessionKey = sessionKeyOf(group, premasterSecret);
    final proof = clientProofOf(
      group,
      identity: identity,
      salt: salt,
      clientValue: publicValue,
      serverValue: serverValue,
      sessionKey: sessionKey,
    );
    return SrpClientProof._(
      proof,
      sessionKey,
      serverProofOf(
        group,
        clientValue: publicValue,
        clientProof: proof,
        sessionKey: sessionKey,
      ),
    );
  }

  /// S = (B − k·g^x)^(a + u·x) mod N, exposed for RFC 5054's vectors.
  @visibleForTesting
  BigInt premasterSecretOf({
    required BigInt privateValue,
    required BigInt serverValue,
    required BigInt scrambler,
  }) {
    final base =
        (serverValue -
            multiplierOf(group) * group.g.modPow(privateValue, group.n)) %
        group.n;
    return base.modPow(_secret + scrambler * privateValue, group.n);
  }
}

/// What the client makes of the register's B.
sealed class const SrpClientStep();

/// The proof M1 to send, and what to expect back.
final class SrpClientProof._(
  /// M1, sent to the register.
  final Uint8List proof,

  /// K, the key both sides now share; never sent.
  final Uint8List sessionKey,
  final Uint8List _expectedServerProof,
) extends SrpClientStep {
  /// Whether the register's [serverProof] (M2) shows that it holds the
  /// verifier: only then is the register the one the account was made with.
  bool verifiesServer(List<int> serverProof) =>
      constantTimeEquals(serverProof, _expectedServerProof);

  /// The M2 [verifiesServer] expects, for a check made elsewhere than this
  /// proof was (a browser's worker answers, the page checks; Halkyon's
  /// ADR 0046, D17): compared with [constantTimeEquals] alone.
  Uint8List get expectedServerProof => Uint8List.fromList(_expectedServerProof);
}

/// A B the client refuses to answer.
final class const SrpClientRefused(
  /// Why.
  final SrpClientRefusal reason,
) extends SrpClientStep;

/// Why the client refused the register's B.
enum SrpClientRefusal() {
  /// B is zero modulo N, or out of range, or makes u zero: answering would
  /// let the proof be made without the password.
  invalidServerValue,
}
