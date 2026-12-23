import 'dart:math';
import 'dart:typed_data';

import 'package:halkyone_base_client/src/srp/srp_group.dart';

/// The arithmetic both sides of SRP-6a share, as the server's half has it
/// too (halkyone_base_server's `srp_math.dart`, which must compute alike: an
/// interoperability test there holds them to each other).
///
/// Byte strings are unsigned and big-endian; PAD(x) is x filled with leading
/// zeros to the length of N.

/// [value] as the fewest unsigned big-endian bytes (one zero byte for zero).
Uint8List bytesOf(BigInt value) {
  if (value.isNegative) {
    throw ArgumentError.value(value, 'value', 'must not be negative');
  }
  var hex = value.toRadixString(16);
  if (hex.length.isOdd) {
    hex = '0$hex';
  }
  return Uint8List.fromList([
    for (var i = 0; i < hex.length; i += 2)
      int.parse(hex.substring(i, i + 2), radix: 16),
  ]);
}

/// PAD([value]): its bytes filled with leading zeros to [length].
Uint8List padded(BigInt value, int length) {
  final bytes = bytesOf(value);
  if (bytes.length > length) {
    throw ArgumentError.value(value, 'value', 'is longer than $length bytes');
  }
  return Uint8List(length)..setRange(length - bytes.length, length, bytes);
}

/// The unsigned big-endian number [bytes] stand for.
BigInt numberOf(List<int> bytes) {
  var value = BigInt.zero;
  for (final byte in bytes) {
    value = (value << 8) | BigInt.from(byte);
  }
  return value;
}

/// H over [parts], one after the other.
Uint8List hashOf(SrpGroup group, Iterable<List<int>> parts) =>
    Uint8List.fromList(
      group.hash.convert([for (final part in parts) ...part]).bytes,
    );

/// k = H(N | PAD(g)).
BigInt multiplierOf(SrpGroup group) =>
    numberOf(hashOf(group, [bytesOf(group.n), padded(group.g, group.length)]));

/// u = H(PAD(A) | PAD(B)).
BigInt scramblerOf(SrpGroup group, BigInt clientValue, BigInt serverValue) =>
    numberOf(
      hashOf(group, [
        padded(clientValue, group.length),
        padded(serverValue, group.length),
      ]),
    );

/// K = H(PAD(S)), the key both sides end up with.
Uint8List sessionKeyOf(SrpGroup group, BigInt premasterSecret) =>
    hashOf(group, [padded(premasterSecret, group.length)]);

/// M1 = H(H(N) xor H(g) | H(I) | s | PAD(A) | PAD(B) | K): the client's
/// proof that it knows the password.
Uint8List clientProofOf(
  SrpGroup group, {
  required List<int> identity,
  required List<int> salt,
  required BigInt clientValue,
  required BigInt serverValue,
  required List<int> sessionKey,
}) {
  final hashOfN = hashOf(group, [bytesOf(group.n)]);
  final hashOfG = hashOf(group, [bytesOf(group.g)]);
  return hashOf(group, [
    [for (var i = 0; i < hashOfN.length; i++) hashOfN[i] ^ hashOfG[i]],
    hashOf(group, [identity]),
    salt,
    padded(clientValue, group.length),
    padded(serverValue, group.length),
    sessionKey,
  ]);
}

/// M2 = H(PAD(A) | M1 | K): the server's proof that it holds the verifier.
Uint8List serverProofOf(
  SrpGroup group, {
  required BigInt clientValue,
  required List<int> clientProof,
  required List<int> sessionKey,
}) => hashOf(group, [
  padded(clientValue, group.length),
  clientProof,
  sessionKey,
]);

/// Whether a public value lies in 1 … N − 1: zero (mod N) would let the
/// other side's key be known without the password.
bool isPublicValue(SrpGroup group, BigInt value) =>
    value > BigInt.zero && value < group.n;

/// Whether [a] and [b] are equal, in a time that depends only on their
/// lengths, which are public.
bool constantTimeEquals(List<int> a, List<int> b) {
  if (a.length != b.length) {
    return false;
  }
  var difference = 0;
  for (var i = 0; i < a.length; i++) {
    difference |= a[i] ^ b[i];
  }
  return difference == 0;
}

/// A fresh secret exponent of 256 bits from [random], never zero.
BigInt randomExponent(Random random) {
  while (true) {
    final value = numberOf([for (var i = 0; i < 32; i++) random.nextInt(256)]);
    if (value != BigInt.zero) {
      return value;
    }
  }
}
