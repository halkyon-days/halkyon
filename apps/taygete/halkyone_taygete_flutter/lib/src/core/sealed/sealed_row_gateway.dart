import 'package:halkyone_app/halkyone_app.dart';

/// A synced row as kept: its id and its envelope, sealed (ADR 0030, D7).
typedef SealedRow = ({String id, Envelope envelope});

/// Where the rows of one of Taygete's synced tables of the person's own are
/// kept on Serverpod's engine (`plan`, `strength_plan`, `route`,
/// `training_place`, `body_weight`), all alike: a sealed payload each.
/// `SealedRows` seals and opens; this only keeps.
abstract interface class SealedRowGateway() {
  /// Every row of the table.
  Future<List<SealedRow>> rows();

  Future<void> insert(SealedRow row);

  /// Replaces the row [id]'s envelope (an edit); nothing for one gone.
  Future<void> update(String id, Envelope envelope);

  /// Deletes the row [id], its payload blanked first (ADR 0002, rule 2): the
  /// sync engine keeps deleted rows as they last were.
  Future<void> delete(String id);

  /// Fires when a sync brought changes from the person's other devices.
  Stream<void> get remoteChanges;
}
