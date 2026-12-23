import 'package:halkyone_halkyon_core/feature/jellyfin/model/jellyfin.dart';
import 'package:halkyone_halkyon_core/feature/pdf_source/model/pdf_source.dart';

/// The kind of file [book] is, where Halkyon can open it (Halkyon's ADR
/// 0048, D3): a PDF or Markdown; null for any other format (EPUB, CBZ, …),
/// listed but not opened.
FileKind? bookKindOf(JellyfinItem book) => switch (book.format) {
  'pdf' => FileKind.pdf,
  'md' || 'markdown' => FileKind.markdown,
  _ => null,
};

/// The name [book]'s file is imported under: its name with its format, so
/// the import knows its kind and titles it by its name.
String bookFileNameOf(JellyfinItem book) => '${book.name}.${book.format}';
