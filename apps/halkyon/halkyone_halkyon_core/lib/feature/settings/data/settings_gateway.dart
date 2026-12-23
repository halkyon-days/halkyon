import 'dart:typed_data';

/// A row of a person's settings as the device's database stores it.
typedef SettingsRow = ({String id, ByteData payload});

/// The boundary to the person's settings in their local, synced database:
/// meant as one row, two after devices made one each offline. Tests replace
/// it with a fake.
abstract interface class SettingsGateway() {
  /// The rows on this device, unordered.
  Future<List<SettingsRow>> rows();

  /// Stores a new row and returns its id, a UUID v7 made on the device.
  Future<String> insert(ByteData payload);

  /// Replaces a row's payload.
  Future<void> updatePayload(String id, ByteData payload);

  /// Deletes a row.
  Future<void> delete(String id);

  /// Whether what it writes now is sealed with the person's key, so the
  /// instance can't read it: on a device holding the account's keys.
  Future<bool> seals();

  /// Fires when a sync brought changes from the person's other devices.
  Stream<void> get remoteChanges;
}
