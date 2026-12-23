import 'dart:typed_data';

/// An asset row as stored: the file's id, SHA-256 (lowercase hex), media type
/// and size, and its payload, opened. A file of a private studyset (ADR
/// 0019) is sealed with its tree's key, `keyId`; the row's hash and size are
/// then the sealed file's, and `locked` where that key doesn't open here
/// (its payload then blank).
typedef AssetRow = ({
  String id,
  String sha256,
  String mimeType,
  int byteSize,
  ByteData payload,
  String? keyId,
  bool locked,
});

/// The person's asset rows, one per file of their content (ADR 0004,
/// rule 5); the files themselves are on the server and in the
/// device's cache.
abstract interface class AssetGateway() {
  /// The row [id]; null if there is none.
  Future<AssetRow?> byId(String id);

  /// A row of the file with [sha256]; null if there is none. With
  /// [studysetId], one where that studyset's files are kept: a gateway
  /// keeping each studyset's files in its own space looks there alone, as a
  /// file there is what the studyset's members can read; others, whose rows
  /// go by their key, anywhere.
  Future<AssetRow?> bySha256(String sha256, {String? studysetId});

  /// Every row, sealed or readable.
  Future<List<AssetRow>> all();

  /// An id for a new row, made before it is stored, as a sealed file is
  /// sealed for its row.
  String newId();

  /// Stores a new row [id], its payload sealed with [keyId] (readable
  /// without), and returns its id. [studysetId] is the studyset the file is
  /// added in, where known: a gateway keeping each studyset's files in its
  /// own space puts the row there.
  Future<String> insert({
    required String id,
    required String sha256,
    required String mimeType,
    required int byteSize,
    required ByteData payload,
    String? keyId,
    String? studysetId,
  });

  /// Blanks the row [id]'s payload, then deletes the row: its file goes from
  /// the server once nothing refers to it any more.
  Future<void> delete(String id);
}
