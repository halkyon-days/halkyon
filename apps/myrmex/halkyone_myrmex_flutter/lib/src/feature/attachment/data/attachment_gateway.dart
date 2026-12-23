import 'package:halkyone_app/halkyone_app.dart';

/// An attachment's row as kept: its id, the hash of its sealed file, which
/// the server reads, and its envelope, sealed (ADR 0033, D5).
typedef AttachmentRow = ({String id, String sha256, Envelope envelope});

/// Where the person's attachment rows are kept. `AttachmentRepository`
/// seals and opens; this only keeps. Rows are never changed, only added and
/// deleted.
abstract interface class AttachmentGateway() {
  /// Every row.
  Future<List<AttachmentRow>> rows();

  Future<void> insert(AttachmentRow row);

  /// Deletes the rows [ids] together, each payload blanked first (ADR 0002,
  /// rule 2).
  Future<void> delete(Iterable<String> ids);

  /// Fires when a sync brought changes from the person's other devices.
  Stream<void> get remoteChanges;
}
