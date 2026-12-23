import 'dart:typed_data';

/// A PDF's row as the device's database stores it.
typedef PdfSourceRow = ({
  String id,
  String studysetId,
  String position,
  ByteData payload,
});

/// The boundary to the PDFs in this person's local, synced database, a
/// studyset's content; their reading log is the person's own, behind a
/// gateway of its own (`PdfReadingGateway`, ADR 0071, A34). Tests replace it
/// with a fake.
abstract interface class PdfSourceGateway() {
  /// The PDFs of the studyset [studysetId], unordered; every PDF without.
  Future<List<PdfSourceRow>> sources({String? studysetId});

  /// The PDF [id]; null if there is none.
  Future<PdfSourceRow?> byId(String id);

  /// Stores a new PDF, as [id] where given (an archive's, decided 5 Dec
  /// 2026), else with a new one; returns its id.
  Future<String> insert({
    String? id,
    required String studysetId,
    required String position,
    required ByteData payload,
  });

  /// Moves the PDF [id] to [position]; the only column that changes.
  Future<void> updatePosition(String id, String position);

  /// Replaces the PDF [id]'s payload; the only column that changes.
  Future<void> updatePayload(String id, ByteData payload);

  /// Deletes the PDF [id]; its reading log goes through its own gateway.
  Future<void> delete(String id);

  /// Fires when a sync brought changes from the person's other devices.
  Stream<void> get remoteChanges;
}
