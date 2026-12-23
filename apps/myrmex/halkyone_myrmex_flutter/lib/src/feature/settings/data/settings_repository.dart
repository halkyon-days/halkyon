import 'package:halkyone_myrmex_flutter/src/core/privacy/myrmex_keys.dart';
import 'package:halkyone_myrmex_flutter/src/core/sealed/sealed_row_gateway.dart';
import 'package:halkyone_myrmex_flutter/src/feature/settings/data/sealed_settings_gateway.dart';
import 'package:halkyone_myrmex_flutter/src/feature/settings/data/settings_gateway.dart';
import 'package:halkyone_myrmex_flutter/src/feature/settings/model/myrmex_settings.dart';

/// The person's settings of Myrmex's (ADR 0033, D17), kept by their
/// [SettingsGateway]: a sealed row on Serverpod's engine. None kept, or one that doesn't open here,
/// reads as at first.
class SettingsRepository(final SettingsGateway _gateway) {
  /// The settings in a sealed row on Serverpod's engine
  /// ([SealedSettingsGateway]).
  factory sealed(SealedRowGateway rows, MyrmexKeys keys) =>
      SettingsRepository(SealedSettingsGateway(rows, keys));

  /// Fires when the settings changed, here or on another device.
  Stream<void> get changes => _gateway.changes;

  /// The settings as kept, or as at first.
  Future<MyrmexSettings> read() => _gateway.read();

  /// Keeps [settings]; throws [KeysMissing] where this device can't seal on
  /// Serverpod's engine.
  Future<void> write(MyrmexSettings settings) => _gateway.write(settings);

  /// Closes what it holds open.
  Future<void> dispose() => _gateway.dispose();
}
