import 'dart:typed_data';

/// What a writer signs of what they write, apart from the record it is kept
/// in, which whoever rewrites it after them writes (a comment others react
/// to, or move with its task: Myrmex's ADR 0052, D8; ADR 0071, A53): signed
/// by the person as [me], and checked against the writer a message names.
abstract interface class WriterSignatures() {
  /// The person, as the space's members name them.
  String get me;

  /// [message] signed by the person, who is its writer.
  ({String writer, Uint8List signature}) sign(List<int> message);

  /// Whether [writer] signed [message] with [signature], in the shared
  /// [space] where it is in one, else in the person's own.
  Future<bool> signedBy(
    String writer,
    List<int> message,
    Uint8List signature, {
    String? space,
  });
}
