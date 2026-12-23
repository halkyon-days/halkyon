import 'dart:typed_data';

import 'package:halkyone_halkyon_core/core/content/payload.dart';
import 'package:halkyone_halkyon_core/core/content/published_ref.dart';
import 'package:halkyone_halkyon_core/core/content/web_passage_ref.dart';
import 'package:halkyone_halkyon_core/feature/pdf_source/model/pdf_source.dart';

// A PDF's content as its synced row stores it (see core/content/payload).
// Schema 1: the title, the file's name, the asset row of its file, the page
// count once known, and a reading deadline ({"targetPage", "due", "start"},
// days as YYYY-MM-DD; left out when none). Schema 2 added where a copy's PDF
// came from (`published`, see published_ref.dart), left out for a PDF of its
// own. Schema 3 added the file's kind (`kind`: `markdown`; decided 10 Nov
// 2026), written only for a file other than a PDF, so that apps from before
// skip it rather than open it as one; a PDF is still written in schema 2.
// Schema 4 added the web source (`kind`: `web`; Halkyon's ADR 0047, D3): its
// title, its `address` and, where the reading companion's adapter knows the
// work, its `key`, and no file, page count or deadline; written only for a
// web source, so that apps from before skip it; a Markdown file is still
// written in 3.

/// The newest schema this app writes.
const pdfSourceSchemaVersion = 4;

/// The schema a Markdown file is written in, which apps from before web
/// sources read.
const _markdownSchema = 3;

/// The schema a PDF is written in, which apps from before Markdown files
/// read.
const _pdfSchema = 2;

/// Encodes a file's content into its payload.
ByteData encodePdfSourcePayload(PdfSourceContent content) =>
    switch (content.kind) {
      FileKind.web => encodePayload(pdfSourceSchemaVersion, {
        'kind': content.kind.name,
        'title': content.title,
        'address': content.address ?? '',
        'key': ?content.key,
        if (content.published case final published?)
          'published': publishedRefToJson(published),
      }),
      FileKind.pdf || FileKind.markdown => _encodeFile(content),
    };

ByteData _encodeFile(PdfSourceContent content) => encodePayload(
  content.kind == FileKind.pdf ? _pdfSchema : _markdownSchema,
  {
    if (content.kind != FileKind.pdf) 'kind': content.kind.name,
    'title': content.title,
    'fileName': content.fileName,
    'asset': content.assetId,
    'pageCount': ?content.pageCount,
    if (content.deadline case final deadline?)
      'deadline': {
        'targetPage': deadline.targetPage,
        'due': _day(deadline.due),
        if (deadline.start case final start?) 'start': _day(start),
      },
    if (content.published case final published?)
      'published': publishedRefToJson(published),
  },
);

/// Decodes a PDF's payload.
///
/// Throws a [FormatException] for anything else, including content written
/// by a newer app version in a schema this one doesn't know.
PdfSourceContent decodePdfSourcePayload(ByteData payload) {
  final json = decodePayload(payload, newestSchema: pdfSourceSchemaVersion);
  if (json['kind'] == FileKind.web.name) {
    if (json
        case {
          'title': final String title,
          'address': final String address,
        }
        when isWebAddress(address)) {
      return PdfSourceContent.web(
        title: title,
        address: address,
        key: switch (json['key']) {
          null => null,
          final String key => key,
          _ => throw const FormatException('A malformed key.'),
        },
        published: publishedRefFromJson(json['published']),
      );
    }
    throw const FormatException('A malformed web source.');
  }
  if (json case {
    'title': final String title,
    'fileName': final String fileName,
    'asset': final String assetId,
  }) {
    return PdfSourceContent(
      title: title,
      fileName: fileName,
      assetId: assetId,
      pageCount: switch (json['pageCount']) {
        null => null,
        final int count when count > 0 => count,
        _ => throw const FormatException('A malformed page count.'),
      },
      deadline: switch (json['deadline']) {
        null => null,
        {'targetPage': final int page, 'due': final String due} when page > 0 =>
          ReadingDeadline(
            targetPage: page,
            due: _parseDay(due),
            start: switch ((json['deadline']! as Map)['start']) {
              null => null,
              final String start => _parseDay(start),
              _ => throw const FormatException('A malformed start.'),
            },
          ),
        _ => throw const FormatException('A malformed deadline.'),
      },
      published: publishedRefFromJson(json['published']),
      kind: switch (json['kind']) {
        null => FileKind.pdf,
        final String name =>
          FileKind.values.where((kind) => kind.name == name).firstOrNull ??
              (throw FormatException('A kind of file unknown here.', name)),
        _ => throw const FormatException('A malformed kind.'),
      },
    );
  }
  throw const FormatException('Not a PDF payload.');
}

String _day(CalendarDay day) =>
    '${day.year.toString().padLeft(4, '0')}-'
    '${day.month.toString().padLeft(2, '0')}-'
    '${day.day.toString().padLeft(2, '0')}';

CalendarDay _parseDay(String text) {
  final match = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$').firstMatch(text);
  if (match == null) {
    throw FormatException('Not a day.', text);
  }
  return (
    year: int.parse(match[1]!),
    month: int.parse(match[2]!),
    day: int.parse(match[3]!),
  );
}
