import 'dart:typed_data';

/// A file an export brings along, at its path relative to the document.
///
/// Apart from the Markdown export, as the web app's worker zips an export's
/// files and must reach nothing of Flutter's (Halkyon's ADR 0046, D17).
typedef ExportFile = ({String path, Uint8List bytes});
