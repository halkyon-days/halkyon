/// A page of a PDF that content is tied to: a card made from it, a note
/// about it. The PDF is named by its row's id; pages count from 1.
typedef PdfPageRef = ({String pdfId, int page});

/// [ref] as content payloads store it: `{"pdf", "page"}`.
Map<String, Object?> pdfPageRefToJson(PdfPageRef ref) => {
  'pdf': ref.pdfId,
  'page': ref.page,
};

/// The page [json] names, as [pdfPageRefToJson] wrote it; null for null.
/// Throws a [FormatException] for anything else.
PdfPageRef? pdfPageRefFromJson(Object? json) => switch (json) {
  null => null,
  {'pdf': final String pdfId, 'page': final int page} when page > 0 => (
    pdfId: pdfId,
    page: page,
  ),
  _ => throw const FormatException('A malformed page of a PDF.'),
};
