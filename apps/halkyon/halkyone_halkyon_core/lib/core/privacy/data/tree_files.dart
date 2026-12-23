import 'dart:typed_data';

/// What moving a tree's files to another key needs of the person's files
/// (ADR 0019): `AssetRepository` does it.
abstract interface class TreeFiles() {
  /// The file of the asset row [id] as it was before sealing, with its name
  /// and media type; null where it can't be had now (not on this device and
  /// no connection, or locked).
  Future<({Uint8List bytes, String fileName, String mimeType})?> plainOf(
    String id,
  );

  /// The key the asset row [id] is sealed with; null for a readable one.
  Future<String?> keyIdOf(String id);

  /// Whether the asset row [id] is there: content may name one that isn't,
  /// which has nothing to move.
  Future<bool> exists(String id);

  /// Adds [bytes] as a file sealed with [keyId] (readable without), and
  /// returns its asset row's id: one of that key holding the same file, if
  /// there is one.
  Future<String> addWithKey(
    Uint8List bytes, {
    required String fileName,
    required String mimeType,
    required String? keyId,
  });

  /// Blanks and deletes the asset row [id], which nothing refers to any
  /// more.
  Future<void> delete(String id);
}
