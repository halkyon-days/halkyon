import 'dart:typed_data';

/// The kinds of item a file can be added to without naming its studyset.
enum ItemKind() {
  card,
  note,
  step,
}

/// How the files of a private studyset are sealed (ADR 0019, D5): with its
/// tree's key, for the asset row they belong to, so a file moved to another
/// row never opens. `Privacy` does it; tests fake it.
abstract interface class AssetSealing() {
  /// The key [studysetId]'s tree is encrypted with; null while readable.
  Future<String?> keyOfStudyset(String studysetId);

  /// [keyOfStudyset] for a file about to be added there; throws where this
  /// device may write nothing (it lacks the keys of an account that has
  /// them, the final reading of 22 Oct).
  Future<String?> keyToWriteIn(String studysetId);

  /// The key of the tree the item [id] of [kind] is in; null while
  /// readable, or for an item that isn't there.
  Future<String?> keyOfItem(ItemKind kind, String id);

  /// [plain] sealed with the key [keyId] for the asset row [assetId], as it
  /// is stored and uploaded. Throws a [StateError] for a key not open here.
  Uint8List sealFile(
    Uint8List plain, {
    required String keyId,
    required String assetId,
  });

  /// What [sealed] holds, for the asset row [assetId]; null where it
  /// doesn't open here (its key isn't open, it was changed, or it belongs
  /// to another row).
  Uint8List? openFile(Uint8List sealed, {required String assetId});
}
