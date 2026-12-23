import 'dart:typed_data';

/// What kind of data key a row of `content_key` holds (ADR 0019).
enum ContentKeyKind() {
  /// A private studyset's: everything in its tree.
  studyset,

  /// The person's own: their tags and settings.
  personal,

  /// No key to write with: a signed record that a studyset was made
  /// readable (ADR 0019, the reading of 22 Oct).
  readable,
}

/// A data key as its row keeps it: sealed to the person's account. Only its
/// sealed ID is trusted, which says what the key is for (`ContentKeyId`);
/// its kind, studyset and time are the instance's to change.
typedef ContentKeyRow = ({
  String id,
  String dataKeyId,
  ContentKeyKind kind,
  String? studysetId,
  Uint8List sealedKey,
  DateTime createdAt,
});

/// The person's data keys (ADR 0019), synced in their space.
abstract interface class ContentKeyGateway() {
  /// Every key kept, of every kind; rows of a kind this app doesn't know are
  /// left out.
  Future<List<ContentKeyRow>> all();

  /// Keeps a new key.
  Future<void> insert({
    required String dataKeyId,
    required ContentKeyKind kind,
    required String? studysetId,
    required Uint8List sealedKey,
    required DateTime createdAt,
  });
}
