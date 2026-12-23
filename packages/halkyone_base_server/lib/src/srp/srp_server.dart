import 'dart:math';
import 'dart:typed_data';

import 'package:halkyone_base_server/src/srp/srp_group.dart';
import 'package:halkyone_base_server/src/srp/srp_math.dart';
import 'package:meta/meta.dart';

/// SRP-6a's register side (ADR 0017), in two steps a sign-in's two requests
/// take: [srpChallenge] answers the client's A with B, keeping the secret b
/// until [srpVerify] checks the client's proof M1 and answers with M2. The
/// register keeps only the verifier v = g^x mod N the device made at sign-up:
/// it never sees the password, nor anything that would sign in in its place.

/// B for the client, and the secret b that made it, which the register keeps
/// (for this one sign-in, briefly) and never sends.
final class SrpChallenge {
  SrpChallenge._(this.secret, this.publicValue);

  /// A challenge kept between a sign-in's two steps, as the register stores
  /// it (for at most two minutes, once): its secret b and its B.
  SrpChallenge.kept({required this.secret, required this.publicValue});

  /// b.
  final BigInt secret;

  /// B = (k·v + g^b) mod N, sent to the client.
  final BigInt publicValue;
}

/// The first step: B for the account whose [verifier] the register keeps,
/// from a fresh secret b of 256 bits from [random] (the system's secure one
/// by default).
SrpChallenge srpChallenge(SrpGroup group, BigInt verifier, {Random? random}) {
  final source = random ?? Random.secure();
  while (true) {
    final challenge = srpChallengeWithSecret(
      group,
      verifier,
      randomExponent(source),
    );
    // B ≡ 0 (mod N) would make the key known; its chance is nil, its check
    // free.
    if (isPublicValue(group, challenge.publicValue)) {
      return challenge;
    }
  }
}

/// The first step with the secret [secret] given, only for RFC 5054's test
/// vectors.
@visibleForTesting
SrpChallenge srpChallengeWithSecret(
  SrpGroup group,
  BigInt verifier,
  BigInt secret,
) => SrpChallenge._(
  secret,
  (multiplierOf(group) * verifier + group.g.modPow(secret, group.n)) % group.n,
);

/// The second step: whether the client's [clientProof] M1, made with its A
/// ([clientValue]) against this [challenge], shows it knows the password of
/// the account [identity] (whose [salt] and [verifier] the register keeps).
/// Accepted, it gives M2 for the client and the key K both now share.
SrpVerification srpVerify(
  SrpGroup group, {
  required List<int> identity,
  required List<int> salt,
  required BigInt verifier,
  required SrpChallenge challenge,
  required BigInt clientValue,
  required List<int> clientProof,
}) {
  if (!isPublicValue(group, clientValue)) {
    return const SrpRefused(SrpRefusal.invalidClientValue);
  }
  final scrambler = scramblerOf(group, clientValue, challenge.publicValue);
  if (scrambler == BigInt.zero) {
    return const SrpRefused(SrpRefusal.invalidClientValue);
  }
  final sessionKey = sessionKeyOf(
    group,
    srpServerPremasterSecret(
      group,
      verifier: verifier,
      challenge: challenge,
      clientValue: clientValue,
      scrambler: scrambler,
    ),
  );
  final expected = clientProofOf(
    group,
    identity: identity,
    salt: salt,
    clientValue: clientValue,
    serverValue: challenge.publicValue,
    sessionKey: sessionKey,
  );
  if (!constantTimeEquals(clientProof, expected)) {
    return const SrpRefused(SrpRefusal.wrongProof);
  }
  return SrpAccepted._(
    serverProofOf(
      group,
      clientValue: clientValue,
      clientProof: expected,
      sessionKey: sessionKey,
    ),
    sessionKey,
  );
}

/// S = (A·v^u)^b mod N, exposed for RFC 5054's vectors.
@visibleForTesting
BigInt srpServerPremasterSecret(
  SrpGroup group, {
  required BigInt verifier,
  required SrpChallenge challenge,
  required BigInt clientValue,
  required BigInt scrambler,
}) => (clientValue * verifier.modPow(scrambler, group.n) % group.n).modPow(
  challenge.secret,
  group.n,
);

/// What the register makes of a client's proof.
sealed class SrpVerification {
  const SrpVerification();
}

/// The proof showed the password: M2 for the client, K for both.
final class SrpAccepted extends SrpVerification {
  SrpAccepted._(this.serverProof, this.sessionKey);

  /// M2, sent to the client, which checks it.
  final Uint8List serverProof;

  /// K, the key both sides now share; never sent.
  final Uint8List sessionKey;
}

/// The proof didn't show it.
final class SrpRefused extends SrpVerification {
  const SrpRefused(this.reason);

  /// Why.
  final SrpRefusal reason;
}

/// Why the register refused a client's proof.
enum SrpRefusal {
  /// A is zero modulo N, or out of range, or makes u zero: accepting it
  /// would let anyone sign in.
  invalidClientValue,

  /// M1 isn't the one the password would make: a wrong password, or a value
  /// tampered with on the way.
  wrongProof,
}
