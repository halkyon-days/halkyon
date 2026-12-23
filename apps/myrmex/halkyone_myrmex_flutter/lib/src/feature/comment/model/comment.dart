import 'dart:convert';

import 'package:equatable/equatable.dart';
import 'package:halkyone_editor/halkyone_editor.dart';

/// Who wrote a comment, by their account's ID, and their signature over
/// what they wrote (ADR 0052, D8; [CommentContent.signedPart]), in base64.
typedef CommentWriter = ({String person, String signature});

/// A comment on the task [taskId] (ADR 0033, D36): plain [text], with links
/// shown as such, [writtenAt], and [editedAt] once it was changed. Markdown
/// can come later without touching what is kept.
final class const CommentContent({
  required final String taskId,
  required final RichContent text,
  required final DateTime writtenAt,
  final DateTime? editedAt,

  /// The emoji it was reacted with, each once, oldest first.
  final List<String> reactions = const [],

  /// Who wrote it, signed (ADR 0052, D8): the row itself is signed by
  /// whoever wrote it last, someone reacting to it too. None in one
  /// written before comments were signed.
  final CommentWriter? writer,
}) with Equatable {
  /// What its [writer] signs: the task, the time and the text, apart from
  /// its reactions and its row (a copy under another ID keeps its
  /// signature); a version first. The text's keys are as it writes them:
  /// Serverpod's engine keeps a row's bytes.
  List<int> signedPart(String person) => utf8.encode(
    jsonEncode([
      'myrmex.comment',
      1,
      taskId,
      person,
      writtenAt.toUtc().toIso8601String(),
      text.toJson(),
    ]),
  );

  /// The same comment, written by [writer].
  CommentContent writtenAs(CommentWriter? writer) => CommentContent(
    taskId: taskId,
    text: text,
    writtenAt: writtenAt,
    editedAt: editedAt,
    reactions: reactions,
    writer: writer,
  );

  /// [emoji] added to its reactions, or taken off where it is among them.
  CommentContent reactedWith(String emoji) => CommentContent(
    taskId: taskId,
    text: text,
    writtenAt: writtenAt,
    editedAt: editedAt,
    reactions: reactions.contains(emoji)
        ? [
            for (final kept in reactions)
              if (kept != emoji) kept,
          ]
        : [...reactions, emoji],
    writer: writer,
  );

  /// Its text changed at [at], its reactions staying.
  CommentContent edited(RichContent changed, DateTime at) => CommentContent(
    taskId: taskId,
    text: changed,
    writtenAt: writtenAt,
    editedAt: at,
    reactions: reactions,
    writer: writer,
  );

  /// The same comment on the task [taskId] (copied with its task, ADR
  /// 0052, D17, D18).
  CommentContent on(String taskId) => CommentContent(
    taskId: taskId,
    text: text,
    writtenAt: writtenAt,
    editedAt: editedAt,
    reactions: reactions,
    writer: writer,
  );

  @override
  List<Object?> get props => [
    taskId,
    text,
    writtenAt,
    editedAt,
    reactions,
    writer,
  ];
}

/// A comment as kept: its [id], and [content] null where it doesn't open;
/// [writtenBy], the account of its writer where their signature holds
/// (ADR 0052, D8), the person in their own projects; none where it is
/// unknown.
final class const StoredComment(
  final String id,
  final CommentContent? content, {
  final String? writtenBy,
}) with Equatable {
  @override
  List<Object?> get props => [id, content, writtenBy];
}
