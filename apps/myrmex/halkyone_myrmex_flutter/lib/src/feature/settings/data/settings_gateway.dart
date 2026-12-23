import 'package:halkyone_myrmex_flutter/src/feature/settings/model/myrmex_settings.dart';

/// Where the person's settings of Myrmex's are kept (ADR 0033, D17): a
/// sealed row synced with Serverpod's engine (`SealedSettingsGateway`). One for the person,
/// made the first time anything is set.
abstract interface class SettingsGateway() {
  /// The settings as kept; as at first where none are, or they don't open here.
  Future<MyrmexSettings> read();

  /// Keeps [settings].
  Future<void> write(MyrmexSettings settings);

  /// Fires when the settings changed, here or on another device.
  Stream<void> get changes;

  /// Closes what it holds open.
  Future<void> dispose();
}
