import 'dart:convert';
import 'dart:typed_data';

import 'package:halkyone_halkyon_core/core/content/payload.dart';
import 'package:halkyone_halkyon_core/feature/card/model/card_content.dart';
import 'package:halkyone_halkyon_core/feature/draft/model/draft.dart';
import 'package:halkyone_halkyon_core/feature/feedback/model/feedback.dart';

// A thread's and a reply's content as their synced rows store them (see
// core/content/payload). A thread's, schema 1: what it is about (`target`:
// {kind, item, version}), a report's `category` (as cards' reports name
// them), what its writer says (`body`), and a suggestion's `proposed`
// content (the item's payload JSON as the writer has it) with the `files`
// it names ([{assetId, sha256, mimeType, fileName}], with the
// `rootCid` and `fileKey` of one kept in the discussion); within a shared
// space (Halkyon's ADR 0044, D46), the `studyset` it is about, its target
// the item itself (version 0) or, proposing a new card or note (D48), the
// studyset or topic it goes into; a draft's (Halkyon's ADR 0065, D4), its
// `draft`: the pack, its files and summary. A reply's, schema 1: its `body`,
// and a draft's revision by its writer, the `draft` it is now (D8).

/// The schema this app writes.
const feedbackSchemaVersion = 1;

/// A thread's payload.
ByteData encodeThreadPayload({
  required FeedbackTarget target,
  required String body,
  ReportCategory? category,
  Map<String, Object?>? proposed,
  List<FeedbackFile> files = const [],
  String? studysetId,
  DraftRef? draft,
}) => encodePayload(feedbackSchemaVersion, {
  'studyset': ?studysetId,
  'target': {
    'kind': target.kind.name,
    'item': target.item,
    'version': target.version,
  },
  'body': body,
  'category': ?category?.name,
  'proposed': ?proposed,
  if (files.isNotEmpty)
    'files': [
      for (final file in files)
        {
          'assetId': file.assetId,
          'sha256': file.sha256,
          'mimeType': file.mimeType,
          'fileName': file.fileName,
          if (file.kept) ...{
            'rootCid': file.rootCid,
            'fileKey': file.fileKey,
          },
        },
    ],
  'draft': ?draft?.toJson(),
});

/// A reply's payload; a draft's revision with the [draft] it is now.
ByteData encodeMessagePayload(
  String body, {
  DraftRef? draft,
  List<String>? taken,
}) => encodePayload(feedbackSchemaVersion, {
  'body': body,
  'draft': ?draft?.toJson(),
  'taken': ?taken,
});

/// What a thread's [payload] (its JSON as written) says; throws a
/// [FormatException] for one this app can't read.
({
  FeedbackTarget target,
  String body,
  ReportCategory? category,
  Map<String, Object?>? proposed,
  List<FeedbackFile> files,
  String? studysetId,
  DraftRef? draft,
})
decodeThreadPayload(String payload) =>
    decodeThreadBytes(ByteData.sublistView(utf8.encode(payload)));

/// [decodeThreadPayload] on the payload's bytes, as a sealed one opens.
({
  FeedbackTarget target,
  String body,
  ReportCategory? category,
  Map<String, Object?>? proposed,
  List<FeedbackFile> files,
  String? studysetId,
  DraftRef? draft,
})
decodeThreadBytes(ByteData payload) {
  final json = decodePayload(payload, newestSchema: feedbackSchemaVersion);
  if (json case {
    'target': {
      'kind': final String kind,
      'item': final String item,
      'version': final int version,
    },
  }) {
    return (
      target: FeedbackTarget(
        kind:
            FeedbackTargetKind.values.asNameMap()[kind] ??
            (throw const FormatException('A target of a kind not known.')),
        item: item,
        version: version,
      ),
      body: switch (json['body']) {
        final String body => body,
        _ => '',
      },
      category: switch (json['category']) {
        final String name =>
          ReportCategory.values.asNameMap()[name] ?? ReportCategory.other,
        _ => null,
      },
      proposed: switch (json['proposed']) {
        final Map<String, Object?> proposed => proposed,
        _ => null,
      },
      files: [
        for (final file in json['files'] as List<Object?>? ?? const [])
          if (file case {
            'assetId': final String assetId,
            'sha256': final String sha256,
            'mimeType': final String mimeType,
          })
            FeedbackFile(
              assetId: assetId,
              sha256: sha256,
              mimeType: mimeType,
              fileName: switch (file['fileName']) {
                final String name => name,
                _ => '',
              },
              rootCid: switch (file['rootCid']) {
                final String cid => cid,
                _ => '',
              },
              fileKey: switch (file['fileKey']) {
                final String key => key,
                _ => '',
              },
            ),
      ],
      studysetId: switch (json['studyset']) {
        final String id => id,
        _ => null,
      },
      draft: DraftRef.fromJson(json['draft']),
    );
  }
  throw const FormatException('Not a feedback thread.');
}

/// What a reply's [payload] (its JSON as written) says.
String decodeMessagePayload(String payload) =>
    decodeMessageBytes(ByteData.sublistView(utf8.encode(payload)));

/// [decodeMessagePayload] on the payload's bytes, as a sealed one opens.
String decodeMessageBytes(ByteData payload) => decodeReplyBytes(payload).body;

/// What a reply's payload's bytes say: its body, a draft's revision, and
/// what accepting a draft took of it.
({String body, DraftRef? draft, List<String>? taken}) decodeReplyBytes(
  ByteData payload,
) => switch (decodePayload(payload, newestSchema: feedbackSchemaVersion)) {
  {'body': final String body} && final json => (
    body: body,
    draft: DraftRef.fromJson(json['draft']),
    taken: switch (json['taken']) {
      final List<Object?> taken when taken.every((item) => item is String) => [
        for (final item in taken) item! as String,
      ],
      _ => null,
    },
  ),
  _ => throw const FormatException('Not a feedback reply.'),
};
