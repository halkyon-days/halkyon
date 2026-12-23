import 'package:halkyone_myrmex_flutter/src/core/privacy/myrmex_keys.dart';
import 'package:halkyone_myrmex_flutter/src/core/sealed/sealed_row_gateway.dart';
import 'package:halkyone_myrmex_flutter/src/feature/own/data/own_setting_gateway.dart';
import 'package:halkyone_myrmex_flutter/src/feature/own/data/sealed_own_setting_gateway.dart';
import 'package:halkyone_myrmex_flutter/src/feature/own/model/own_setting.dart';

export 'package:halkyone_myrmex_flutter/src/feature/own/data/own_setting_gateway.dart'
    show OwnSettings;

/// What the person keeps of shared projects and tasks for themselves (ADR
/// 0052, D5), kept by their [OwnSettingGateway]: sealed rows on Serverpod's
/// engine.
class OwnSettingRepository(final OwnSettingGateway _gateway) {
  /// Them in sealed rows on Serverpod's engine ([SealedOwnSettingGateway]).
  factory sealed(SealedRowGateway rows, MyrmexKeys keys) =>
      OwnSettingRepository(SealedOwnSettingGateway(rows, keys));

  /// Fires when they changed, here or on the person's other devices.
  Stream<void> get changes => _gateway.changes;

  /// Every one the person keeps; one that doesn't open here, or opens under
  /// another row than its own, left out.
  Future<OwnSettings> all() => _gateway.all();

  /// Keeps [setting], in place of what was kept for its project or task;
  /// throws [KeysMissing] where this device can't seal on Serverpod's engine.
  Future<void> put(OwnSetting setting) => putAll([setting]);

  /// Keeps each of [settings] as [put] does, those kept already replaced
  /// together.
  Future<void> putAll(Iterable<OwnSetting> settings) =>
      _gateway.putAll(settings);

  /// Forgets what the person kept of the projects [projectIds] and the
  /// tasks [taskIds], which are gone.
  Future<void> forget({
    Iterable<String> projectIds = const [],
    Iterable<String> taskIds = const [],
  }) => _gateway.forget(projectIds: projectIds, taskIds: taskIds);

  /// Closes what it holds open.
  Future<void> dispose() => _gateway.dispose();
}
