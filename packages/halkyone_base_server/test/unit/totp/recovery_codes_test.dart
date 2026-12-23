import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:halkyone_base_server/src/totp/recovery_codes.dart';
import 'package:test/test.dart';

void main() {
  /// The instance's key the hashes are made with (`recoveryCodeKey`).
  const key = 'a key of the instance, kept outside its database';

  test('a set has ten codes, as short codes are shown, and only their hashes '
      'are kept', () {
    final set = RecoveryCodes.generate(key);
    expect(set.codes, hasLength(recoveryCodeCount));
    expect(set.hashes, hasLength(recoveryCodeCount));
    for (final code in set.codes) {
      expect(
        code,
        matches(RegExp(r'^[0-9A-HJKMNP-TV-Z]{4}-[0-9A-HJKMNP-TV-Z]{4}$')),
      );
    }
    for (final hash in set.hashes) {
      expect(hash, matches(RegExp(r'^[0-9a-f]{64}$')));
    }
    // No code is among the kept hashes, as itself.
    expect(set.hashes.toSet().intersection(set.codes.toSet()), isEmpty);
    expect(set.codes.toSet(), hasLength(recoveryCodeCount));
  });

  test('a code is accepted once: the hash left out of what to keep', () {
    final set = RecoveryCodes.generate(key);
    final use = useRecoveryCode(set.codes[3], set.hashes, key);
    expect(use, isA<RecoveryCodeAccepted>());
    final remaining = (use as RecoveryCodeAccepted).remaining;
    expect(remaining, hasLength(recoveryCodeCount - 1));
    expect(remaining, isNot(contains(set.hashes[3])));
    expect(
      useRecoveryCode(set.codes[3], remaining, key),
      isA<RecoveryCodeRefused>(),
    );
    // The others still count.
    expect(
      useRecoveryCode(set.codes[4], remaining, key),
      isA<RecoveryCodeAccepted>(),
    );
  });

  test('typed as people type: case, spaces, no dash, O for 0 and I or L for '
      '1 count alike', () {
    final set = RecoveryCodes.generate(key);
    final code = set.codes.first;
    final typed = code
        .toLowerCase()
        .replaceAll('-', ' ')
        .replaceAll('0', 'o')
        .replaceAll('1', 'l');
    expect(
      useRecoveryCode(typed, set.hashes, key),
      isA<RecoveryCodeAccepted>(),
    );
  });

  test("a code of another set, or no code at all, isn't accepted", () {
    final set = RecoveryCodes.generate(key);
    final other = RecoveryCodes.generate(key);
    expect(
      useRecoveryCode(other.codes.first, set.hashes, key),
      isA<RecoveryCodeRefused>(),
    );
    expect(useRecoveryCode('', set.hashes, key), isA<RecoveryCodeRefused>());
    expect(
      useRecoveryCode(set.codes.first, const [], key),
      isA<RecoveryCodeRefused>(),
    );
    // A hash typed as a code is no code.
    expect(
      useRecoveryCode(set.hashes.first, set.hashes, key),
      isA<RecoveryCodeRefused>(),
    );
  });

  test("kept under the instance's key: the same codes under another key, as "
      "a leaked database's hashes without the key, are worth nothing", () {
    final set = RecoveryCodes.generate(key);
    const otherKey = 'another instance key, just as long as the first';
    expect(
      useRecoveryCode(set.codes.first, set.hashes, otherKey),
      isA<RecoveryCodeRefused>(),
    );
    // Plain SHA-256 of a code, as a database without the key would let one
    // check guesses against, is none of the hashes.
    expect(
      set.hashes,
      isNot(contains(sha256.convert(utf8.encode(set.codes.first)).toString())),
    );
  });

  test('a key too short to keep the hashes from being guessed is refused', () {
    expect(() => RecoveryCodes.generate(''), throwsArgumentError);
    expect(() => RecoveryCodes.generate('short'), throwsArgumentError);
    expect(
      () => useRecoveryCode('K7QX-M2PD', const [], 'short'),
      throwsArgumentError,
    );
  });
}
