import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:halkyone_core/halkyone_core.dart' show bip39English;
import 'package:halkyone_keys/src/key_refused.dart';
import 'package:sodium/sodium_sumo.dart';

/// The recovery phrase (ADR 0017): 24 words of BIP-39's English list for
/// 256 random bits and an 8-bit checksum, written down by the person at
/// sign-up. Its bits make the recovery key, which wraps the account's
/// private keys a second time: with the phrase, a lost password keeps
/// everything. The phrase never leaves the device it is typed into.

/// libsodium's KDF context for the recovery key (exactly 8 bytes).
const _recoveryContext = 'hlkrcvy1';

/// libsodium's KDF context for the seed of the phrase's proof key (exactly
/// 8 bytes): a sibling of the recovery key, never derivable from it or from
/// the account's keys.
const _proofContext = 'hlkrprf1';

/// How many random bytes a new phrase stands for: 256 bits, 24 words.
const recoveryEntropyBytes = 32;

/// A new phrase from [recoveryEntropyBytes] random bytes.
String newRecoveryPhrase(SodiumSumo sodium) {
  final entropy = sodium.randombytes.buf(recoveryEntropyBytes);
  try {
    return recoveryPhraseOf(entropy);
  } finally {
    entropy.fillRange(0, entropy.length, 0);
  }
}

/// BIP-39's mnemonic for [entropy] (16 to 32 bytes, a multiple of 4): the
/// entropy, then the first entropy-bits ÷ 32 bits of its SHA-256, read as
/// 11-bit indexes into the English list.
String recoveryPhraseOf(List<int> entropy) {
  if (entropy.length < 16 || entropy.length > 32 || entropy.length % 4 != 0) {
    throw ArgumentError.value(
      entropy.length,
      'entropy',
      'must be 16 to 32 bytes, a multiple of 4',
    );
  }
  final checksumBits = entropy.length * 8 ~/ 32;
  final bits = [
    ..._bitsOf(entropy),
    ..._bitsOf(sha256.convert(entropy).bytes).take(checksumBits),
  ];
  return [
    for (var i = 0; i < bits.length; i += 11)
      bip39English[bits
          .sublist(i, i + 11)
          .fold(0, (index, bit) => (index << 1) | bit)],
  ].join(' ');
}

/// The entropy [phrase] stands for, its checksum checked; refused
/// ([KeyRefused]) for a length BIP-39 doesn't have, a word not on the
/// English list, or a checksum that doesn't match. Case, the spaces
/// between words and numbers before them (`1. abandon`, as the apps' saved
/// file lists them) don't matter: no word on the list is a number.
Uint8List entropyOfRecoveryPhrase(String phrase) {
  final words = [
    for (final word in phrase.trim().toLowerCase().split(RegExp(r'\s+')))
      if (!_number.hasMatch(word)) word,
  ];
  if (!const {12, 15, 18, 21, 24}.contains(words.length)) {
    throw const KeyRefused(KeyRefusal.phraseLength);
  }
  final bits = <int>[];
  for (final word in words) {
    final index = _indexOf(word);
    if (index == null) {
      throw const KeyRefused(KeyRefusal.phraseWord);
    }
    for (var shift = 10; shift >= 0; shift--) {
      bits.add((index >> shift) & 1);
    }
  }
  final checksumBits = bits.length ~/ 33;
  final entropyBits = bits.length - checksumBits;
  final entropy = Uint8List(entropyBits ~/ 8);
  for (var i = 0; i < entropy.length; i++) {
    entropy[i] = bits
        .sublist(i * 8, i * 8 + 8)
        .fold(0, (byte, bit) => (byte << 1) | bit);
  }
  final expected = _bitsOf(sha256.convert(entropy).bytes).take(checksumBits);
  if (!_sameBits(bits.sublist(entropyBits), expected.toList())) {
    entropy.fillRange(0, entropy.length, 0);
    throw const KeyRefused(KeyRefusal.phraseChecksum);
  }
  return entropy;
}

/// The recovery key [phrase] stands for: its 256 random bits through
/// libsodium's KDF, in guarded memory. Refused as
/// [entropyOfRecoveryPhrase] refuses, and for a phrase of fewer than 256
/// bits (recovery phrases are 24 words).
SecureKey recoveryKeyOf(SodiumSumo sodium, String phrase) =>
    _subkeyOf(sodium, phrase, _recoveryContext);

/// The phrase's proof key (ADR 0017): an Ed25519 pair whose seed is
/// derived from [phrase]'s 256 bits alone, under a KDF context of its own,
/// so neither the recovery key nor the account's keys (which every
/// signed-in device keeps) can make it. The register keeps its public half
/// ([recoveryProofPublicKeyOf]) and takes a signature by it as proof that
/// whoever asks holds the phrase; the device derives the pair only while
/// the phrase is typed, and keeps nothing of it. Refused as
/// [recoveryKeyOf] refuses.
KeyPair recoveryProofKeysOf(SodiumSumo sodium, String phrase) {
  final seed = _subkeyOf(sodium, phrase, _proofContext);
  try {
    return sodium.crypto.sign.seedKeyPair(seed);
  } finally {
    seed.dispose();
  }
}

/// The public half of [phrase]'s proof key, which the register keeps.
Uint8List recoveryProofPublicKeyOf(SodiumSumo sodium, String phrase) {
  final pair = recoveryProofKeysOf(sodium, phrase);
  try {
    return Uint8List.fromList(pair.publicKey);
  } finally {
    pair.secretKey.dispose();
  }
}

/// The 32-byte subkey of [phrase]'s 256 bits for [context], through
/// libsodium's KDF, in guarded memory; refused as [recoveryKeyOf] refuses.
SecureKey _subkeyOf(SodiumSumo sodium, String phrase, String context) {
  final entropy = entropyOfRecoveryPhrase(phrase);
  try {
    if (entropy.length != recoveryEntropyBytes) {
      throw const KeyRefused(KeyRefusal.phraseLength);
    }
    final master = sodium.secureCopy(entropy);
    try {
      return sodium.crypto.kdf.deriveFromKey(
        masterKey: master,
        context: context,
        subkeyId: BigInt.one,
        subkeyLen: 32,
      );
    } finally {
      master.dispose();
    }
  } finally {
    entropy.fillRange(0, entropy.length, 0);
  }
}

/// [bytes] as bits, most significant first.
Iterable<int> _bitsOf(List<int> bytes) sync* {
  for (final byte in bytes) {
    for (var shift = 7; shift >= 0; shift--) {
      yield (byte >> shift) & 1;
    }
  }
}

bool _sameBits(List<int> a, List<int> b) {
  if (a.length != b.length) {
    return false;
  }
  var difference = 0;
  for (var i = 0; i < a.length; i++) {
    difference |= a[i] ^ b[i];
  }
  return difference == 0;
}

/// [word]'s index in the English list (sorted, so found by halving), or
/// null.
int? _indexOf(String word) {
  var low = 0;
  var high = bip39English.length - 1;
  while (low <= high) {
    final middle = (low + high) ~/ 2;
    final order = bip39English[middle].compareTo(word);
    if (order == 0) {
      return middle;
    }
    if (order < 0) {
      low = middle + 1;
    } else {
      high = middle - 1;
    }
  }
  return null;
}

/// A word's number before it in a list (`12.`, `12)` or `12`).
final _number = RegExp(r'^\d+[.)]?$');
