import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_halkyon_core/feature/pdf_source/model/pdf_source.dart';
import 'package:halkyone_halkyon_flutter/src/companion/model/web_source_match.dart';

/// Which of a studyset's web sources a page belongs to (Halkyon's ADR 0047,
/// D3): the one whose address the page's starts with, the same site and
/// folder, suggested for the person to confirm.
void main() {
  PdfSource web(String id, String address) => PdfSource(
    id: id,
    studysetId: 'go',
    content: PdfSourceContent.web(title: id, address: address),
  );

  final sources = [
    web('site', 'https://example.org/'),
    web('book', 'https://example.org/books/go/'),
    const PdfSource(
      id: 'pdf',
      studysetId: 'go',
      content: PdfSourceContent(
        title: 'A PDF',
        fileName: 'a.pdf',
        assetId: 'file',
      ),
    ),
  ];

  group('suggestedSource', () {
    test('takes the source whose address the page starts with, the '
        'longest', () {
      expect(
        suggestedSource(sources, 'https://example.org/books/go/ch10.html')?.id,
        'book',
      );
      expect(
        suggestedSource(sources, 'https://example.org/blog/post')?.id,
        'site',
      );
    });

    test('takes no source of another site, nor a folder that only starts '
        'alike', () {
      expect(suggestedSource(sources, 'https://example.com/books/go/'), isNull);
      expect(
        suggestedSource(
          [web('book', 'https://example.org/books/go')],
          'https://example.org/books/gopher/1',
        ),
        isNull,
      );
    });

    test('reads the host whatever its case, with or without www, and the '
        'page whatever its fragment or query', () {
      expect(
        suggestedSource(
          sources,
          'http://WWW.Example.org/books/go/ch1?x=1#top',
        )?.id,
        'book',
      );
    });

    test('suggests nothing for a page while no web source matches', () {
      expect(suggestedSource([], 'https://example.org/'), isNull);
    });
  });

  test('a new source starts at the folder of the page it is made from', () {
    expect(
      sourceAddressOf('https://example.org/books/go/ch10.html?x=1#top'),
      'https://example.org/books/go/',
    );
    expect(sourceAddressOf('https://example.org'), 'https://example.org/');
    expect(
      sourceAddressOf('https://example.org/books/go/'),
      'https://example.org/books/go/',
    );
  });
}
