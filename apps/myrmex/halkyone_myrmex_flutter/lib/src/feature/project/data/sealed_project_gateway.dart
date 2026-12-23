import 'package:halkyone_myrmex_flutter/src/core/privacy/myrmex_keys.dart';
import 'package:halkyone_myrmex_flutter/src/core/sealed/row_spaces.dart';
import 'package:halkyone_myrmex_flutter/src/core/sealed/sealed_row_gateway.dart';
import 'package:halkyone_myrmex_flutter/src/core/sealed/sealed_rows.dart';
import 'package:halkyone_myrmex_flutter/src/feature/project/data/project_gateway.dart';
import 'package:halkyone_myrmex_flutter/src/feature/project/data/project_payload.dart';
import 'package:halkyone_myrmex_flutter/src/feature/project/model/project.dart';

/// The person's projects on Serverpod's sync engine (ADR 0033, D6), each
/// sealed with their key for its row (D5, [SealedRows]), one in a shared space
/// with that space's key (ADR 0052, D15). The Inbox is the row under an ID
/// keyed by the account ([MyrmexKeys.rowId], Taygete's ADR 0030, D57): every
/// device of the person's makes the same one, and the instance can tell
/// neither which row it is nor whose.
class SealedProjectGateway(
  final SealedRowGateway _gateway,
  final MyrmexKeys _keys, {

  /// Which shared space each project is in; none: none is shared.
  final RowSpaces? spaces,
}) implements ProjectGateway {
  late final _rows = SealedRows<ProjectContent>(
    _gateway,
    _keys,
    table: 'project',
    encode: encodeProject,
    decode: decodeProject,
    spaces: spaces,
  );

  @override
  Stream<void> get changes => _rows.changes;

  /// Throws [KeysMissing] without the account's keys.
  @override
  String get inboxId => _keys.rowId('todo/project/inbox');

  @override
  bool get knowsInbox => _keys.unlocked;

  @override
  Future<void> refresh() => _keys.refresh();

  @override
  Future<List<KeptProject>> all() => _rows.all();

  @override
  Future<bool> has(String id) => _rows.has(id);

  /// Throws [KeysMissing] where this device can't seal, and
  /// [SpaceKeyMissing] where [space] has no key open here.
  @override
  Future<String> insert(ProjectContent content, {String? id, String? space}) =>
      _rows.insert(content, id: id, space: space);

  @override
  Future<void> update(String id, ProjectContent content) =>
      _rows.update(id, content);

  @override
  Future<void> delete(Iterable<String> ids) => _rows.delete(ids);

  @override
  Future<void> dispose() => _rows.dispose();
}
