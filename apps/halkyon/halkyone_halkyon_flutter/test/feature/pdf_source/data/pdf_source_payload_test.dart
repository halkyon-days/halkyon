import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_halkyon_core/core/content/payload.dart';
import 'package:halkyone_halkyon_core/feature/pdf_source/data/pdf_source_payload.dart';
import 'package:halkyone_halkyon_core/feature/pdf_source/model/pdf_source.dart';

void main() {
  ByteData bytes(Object json) =>
      ByteData.sublistView(utf8.encode(jsonEncode(json)));

  const content = PdfSourceContent(
    title: '日本語の文法',
    fileName: '日本語の文法.pdf',
    assetId: 'file-1',
  );

  test('a PDF payload survives a round trip, Japanese included', () {
    expect(decodePdfSourcePayload(encodePdfSourcePayload(content)), content);
  });

  test('keeps the page count and a deadline once there are some', () {
    final full = content
        .withPageCount(240)
        .withDeadline(
          const ReadingDeadline(
            targetPage: 120,
            due: (year: 2026, month: 10, day: 31),
            start: (year: 2026, month: 10, day: 5),
          ),
        );

    expect(decodePdfSourcePayload(encodePdfSourcePayload(full)), full);
    expect(
      decodePayload(
        encodePdfSourcePayload(full),
        newestSchema: pdfSourceSchemaVersion,
      )['deadline'],
      {'targetPage': 120, 'due': '2026-10-31', 'start': '2026-10-05'},
    );
  });

  test('refuses a schema newer than this app knows', () {
    expect(
      () => decodePdfSourcePayload(
        bytes({
          'schemaVersion': pdfSourceSchemaVersion + 1,
          'title': 'x',
          'fileName': 'x.pdf',
          'asset': 'a',
        }),
      ),
      throwsFormatException,
    );
  });

  test('refuses what is not a PDF payload, a blanked one included', () {
    expect(
      () => decodePdfSourcePayload(redactedPayload),
      throwsFormatException,
    );
    for (final json in [
      {'schemaVersion': 1, 'title': 'x'},
      {
        'schemaVersion': 1,
        'title': 'x',
        'fileName': 'x.pdf',
        'asset': 'a',
        'pageCount': 0,
      },
      {
        'schemaVersion': 1,
        'title': 'x',
        'fileName': 'x.pdf',
        'asset': 'a',
        'deadline': {'targetPage': 3, 'due': 'soon'},
      },
    ]) {
      expect(
        () => decodePdfSourcePayload(bytes(json)),
        throwsFormatException,
        reason: '$json',
      );
    }
  });

  test('titles a file by its name without .pdf, .md or .markdown', () {
    expect(titleFromFileName('Genki I.PDF'), 'Genki I');
    expect(titleFromFileName(' notes '), 'notes');
    expect(titleFromFileName('Particles.md'), 'Particles');
    expect(titleFromFileName('Verbs.Markdown'), 'Verbs');
  });

  test('a Markdown file survives a round trip in the third schema, which '
      'older apps refuse, so they skip it; a PDF stays in the second, which '
      'they read (decided 10 Nov 2026)', () {
    const markdown = PdfSourceContent(
      title: 'Particles',
      fileName: 'Particles.md',
      assetId: 'file-2',
      kind: FileKind.markdown,
    );

    expect(decodePdfSourcePayload(encodePdfSourcePayload(markdown)), markdown);
    final json = jsonDecode(
      utf8.decode(Uint8List.sublistView(encodePdfSourcePayload(markdown))),
    );
    expect(json, containsPair('schemaVersion', 3));
    expect(json, containsPair('kind', 'markdown'));
    final pdf = jsonDecode(
      utf8.decode(Uint8List.sublistView(encodePdfSourcePayload(content))),
    );
    expect(pdf, containsPair('schemaVersion', 2));
    expect(pdf, isNot(contains('kind')));
    expect(
      decodePdfSourcePayload(encodePdfSourcePayload(content)).kind,
      FileKind.pdf,
    );
    expect(
      () => decodePdfSourcePayload(
        bytes({
          'schemaVersion': 3,
          'title': 'x',
          'fileName': 'x.docx',
          'asset': 'a',
          'kind': 'docx',
        }),
      ),
      throwsFormatException,
    );
  });

  test('a web source survives a round trip in the fourth schema, which '
      'older apps refuse, so they skip it; it holds an address and no file '
      "(Halkyon's ADR 0047, D3)", () {
    final web = PdfSourceContent.web(
      title: 'Learning Go',
      address: 'https://learning.oreilly.com/library/view/learning-go/9781/',
      key: 'isbn:9781098139292',
    );

    expect(decodePdfSourcePayload(encodePdfSourcePayload(web)), web);
    expect(web.kind, FileKind.web);
    expect(web.hasFile, isFalse);
    expect(content.hasFile, isTrue);
    final json = jsonDecode(
      utf8.decode(Uint8List.sublistView(encodePdfSourcePayload(web))),
    );
    expect(json, {
      'schemaVersion': 4,
      'kind': 'web',
      'title': 'Learning Go',
      'address': 'https://learning.oreilly.com/library/view/learning-go/9781/',
      'key': 'isbn:9781098139292',
    });
    final markdown = jsonDecode(
      utf8.decode(
        Uint8List.sublistView(
          encodePdfSourcePayload(
            const PdfSourceContent(
              title: 'Particles',
              fileName: 'Particles.md',
              assetId: 'file-2',
              kind: FileKind.markdown,
            ),
          ),
        ),
      ),
    );
    expect(markdown, containsPair('schemaVersion', 3));
    final plain = PdfSourceContent.web(
      title: 'A blog',
      address: 'https://example.org/posts/',
    );
    expect(decodePdfSourcePayload(encodePdfSourcePayload(plain)).key, isNull);
  });

  test('refuses a web source whose address is not on the web', () {
    for (final address in ['', 'javascript:alert(1)', 'file:///x']) {
      expect(
        () => decodePdfSourcePayload(
          bytes({
            'schemaVersion': 4,
            'kind': 'web',
            'title': 'x',
            'address': address,
          }),
        ),
        throwsFormatException,
        reason: address,
      );
    }
  });

  test('counts days between calendar days, across months and years', () {
    expect(
      daysBetween(
        (year: 2026, month: 12, day: 30),
        (year: 2027, month: 1, day: 2),
      ),
      3,
    );
    expect(
      daysBetween(
        (year: 2026, month: 10, day: 5),
        (year: 2026, month: 10, day: 3),
      ),
      -2,
    );
  });
}
