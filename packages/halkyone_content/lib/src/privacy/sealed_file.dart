import 'dart:convert';
import 'dart:typed_data';

import 'package:halkyone_content/src/privacy/content_cipher.dart';

/// A file sealed as every app seals one (Halkyon's ADR 0019, D5;
/// Halkyon's ADR 0043): `HLKF`, the format's version (1), the length of the
/// key's ID and the ID itself, the nonce (24 bytes), then the sealed
/// payload (the signature and the ciphertext). The server checks the first
/// five bytes alone (halkyone_base's `finishFileUpload`).
abstract final class SealedFile() {
  /// What a sealed file starts with.
  static final magic = utf8.encode('HLKF');

  /// The format's version.
  static const version = 1;

  static const _nonceLength = 24;

  /// [plain] sealed with [cipher]'s key [keyId] for the [context] it belongs
  /// to (its row, so it opens for no other). Throws a [StateError] for a key
  /// not open there.
  static Uint8List seal(
    ContentCipher cipher,
    Uint8List plain, {
    required String keyId,
    required List<int> context,
  }) {
    final sealed = cipher.seal(plain, keyId: keyId, context: context);
    final id = utf8.encode(keyId);
    return Uint8List.fromList([
      ...magic,
      version,
      id.length,
      ...id,
      ...sealed.nonce,
      ...sealed.payload,
    ]);
  }

  /// What [sealed] holds, for the [context] it belongs to; null where it
  /// isn't a sealed file or doesn't open with [cipher] (its key isn't open,
  /// it was changed, or it belongs elsewhere).
  static Uint8List? open(
    ContentCipher cipher,
    Uint8List sealed, {
    required List<int> context,
  }) {
    final header = magic.length + 2;
    if (sealed.length < header ||
        !_startsWith(sealed, magic) ||
        sealed[magic.length] != version) {
      return null;
    }
    final idLength = sealed[magic.length + 1];
    if (sealed.length < header + idLength + _nonceLength) {
      return null;
    }
    final String keyId;
    try {
      keyId = utf8.decode(
        Uint8List.sublistView(sealed, header, header + idLength),
      );
    } on FormatException {
      return null;
    }
    final nonceAt = header + idLength;
    return cipher.unseal(
      SealedPayload(
        keyId: keyId,
        nonce: Uint8List.sublistView(sealed, nonceAt, nonceAt + _nonceLength),
        payload: Uint8List.sublistView(sealed, nonceAt + _nonceLength),
      ),
      context: context,
    );
  }

  static bool _startsWith(Uint8List bytes, List<int> prefix) {
    for (var i = 0; i < prefix.length; i++) {
      if (bytes[i] != prefix[i]) {
        return false;
      }
    }
    return true;
  }
}
