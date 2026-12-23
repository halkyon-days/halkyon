import 'dart:typed_data';

/// A `content_key` row (ADR 0038, D7; Taygete's ADR 0030, D15): the key's ID
/// as the row says it, which is never trusted, and the key sealed to the account.
typedef ContentKeyRow = ({String dataKeyId, Uint8List sealedKey});

/// Where the person's data keys are kept: their synced `content_key` rows.
abstract interface class ContentKeyGateway() {
  /// Every key row of the person's.
  Future<List<ContentKeyRow>> all();

  /// Keeps a new key.
  Future<void> insert({
    required String dataKeyId,
    required Uint8List sealedKey,
  });
}
