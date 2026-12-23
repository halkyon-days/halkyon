import 'dart:typed_data';

import 'package:halkyone_myrmex_flutter/src/core/note/note.dart';
import 'package:halkyone_myrmex_flutter/src/core/sealed/json_payload.dart';
import 'package:halkyone_myrmex_flutter/src/feature/comment/model/comment.dart';

/// The schema of a comment's payload this app writes and reads.
const commentSchemaVersion = 1;

/// [content] as its row's payload, before sealing.
ByteData encodeComment(CommentContent content) =>
    encodeJson(commentSchemaVersion, {
      'taskId': content.taskId,
      'text': content.text.toJson(),
      'writtenAt': content.writtenAt.toUtc().toIso8601String(),
      'editedAt': ?content.editedAt?.toUtc().toIso8601String(),
      if (content.reactions.isNotEmpty) 'reactions': content.reactions,
      if (content.writer case (:final person, :final signature))
        'writer': {'person': person, 'signature': signature},
    });

/// The comment [payload] holds, opened; null for one it can't read.
CommentContent? decodeComment(ByteData payload) => decodeJson(
  payload,
  version: commentSchemaVersion,
  name: 'Comment',
  read: (json) => CommentContent(
    taskId: json['taskId']! as String,
    text: readNote(json['text'])!,
    writtenAt: DateTime.parse(json['writtenAt']! as String),
    editedAt: switch (json['editedAt']) {
      final String at => DateTime.parse(at),
      _ => null,
    },
    reactions: [
      for (final emoji in json['reactions'] as List<Object?>? ?? const [])
        if (emoji is String) emoji,
    ],
    writer: switch (json['writer']) {
      {'person': final String person, 'signature': final String signature} => (
        person: person,
        signature: signature,
      ),
      _ => null,
    },
  ),
);
