import 'package:halkyone_myrmex_flutter/src/core/privacy/myrmex_keys.dart';
import 'package:halkyone_myrmex_flutter/src/core/sealed/row_spaces.dart';
import 'package:halkyone_myrmex_flutter/src/core/sealed/sealed_row_gateway.dart';
import 'package:halkyone_myrmex_flutter/src/core/sealed/sealed_rows.dart';
import 'package:halkyone_myrmex_flutter/src/feature/comment/data/comment_gateway.dart';
import 'package:halkyone_myrmex_flutter/src/feature/comment/data/comment_payload.dart';
import 'package:halkyone_myrmex_flutter/src/feature/comment/model/comment.dart';

/// The comments on the person's tasks on Serverpod's sync engine (ADR 0033,
/// D36), each sealed with their key for its row (D5, [SealedRows]); which task
/// one belongs to is sealed with it; one on a task of a shared project in its
/// space, with its key (ADR 0052, D15).
class SealedCommentGateway(
  final SealedRowGateway _gateway,
  final MyrmexKeys _keys, {

  /// Which shared space each row is in; none: none is shared.
  final RowSpaces? spaces,
}) implements CommentGateway {
  late final _rows = SealedRows<CommentContent>(
    _gateway,
    _keys,
    table: 'task_comment',
    encode: encodeComment,
    decode: decodeComment,
    spaces: spaces,
  );

  @override
  Stream<void> get changes => _rows.changes;

  @override
  Future<List<KeptComment>> all() => _rows.all();

  /// Throws [KeysMissing] where this device can't seal.
  @override
  Future<String> insert(CommentContent content, {String? id, String? space}) =>
      _rows.insert(content, id: id, space: space);

  @override
  Future<void> update(String id, CommentContent content) =>
      _rows.update(id, content);

  @override
  Future<void> delete(Iterable<String> ids) => _rows.delete(ids);

  @override
  Future<void> dispose() => _rows.dispose();
}
