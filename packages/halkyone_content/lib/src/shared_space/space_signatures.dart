import 'dart:typed_data';

import 'package:halkyone_content/src/privacy/content_cipher.dart';
import 'package:halkyone_content/src/shared_space/key_pins.dart';
import 'package:halkyone_content/src/shared_space/writer_signatures.dart';

/// What a writer signs of what they write, apart from the row it is kept
/// in, which whoever rewrites it after them signs (a comment others react
/// to: Myrmex's ADR 0052, D8): signed by the person as [me], and checked
/// against the signing keys this device pinned for the writer it names in
/// a shared space (Halkyon's ADR 0044, D20), current or former, or the
/// account's own in the person's own space.
class SpaceSignatures(
  final ContentCipher _cipher,
  final KeyPins _pins, {

  /// The person's account ID, as the space's members name them.
  @override required final String me,
}) implements WriterSignatures {
  /// [message] signed by the person, who is its writer.
  @override
  ({String writer, Uint8List signature}) sign(List<int> message) =>
      (writer: me, signature: _cipher.sign(message));

  /// Whether [writer] signed [message] with [signature]: by a signing key
  /// pinned for them where they were seen in the shared [space], by the
  /// account's own where [space] is null, the person's own space, which
  /// nobody else writes.
  @override
  Future<bool> signedBy(
    String writer,
    List<int> message,
    Uint8List signature, {
    String? space,
  }) async {
    if (space == null) {
      return writer == me && _cipher.verify(message, signature);
    }
    for (final key in await _pins.signersOf(space, writer)) {
      if (_cipher.verify(message, signature, by: key)) {
        return true;
      }
    }
    return false;
  }
}
