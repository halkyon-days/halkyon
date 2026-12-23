/// Why something to do with an account's keys was refused: thrown, as
/// nothing that follows may go on with a key that didn't open or a text
/// that didn't check.
final class const KeyRefused(
  /// Why.
  final KeyRefusal reason,
) implements Exception {
  @override
  String toString() => 'KeyRefused(${reason.name})';
}

/// Why an account's keys or what they protect were refused.
enum KeyRefusal() {
  /// What was to be opened didn't open: the wrong key (a wrong password, a
  /// wrong recovery phrase, another account's), or it was changed since it
  /// was sealed. The two can't be told apart, by design.
  wrongKeyOrTampered,

  /// The private keys opened, but aren't those of the public keys the
  /// account has.
  notTheAccountsKeys,

  /// Content sealed with one data key was opened with another.
  wrongDataKey,

  /// The author's signature doesn't check: the content was changed, or
  /// isn't the author's.
  forgedSignature,

  /// Bytes from elsewhere (an instance's salt, a wrapping, a sealed key)
  /// aren't of the length they must have: refused before anything reads
  /// them, as a device must never trust what an instance sends.
  malformed,

  /// Argon2id's costs named for an account are below what any account may
  /// have, or of another algorithm.
  weakPasswordKdf,

  /// Argon2id's costs named for an account are above what any account may
  /// have: more memory or passes than a device may be asked to spend.
  excessivePasswordKdf,

  /// A recovery phrase of another length than BIP-39's.
  phraseLength,

  /// A word of a recovery phrase isn't on BIP-39's English list.
  phraseWord,

  /// A recovery phrase's checksum doesn't match: a word mistyped or out of
  /// order.
  phraseChecksum,

  /// A hand-over code that is none: of another length, or with a letter
  /// its alphabet has not (Halkyon's ADR 0072, A13).
  handOverCode,
}
