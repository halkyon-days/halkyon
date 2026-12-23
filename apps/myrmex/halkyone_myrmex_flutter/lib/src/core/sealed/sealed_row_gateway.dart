import 'package:halkyone_app/halkyone_app.dart';

/// A synced row as kept: its id and its envelope, sealed (ADR 0033, D5).
typedef SealedRow = ({String id, Envelope envelope});

/// Where the rows of one of Todo's synced tables are kept (`project`,
/// `section`, `task`, `label`, D6), all alike: a sealed payload each.
/// `SealedRows` seals and opens; this only keeps.
abstract interface class SealedRowGateway() {
  /// Every row of the table.
  Future<List<SealedRow>> rows();

  Future<void> insert(SealedRow row);

  /// Replaces the row [id]'s envelope (an edit); nothing for one gone.
  Future<void> update(String id, Envelope envelope);

  /// Deletes the rows [ids] together, each payload blanked first (ADR 0002,
  /// rule 2).
  Future<void> delete(Iterable<String> ids);

  /// Fires when a sync brought changes from the person's other devices.
  Stream<void> get remoteChanges;
}
