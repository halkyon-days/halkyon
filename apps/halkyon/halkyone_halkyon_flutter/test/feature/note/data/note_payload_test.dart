import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:halkyone_halkyon_core/core/content/payload.dart';
import 'package:halkyone_halkyon_core/feature/note/data/note_payload.dart';
import 'package:halkyone_halkyon_core/feature/note/model/note_content.dart';

void main() {
  ByteData bytes(Object json) =>
      ByteData.sublistView(utf8.encode(jsonEncode(json)));

  test('a note payload survives a round trip, Japanese included', () {
    final content = NoteContent(
      title: '助詞',
      body: RichContent.plain('は marks the topic'),
    );

    expect(decodeNotePayload(encodeNotePayload(content)), content);
  });

  test('an untitled note stays untitled', () {
    final content = NoteContent(body: RichContent.plain('は'));

    expect(decodeNotePayload(encodeNotePayload(content)).title, '');
  });

  test('a note tied to a page of a PDF keeps it; one of the first schema is '
      'tied to none', () {
    final content = NoteContent(
      body: RichContent.plain('は'),
      source: (pdfId: 'grammar-pdf', page: 12),
    );

    expect(decodeNotePayload(encodeNotePayload(content)), content);
    expect(
      decodeNotePayload(
        bytes({
          'schemaVersion': 1,
          'title': '',
          'body': RichContent.empty().toJson(),
        }),
      ).source,
      isNull,
    );
  });

  test('a note tied to a passage of a web source keeps it in schema 4; one '
      'without is written in schema 3, which older apps read', () {
    final web = NoteContent(
      body: RichContent.plain('は'),
      web: (
        webId: 'book',
        address: 'https://example.org/ch1',
        quote: 'a cat',
      ),
    );
    int schemaOf(ByteData payload) =>
        (jsonDecode(utf8.decode(Uint8List.sublistView(payload)))
                as Map<String, Object?>)['schemaVersion']!
            as int;

    expect(decodeNotePayload(encodeNotePayload(web)), web);
    expect(schemaOf(encodeNotePayload(web)), 4);
    expect(
      schemaOf(encodeNotePayload(NoteContent(body: RichContent.plain('は')))),
      3,
    );
  });

  test('refuses a schema newer than this app knows', () {
    expect(
      () => decodeNotePayload(
        bytes({
          'schemaVersion': noteSchemaVersion + 1,
          'title': '',
          'body': RichContent.empty().toJson(),
        }),
      ),
      throwsFormatException,
    );
  });

  test('refuses what is not a note payload, a blanked one included', () {
    expect(() => decodeNotePayload(redactedPayload), throwsFormatException);
    expect(
      () => decodeNotePayload(
        bytes({'schemaVersion': noteSchemaVersion, 'title': 'Particles'}),
      ),
      throwsFormatException,
    );
  });
}
