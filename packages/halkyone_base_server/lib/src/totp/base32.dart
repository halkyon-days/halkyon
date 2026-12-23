import 'dart:typed_data';

/// RFC 4648's base 32 (section 6), as authenticator apps read a TOTP secret.

const _alphabet = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ234567';

/// [bytes] in base 32, with the `=` padding RFC 4648 adds unless [padding]
/// is false (an `otpauth://` URI's secret goes without).
String base32Encode(List<int> bytes, {bool padding = true}) {
  final out = StringBuffer();
  var buffer = 0;
  var bits = 0;
  for (final byte in bytes) {
    buffer = (buffer << 8) | (byte & 0xff);
    bits += 8;
    while (bits >= 5) {
      out.write(_alphabet[(buffer >> (bits - 5)) & 31]);
      bits -= 5;
    }
    buffer &= (1 << bits) - 1;
  }
  if (bits > 0) {
    out.write(_alphabet[(buffer << (5 - bits)) & 31]);
  }
  if (padding) {
    while (out.length % 8 != 0) {
      out.write('=');
    }
  }
  return out.toString();
}

/// The bytes [text] stands for in base 32, with its padding or without;
/// a [FormatException] for anything else (another letter, padding in the
/// middle, bits left over that aren't zero, a length no bytes give).
Uint8List base32Decode(String text) {
  final trimmed = text.replaceFirst(RegExp(r'=+$'), '');
  if (trimmed.contains('=')) {
    throw FormatException('Padding inside base 32', text);
  }
  // Lengths of whole bytes: 8 characters per 5 bytes, a tail of 2, 4, 5 or 7.
  if (const {1, 3, 6}.contains(trimmed.length % 8)) {
    throw FormatException('No bytes have this length in base 32', text);
  }
  final out = <int>[];
  var buffer = 0;
  var bits = 0;
  for (final character in trimmed.split('')) {
    final value = _alphabet.indexOf(character);
    if (value < 0) {
      throw FormatException('Not base 32: $character', text);
    }
    buffer = (buffer << 5) | value;
    bits += 5;
    if (bits >= 8) {
      out.add((buffer >> (bits - 8)) & 0xff);
      bits -= 8;
    }
    buffer &= (1 << bits) - 1;
  }
  if (buffer != 0) {
    throw FormatException('Base 32 with bits left over', text);
  }
  return Uint8List.fromList(out);
}
