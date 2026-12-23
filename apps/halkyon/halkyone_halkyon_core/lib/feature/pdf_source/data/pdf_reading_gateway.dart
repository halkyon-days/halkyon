/// An entry of a PDF's reading log as the device's database stores it.
typedef PdfReadingRow = ({
  String id,
  String pdfSourceId,
  DateTime readAt,
  String kind,
  int page,
});

/// The boundary to the person's reading log of PDFs: an append-only log of
/// their own (Halkyon's ADR 0044, D26), apart from the PDFs, which are a
/// studyset's content and live in its space (ADR 0071, A34). Tests replace it
/// with a fake.
abstract interface class PdfReadingGateway() {
  /// The reading log of the PDFs [pdfIds], unordered; of every PDF without.
  Future<List<PdfReadingRow>> readings({Set<String>? pdfIds});

  /// Appends an entry to the reading log of [pdfSourceId].
  Future<void> insertReading({
    required String pdfSourceId,
    required DateTime readAt,
    required String kind,
    required int page,
  });

  /// Deletes the fresh starts of the PDFs [pdfIds] written at [at], as an
  /// undo of them.
  Future<void> deleteResets(Set<String> pdfIds, DateTime at);

  /// Deletes the whole reading log of the PDFs [pdfIds], as they are deleted:
  /// no content, but personal data that would otherwise stay.
  Future<void> deleteReadingsOf(Set<String> pdfIds);

  /// Fires when a sync brought changes from the person's other devices.
  Stream<void> get remoteChanges;
}
