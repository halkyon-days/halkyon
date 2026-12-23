import 'package:halkyone_myrmex_flutter/src/core/privacy/myrmex_keys.dart';
import 'package:halkyone_myrmex_flutter/src/core/sealed/sealed_row_gateway.dart';
import 'package:halkyone_myrmex_flutter/src/core/sealed/sealed_rows.dart';
import 'package:halkyone_myrmex_flutter/src/feature/own/data/own_payload.dart';
import 'package:halkyone_myrmex_flutter/src/feature/own/data/own_setting_gateway.dart';
import 'package:halkyone_myrmex_flutter/src/feature/own/model/own_setting.dart';

/// What the person keeps of shared projects and tasks for themselves on
/// Serverpod's sync engine (ADR 0052, D5), each in a row of their own space,
/// sealed with their key for its row ([SealedRows]).
///
/// A project's or a task's row is under an ID keyed by the account
/// ([MyrmexKeys.rowId], as the Inbox's): every device of the person's finds
/// it without reading the others, two writing it offline write one row, and
/// the instance can tell neither which project or task it is of nor whose.
class SealedOwnSettingGateway(
  final SealedRowGateway _gateway,
  final MyrmexKeys _keys,
) implements OwnSettingGateway {
  late final _rows = SealedRows<OwnSetting>(
    _gateway,
    _keys,
    table: 'own_setting',
    encode: encodeOwnSetting,
    decode: decodeOwnSetting,
  );

  @override
  Stream<void> get changes => _rows.changes;

  @override
  Future<OwnSettings> all() async {
    final projects = <String, ProjectOwn>{};
    final tasks = <String, TaskOwn>{};
    final unlocked = _keys.unlocked;
    for (final (:id, :content) in await _rows.all()) {
      if (content == null || !unlocked || id != _idOf(content)) {
        continue;
      }
      switch (content) {
        case ProjectOwn():
          projects[content.projectId] = content;
        case TaskOwn():
          tasks[content.taskId] = content;
      }
    }
    return (projects: projects, tasks: tasks);
  }

  /// Throws [KeysMissing] where this device can't seal.
  @override
  Future<void> putAll(Iterable<OwnSetting> settings) async {
    final changed = <String, OwnSetting>{};
    for (final setting in settings) {
      final id = _idOf(setting);
      if (await _rows.has(id)) {
        changed[id] = setting;
      } else {
        await _rows.insert(setting, id: id);
      }
    }
    if (changed.isNotEmpty) {
      await _rows.updateAll(changed);
    }
  }

  @override
  Future<void> forget({
    Iterable<String> projectIds = const [],
    Iterable<String> taskIds = const [],
  }) async {
    if (!_keys.unlocked) {
      return;
    }
    final ids = [
      for (final id in projectIds) _keys.rowId('todo/own/project/$id'),
      for (final id in taskIds) _keys.rowId('todo/own/task/$id'),
    ];
    final kept = [
      for (final id in ids)
        if (await _rows.has(id)) id,
    ];
    if (kept.isNotEmpty) {
      await _rows.delete(kept);
    }
  }

  @override
  Future<void> dispose() => _rows.dispose();

  /// The row [setting] is kept under.
  String _idOf(OwnSetting setting) => _keys.rowId(switch (setting) {
    ProjectOwn() => 'todo/own/project/${setting.projectId}',
    TaskOwn() => 'todo/own/task/${setting.taskId}',
  });
}
