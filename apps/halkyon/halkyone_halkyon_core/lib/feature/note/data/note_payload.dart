import 'dart:typed_data';

import 'package:halkyone_content/rich_text.dart';
import 'package:halkyone_halkyon_core/core/content/payload.dart';
import 'package:halkyone_halkyon_core/core/content/pdf_page_ref.dart';
import 'package:halkyone_halkyon_core/core/content/published_ref.dart';
import 'package:halkyone_halkyon_core/core/content/web_passage_ref.dart';
import 'package:halkyone_halkyon_core/feature/note/model/note_content.dart';

// A note revision's content as its synced row stores it (see
// core/content/payload). Schema 1: the title and the body. Schema 2 added the
// page of a PDF the note is about (`source`, see pdf_page_ref.dart), left out
// for a note of its own. Schema 3 added where a copy's note came from
// (`published`, see published_ref.dart), left out for a note of its own.
// Schema 4 added the passage of a web source the note is about (`web`, see
// web_passage_ref.dart; Halkyon's ADR 0047, D3), written only for a note
// tied to one, so that apps from before skip it; every other note is still
// written in 3.

/// The newest schema this app writes.
const noteSchemaVersion = 4;

/// The schema a note without a web passage is written in, which apps from
/// before web sources read.
const _withoutWebSchema = 3;

/// Encodes a note's content into a revision's payload.
ByteData encodeNotePayload(NoteContent content) => encodePayload(
  content.web == null ? _withoutWebSchema : noteSchemaVersion,
  {
    'title': content.title,
    'body': content.body.toJson(),
    if (content.source case final source?) 'source': pdfPageRefToJson(source),
    if (content.web case final web?) 'web': webPassageRefToJson(web),
    if (content.published case final published?)
      'published': publishedRefToJson(published),
  },
);

/// Decodes a note revision's payload.
///
/// Throws a [FormatException] for anything else, including content written
/// by a newer app version in a schema this one doesn't know.
NoteContent decodeNotePayload(ByteData payload) {
  final json = decodePayload(payload, newestSchema: noteSchemaVersion);
  if (json case {
    'title': final String title,
    'body': final Map<String, Object?> body,
  }) {
    return NoteContent(
      title: title,
      body: RichContent.fromJson(body),
      source: pdfPageRefFromJson(json['source']),
      web: webPassageRefFromJson(json['web']),
      published: publishedRefFromJson(json['published']),
    );
  }
  throw const FormatException('Not a note payload.');
}
