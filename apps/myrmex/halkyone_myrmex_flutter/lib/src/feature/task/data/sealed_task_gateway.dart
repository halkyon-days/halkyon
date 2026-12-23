import 'package:halkyone_myrmex_flutter/src/core/privacy/myrmex_keys.dart';
import 'package:halkyone_myrmex_flutter/src/core/sealed/row_spaces.dart';
import 'package:halkyone_myrmex_flutter/src/core/sealed/sealed_row_gateway.dart';
import 'package:halkyone_myrmex_flutter/src/core/sealed/sealed_rows.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/data/task_gateway.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/data/task_payload.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/model/task.dart';

/// The person's tasks on Serverpod's sync engine (ADR 0033, D6), each sealed
/// with their key for its row (D5, [SealedRows]); one of a shared project in
/// its space, with its key (ADR 0052, D15). A row never changes its space
/// (Halkyon's ADR 0044, D14), so a task moved across spaces is copied by the
/// repository (D18).
class SealedTaskGateway(
  final SealedRowGateway _gateway,
  final MyrmexKeys _keys, {

  /// Which shared space each row is in; none: none is shared.
  final RowSpaces? spaces,
}) implements TaskGateway {
  late final _rows = SealedRows<TaskContent>(
    _gateway,
    _keys,
    table: 'task',
    encode: encodeTask,
    decode: decodeTask,
    spaces: spaces,
  );

  @override
  Stream<void> get changes => _rows.changes;

  @override
  Future<List<KeptTask>> all() => _rows.all();

  /// Throws [KeysMissing] where this device can't seal, and
  /// [SpaceKeyMissing] where [space] has no key open here.
  @override
  Future<String> insert(TaskContent content, {String? id, String? space}) =>
      _rows.insert(content, id: id, space: space);

  /// Throws [KeysMissing] where this device can't seal, with none written.
  @override
  Future<void> updateAll(Map<String, TaskContent> contents) =>
      _rows.updateAll(contents);

  @override
  Future<void> delete(Iterable<String> ids) => _rows.delete(ids);

  @override
  Future<void> dispose() => _rows.dispose();
}
