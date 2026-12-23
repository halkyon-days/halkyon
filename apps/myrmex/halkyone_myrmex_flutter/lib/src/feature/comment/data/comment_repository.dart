import 'dart:convert';
import 'dart:typed_data';

import 'package:halkyone_app/halkyone_app.dart' show WriterSignatures;
import 'package:halkyone_myrmex_flutter/src/core/privacy/myrmex_keys.dart';
import 'package:halkyone_myrmex_flutter/src/core/sealed/row_spaces.dart';
import 'package:halkyone_myrmex_flutter/src/core/sealed/same_time_id.dart';
import 'package:halkyone_myrmex_flutter/src/core/sealed/sealed_row_gateway.dart';
import 'package:halkyone_myrmex_flutter/src/feature/comment/data/comment_gateway.dart';
import 'package:halkyone_myrmex_flutter/src/feature/comment/data/sealed_comment_gateway.dart';
import 'package:halkyone_myrmex_flutter/src/feature/comment/model/comment.dart';

/// The person's comments on their tasks (ADR 0033, D36), kept by their
/// [CommentGateway]: sealed rows on Serverpod's engine, each in its task's
/// space.
class CommentRepository(
  final CommentGateway _rows, {

  /// Which shared space each row is in; none: none is shared.
  final RowSpaces? spaces,

  /// What goes with comments deleted: the files attached to them.
  final Future<void> Function(Set<String> commentIds)? _onDeleted,

  /// What signs the person's comments and checks others' (ADR 0052, D8);
  /// none: nothing is signed, and nobody is known to have written any.
  final WriterSignatures? signatures,
}) {
  /// The comments in sealed rows on Serverpod's engine
  /// ([SealedCommentGateway]).
  factory sealed(
    SealedRowGateway rows,
    MyrmexKeys keys, {
    RowSpaces? spaces,
    Future<void> Function(Set<String> commentIds)? onDeleted,
    WriterSignatures? signatures,
  }) => CommentRepository(
    SealedCommentGateway(rows, keys, spaces: spaces),
    spaces: spaces,
    onDeleted: onDeleted,
    signatures: signatures,
  );

  /// Fires when the comments changed, here or on another device.
  Stream<void> get changes => _rows.changes;

  /// Every comment, oldest first, each with who wrote it, where known.
  Future<List<StoredComment>> all() async => [
    for (final (:id, :content) in await _rows.all())
      StoredComment(
        id,
        content,
        writtenBy: content == null ? null : await _writerOf(id, content),
      ),
  ];

  /// Keeps a new comment, under [id] where given (an import's), signed by
  /// the person where it names no other writer, and returns its ID; throws
  /// [KeysMissing] where this device can't seal.
  Future<String> add(CommentContent content, {String? id}) async =>
      await _rows.insert(
        _signed(content),
        id: id,
        space: await spaces?.of('task', content.taskId),
      );

  /// Keeps [content] for the comment [id]: signed anew where the person
  /// wrote it, as it was where another did (their reaction to it).
  Future<void> update(String id, CommentContent content) =>
      _rows.update(id, _signed(content));

  /// [content] signed by the person, where it names no writer or them.
  CommentContent _signed(CommentContent content) {
    final signatures = this.signatures;
    if (signatures == null ||
        (content.writer != null && content.writer!.person != signatures.me)) {
      return content;
    }
    final (:writer, :signature) = signatures.sign(
      content.signedPart(signatures.me),
    );
    return content.writtenAs((
      person: writer,
      signature: base64Encode(signature),
    ));
  }

  /// Who wrote the comment [id]: its writer where their signature holds in
  /// its space, the person in their own space, where nobody else writes,
  /// what they wrote before comments were signed too.
  Future<String?> _writerOf(String id, CommentContent content) async {
    final signatures = this.signatures;
    if (signatures == null) {
      return null;
    }
    final space = await spaces?.of('task_comment', id);
    final writer = content.writer;
    if (writer == null) {
      return space == null ? signatures.me : null;
    }
    final Uint8List signature;
    try {
      signature = base64Decode(writer.signature);
    } on FormatException {
      return null;
    }
    return await signatures.signedBy(
          writer.person,
          content.signedPart(writer.person),
          signature,
          space: space,
        )
        ? writer.person
        : null;
  }

  /// Deletes the comments [ids], with what goes with them.
  Future<void> delete(Iterable<String> ids) async {
    final gone = ids.toSet();
    await _rows.delete(gone);
    await _onDeleted?.call(gone);
  }

  /// Copies the comments on each task [taskIds] names onto its copy (a
  /// task moved across spaces, ADR 0052, D18), each under a new ID at the
  /// time of its own, in the copy's space; returns the copies' IDs by the
  /// comments'. The comments themselves go with their task.
  Future<Map<String, String>> copyOnto(Map<String, String> taskIds) async {
    final copies = <String, String>{};
    for (final StoredComment(:id, :content) in await all()) {
      if ((content, taskIds[content?.taskId]) case (
        final content?,
        final task?,
      )) {
        copies[id] = await add(
          content.on(task),
          id: sameTimeId(id),
        );
      }
    }
    return copies;
  }

  /// Deletes the comments on the tasks [taskIds], which are gone.
  Future<void> deleteOn(Set<String> taskIds) async {
    final comments = await all();
    await delete([
      for (final comment in comments)
        if (taskIds.contains(comment.content?.taskId)) comment.id,
    ]);
  }

  /// Closes what it holds open.
  Future<void> dispose() => _rows.dispose();
}
