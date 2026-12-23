import 'package:halkyone_core/halkyone_core.dart' show StoredDocument;

/// What seals a text kept in a browser and opens it again (ADR 0046, D14):
/// on the web the browser's own key, `WebCryptoSealer`.
abstract interface class TextSealer() {
  /// [text] sealed under [name], which must be given again to open it.
  Future<String> seal(String name, String text);

  /// What [sealed] holds; null where it doesn't open: sealed under another
  /// name or another key, altered, or no sealed text at all.
  Future<String?> open(String name, String sealed);

  /// Forgets the key: nothing sealed before opens again.
  Future<void> forget();
}

/// A [StoredDocument] kept sealed by [_sealer] under [_name], so that a
/// sealed text moved into another document doesn't open there.
class SealedDocument(
  final StoredDocument _document,
  final String _name,
  final TextSealer _sealer,
) implements StoredDocument {
  @override
  Future<String?> read() async => switch (await _document.read()) {
    final sealed? => await _sealer.open(_name, sealed),
    null => null,
  };

  @override
  Future<void> write(String text) async =>
      await _document.write(await _sealer.seal(_name, text));

  @override
  Future<void> delete() => _document.delete();
}
