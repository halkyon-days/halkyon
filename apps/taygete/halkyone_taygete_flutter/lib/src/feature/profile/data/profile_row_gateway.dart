import 'package:halkyone_app/halkyone_app.dart';

/// Where the person's profile is kept: their synced `profile` row. The
/// repository seals and opens; this only keeps.
abstract interface class ProfileRowGateway() {
  /// The envelope of the row [id]; null where there is none.
  Future<Envelope?> read(String id);

  /// Keeps [envelope] as the row [id], made where there is none.
  Future<void> write(String id, Envelope envelope);

  /// Fires when a sync brought changes from the person's other devices.
  Stream<void> get remoteChanges;
}
