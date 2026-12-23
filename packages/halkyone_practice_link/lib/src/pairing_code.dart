import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart' as crypto;

/// The code that pairs an extension with Halkyon: 128 random bits, shown
/// once by the one and pasted into the other, which both make [key] and [id]
/// from.
final class PairingCode._(final Uint8List _bits) {
  /// A new code, from the system's randomness.
  factory random() {
    final random = Random.secure();
    return PairingCode._(
      Uint8List.fromList([
        for (var i = 0; i < _length; i++) random.nextInt(256),
      ]),
    );
  }

  /// The code [text] holds as [toString] writes it, its case, spaces and
  /// hyphens aside, an O read as 0 and an I or L as 1; null for what is none.
  static PairingCode? tryParse(String text) {
    final letters = text
        .toUpperCase()
        .replaceAll(RegExp(r'[\s-]'), '')
        .replaceAll('O', '0')
        .replaceAll(RegExp('[IL]'), '1');
    if (letters.length != _letters) {
      return null;
    }
    final bits = Uint8List(_length);
    var held = 0;
    var count = 0;
    var at = 0;
    for (final letter in letters.split('')) {
      final value = _alphabet.indexOf(letter);
      if (value < 0) {
        return null;
      }
      held = (held << 5) | value;
      count += 5;
      if (count >= 8) {
        count -= 8;
        bits[at++] = held >> count;
        held &= (1 << count) - 1;
      }
    }
    // the two bits left over are always zero
    return held == 0 ? PairingCode._(bits) : null;
  }

  static const _length = 16;
  static const _letters = 26;

  /// Crockford's Base32, without the letters taken for others.
  static const _alphabet = '0123456789ABCDEFGHJKMNPQRSTVWXYZ';

  /// The key both sides seal with, 32 bytes.
  Uint8List get key => _derived('halkyon practice link key v1', 32);

  /// What names the pairing in the open, 8 bytes, saying nothing of [key].
  Uint8List get id => _derived('halkyon practice link id v1', 8);

  /// HKDF-SHA-256 (RFC 5869) of the code under [label], its salt empty.
  Uint8List _derived(String label, int length) {
    final pseudoRandom = crypto.Hmac(
      crypto.sha256,
      Uint8List(32),
    ).convert(_bits).bytes;
    return Uint8List.fromList(
      crypto.Hmac(
        crypto.sha256,
        pseudoRandom,
      ).convert([...utf8.encode(label), 1]).bytes.sublist(0, length),
    );
  }

  /// The code as it is shown: 26 letters and digits, in groups.
  @override
  String toString() {
    final letters = StringBuffer();
    var held = 0;
    var count = 0;
    for (final byte in _bits) {
      held = (held << 8) | byte;
      count += 8;
      while (count >= 5) {
        count -= 5;
        letters.write(_alphabet[held >> count]);
        held &= (1 << count) - 1;
      }
    }
    letters.write(_alphabet[held << (5 - count)]);
    final text = '$letters';
    return [
      for (var i = 0; i < text.length; i += 5)
        text.substring(i, min(i + 5, text.length)),
    ].join('-');
  }
}
