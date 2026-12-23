import 'dart:typed_data';

import 'package:halkyone_myrmex_flutter/src/core/sealed/json_payload.dart';
import 'package:halkyone_myrmex_flutter/src/feature/attachment/model/attachment.dart';

/// The schema of an attachment's payload this app writes and reads.
const attachmentSchemaVersion = 1;

/// [content] as its row's payload, before sealing.
ByteData encodeAttachment(AttachmentContent content) =>
    encodeJson(attachmentSchemaVersion, {
      'taskId': content.taskId,
      'commentId': ?content.commentId,
      'name': content.name,
      'mimeType': content.mimeType,
      'byteSize': content.byteSize,
      'sha256': content.sha256,
      'addedAt': content.addedAt.toUtc().toIso8601String(),
    });

/// The attachment [payload] holds, opened; null for one it can't read.
AttachmentContent? decodeAttachment(ByteData payload) => decodeJson(
  payload,
  version: attachmentSchemaVersion,
  name: 'Attachment',
  read: (json) => AttachmentContent(
    taskId: json['taskId']! as String,
    commentId: json['commentId'] as String?,
    name: json['name']! as String,
    mimeType: json['mimeType']! as String,
    byteSize: json['byteSize']! as int,
    sha256: json['sha256']! as String,
    addedAt: DateTime.parse(json['addedAt']! as String),
  ),
);
