import 'dart:convert';
import 'dart:typed_data';

import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_app/testing.dart'
    show FakeFileServerGateway, MemoryFileCache;
import 'package:halkyone_halkyon_core/core/asset/data/asset_repository.dart';
import 'package:halkyone_halkyon_core/core/content/payload.dart';
import 'package:halkyone_halkyon_core/feature/pdf_source/data/pdf_source_payload.dart';
import 'package:halkyone_halkyon_core/feature/pdf_source/data/pdf_source_repository.dart';
import 'package:halkyone_halkyon_core/feature/pdf_source/model/pdf_source.dart';
import 'package:halkyone_halkyon_core/testing.dart';

/// A PDF's bytes: its signature, then [text].
Uint8List pdf(String text) => Uint8List.fromList(utf8.encode('%PDF-1.7 $text'));

void main() {
  late FakePdfSourceGateway gateway;
  late FakeAssetGateway assetGateway;
  late AssetRepository assets;
  late PdfSourceRepository pdfs;

  setUp(() {
    gateway = FakePdfSourceGateway();
    assetGateway = FakeAssetGateway();
    assets = AssetRepository(
      assetGateway,
      FakeFileServerGateway(),
      MemoryFileCache(),
      FakeAssetSealing(),
    );
    pdfs = fakePdfSources(gateway, assets);
  });
  tearDown(() async {
    await pdfs.dispose();
    await assets.dispose();
  });

  group('importing', () {
    test("adds a PDF titled by its file's name, its file kept as the "
        "person's", () async {
      final added = await pdfs.import(
        'japanese',
        bytes: pdf('grammar'),
        fileName: 'Grammar Guide.pdf',
      );

      final source = (await pdfs.sourcesOf('japanese')).single;
      expect(added, PdfImported(source.id));
      expect(source.content.title, 'Grammar Guide');
      expect(source.content.fileName, 'Grammar Guide.pdf');
      expect(source.content.pageCount, isNull);
      final asset = assetGateway.rows.single;
      expect(source.content.assetId, asset.id);
      expect(asset.mimeType, 'application/pdf');
    });

    test('takes a PDF of 100 MB', () async {
      final large = Uint8List(100 * 1024 * 1024)
        ..setAll(0, utf8.encode('%PDF-'));
      expect(
        await pdfs.import('japanese', bytes: large, fileName: 'large.pdf'),
        isNot(const PdfRefused(PdfRefusal.tooLarge)),
      );
    });

    test('refuses what is no PDF, and a PDF over 100 MB', () async {
      expect(
        await pdfs.import(
          'japanese',
          bytes: Uint8List.fromList(utf8.encode('not a pdf')),
          fileName: 'notes.pdf',
        ),
        const PdfRefused(PdfRefusal.notPdf),
      );
      final huge = Uint8List(AssetRepository.defaultMaxPdfBytes + 1)
        ..setAll(0, utf8.encode('%PDF-'));
      expect(
        await pdfs.import('japanese', bytes: huge, fileName: 'huge.pdf'),
        const PdfRefused(
          PdfRefusal.tooLarge,
          maxBytes: AssetRepository.defaultMaxPdfBytes,
        ),
      );
      expect(await pdfs.sourcesOf('japanese'), isEmpty);
      expect(assetGateway.rows, isEmpty);
    });

    test("takes PDFs up to the instance's own limit and refuses larger "
        'ones, naming it (FILE_MAX_MB, ADR 0048)', () async {
      const limit = 2 * 1024 * 1024;
      final limited = AssetRepository(
        assetGateway,
        FakeFileServerGateway(),
        MemoryFileCache(),
        FakeAssetSealing(),
        maxPdfBytes: () async => limit,
      );
      final limitedPdfs = fakePdfSources(gateway, limited);
      addTearDown(() async {
        await limitedPdfs.dispose();
        await limited.dispose();
      });
      Uint8List pdfOf(int size) =>
          Uint8List(size)..setAll(0, utf8.encode('%PDF-'));

      expect(
        await limitedPdfs.import(
          'japanese',
          bytes: pdfOf(limit + 1),
          fileName: 'big.pdf',
        ),
        const PdfRefused(PdfRefusal.tooLarge, maxBytes: limit),
      );
      expect(assetGateway.rows, isEmpty);
      expect(
        await limitedPdfs.import(
          'japanese',
          bytes: pdfOf(limit),
          fileName: 'fits.pdf',
        ),
        isA<PdfImported>(),
      );
      await expectLater(
        limited.add(
          pdfOf(limit + 1),
          fileName: 'big.pdf',
          mimeType: AssetRepository.pdfMediaType,
          studysetId: null,
        ),
        throwsArgumentError,
      );
    });

    test('takes a PDF above 100 MB where the instance allows it', () async {
      const limit = 120 * 1024 * 1024;
      final limited = AssetRepository(
        assetGateway,
        FakeFileServerGateway(),
        MemoryFileCache(),
        FakeAssetSealing(),
        maxPdfBytes: () async => limit,
      );
      final limitedPdfs = fakePdfSources(gateway, limited);
      addTearDown(() async {
        await limitedPdfs.dispose();
        await limited.dispose();
      });
      final large = Uint8List(110 * 1024 * 1024)
        ..setAll(0, utf8.encode('%PDF-'));
      expect(
        await limitedPdfs.import(
          'japanese',
          bytes: large,
          fileName: 'large.pdf',
        ),
        isA<PdfImported>(),
      );
    });

    test('adds a Markdown file (.md, .markdown) as one, read by share: a '
        'hundred parts (decided 10 Nov 2026)', () async {
      final added = await pdfs.import(
        'japanese',
        bytes: Uint8List.fromList(utf8.encode('# Particles\n\nは and が')),
        fileName: 'Particles.md',
      );

      final source = (await pdfs.sourcesOf('japanese')).single;
      expect(added, PdfImported(source.id));
      expect(source.content.title, 'Particles');
      expect(source.content.kind, FileKind.markdown);
      expect(source.content.pageCount, markdownParts);
      expect(assetGateway.rows.single.mimeType, 'text/markdown');
      expect(
        await pdfs.import(
          'japanese',
          bytes: Uint8List.fromList(utf8.encode('Verbs')),
          fileName: 'Verbs.MARKDOWN',
        ),
        isA<PdfImported>(),
      );
    });

    test(
      'refuses a Markdown file that is no UTF-8 text, or over 20 MB',
      () async {
        expect(
          await pdfs.import(
            'japanese',
            bytes: Uint8List.fromList([0xff, 0xfe, 0x00]),
            fileName: 'broken.md',
          ),
          const PdfRefused(PdfRefusal.notText),
        );
        expect(
          await pdfs.import(
            'japanese',
            bytes: Uint8List(AssetRepository.maxBytes + 1),
            fileName: 'huge.md',
          ),
          const PdfRefused(
            PdfRefusal.textTooLarge,
            maxBytes: AssetRepository.maxBytes,
          ),
        );
        expect(await pdfs.sourcesOf('japanese'), isEmpty);
      },
    );

    test('says when the studyset holds the same file already, and adds it '
        'again only when asked to', () async {
      final first = await pdfs.import(
        'japanese',
        bytes: pdf('grammar'),
        fileName: 'a.pdf',
      ) as PdfImported;

      expect(
        await pdfs.import('japanese', bytes: pdf('grammar'), fileName: 'b.pdf'),
        PdfAlreadyThere(first.id),
      );
      expect(
        await pdfs.import(
          'japanese',
          bytes: pdf('grammar'),
          fileName: 'b.pdf',
          evenIfThere: true,
        ),
        isA<PdfImported>(),
      );
      // Another studyset may hold it too, from the same file.
      expect(
        await pdfs.import('korean', bytes: pdf('grammar'), fileName: 'a.pdf'),
        isA<PdfImported>(),
      );
      expect(await pdfs.sourcesOf('japanese'), hasLength(2));
      expect(assetGateway.rows, hasLength(1));
    });
  });

  test('keeps a new title, the page count and a deadline', () async {
    final id = (await pdfs.import(
      'japanese',
      bytes: pdf('g'),
      fileName: 'g.pdf',
    ) as PdfImported).id;
    const deadline = ReadingDeadline(
      targetPage: 80,
      due: (year: 2026, month: 10, day: 31),
    );

    await pdfs.rename(id, '  Tae Kim  ');
    await pdfs.setPageCount(id, 240);
    await pdfs.setDeadline(id, deadline);

    final content = (await pdfs.byId(id))!.content;
    expect(content.title, 'Tae Kim');
    expect(content.pageCount, 240);
    expect(content.deadline, deadline);

    await pdfs.setDeadline(id, null);
    expect((await pdfs.byId(id))!.content.deadline, isNull);
  });

  test('lists PDFs in their order: as added, PDFs from before there was one '
      'too, until moved', () async {
    // From before positions: all at a0, in the order they were added.
    gateway
      ..receiveRemote(
        id: 'pdf-0901',
        studysetId: 'japanese',
        payload: encodePdfSourcePayload(
          const PdfSourceContent(title: 'old 1', fileName: '', assetId: ''),
        ),
      )
      ..receiveRemote(
        id: 'pdf-0902',
        studysetId: 'japanese',
        payload: encodePdfSourcePayload(
          const PdfSourceContent(title: 'old 2', fileName: '', assetId: ''),
        ),
      );
    final added = await pdfs.import(
      'japanese',
      bytes: pdf('new'),
      fileName: 'new.pdf',
    );
    Future<List<String>> titles() async => [
      for (final source in await pdfs.sourcesOf('japanese'))
        source.content.title,
    ];
    expect(await titles(), ['old 1', 'old 2', 'new']);

    await pdfs.move('japanese', (added as PdfImported).id, toIndex: 0);
    expect(await titles(), ['new', 'old 1', 'old 2']);
    await pdfs.move('japanese', 'pdf-0901', toIndex: 2);
    expect(await titles(), ['new', 'old 2', 'old 1']);
  });

  test("leaves out a PDF it can't read, and counts the others by "
      'studyset', () async {
    await pdfs.import('japanese', bytes: pdf('a'), fileName: 'a.pdf');
    await pdfs.import('japanese', bytes: pdf('b'), fileName: 'b.pdf');
    await pdfs.import('korean', bytes: pdf('c'), fileName: 'c.pdf');
    gateway.receiveRemote(
      id: 'pdf-9999',
      studysetId: 'japanese',
      payload: encodePayload(pdfSourceSchemaVersion + 1, {}),
    );

    expect(await pdfs.sourcesOf('japanese'), hasLength(2));
    expect(await pdfs.countsByStudyset(), {'japanese': 2, 'korean': 1});
  });

  group('deleting', () {
    test('blanks the PDF before it goes, with its reading, and its file '
        'unless another PDF has it', () async {
      final a = (await pdfs.import(
        'japanese',
        bytes: pdf('a'),
        fileName: 'a.pdf',
      ) as PdfImported).id;
      final copy = (await pdfs.import(
        'korean',
        bytes: pdf('a'),
        fileName: 'a.pdf',
      ) as PdfImported).id;
      final b = (await pdfs.import(
        'japanese',
        bytes: pdf('b'),
        fileName: 'b.pdf',
      ) as PdfImported).id;
      await pdfs.reached(a, 3);

      await pdfs.delete(a);
      expect(gateway.deletions, ['blank $a', 'delete $a']);
      expect(await pdfs.furthestPages(), isEmpty);
      // The copy in Korean still has the file.
      expect(assetGateway.rows, hasLength(2));

      await pdfs.delete(copy);
      await pdfs.delete(b);
      expect(assetGateway.rows, isEmpty);
      expect(assetGateway.deleted, hasLength(2));
    });

    test('a web source goes with its row alone: it has no file to '
        "delete (Halkyon's ADR 0047, D3)", () async {
      final first = await pdfs.add(
        'japanese',
        PdfSourceContent.web(
          title: 'Learning Go',
          address: 'https://example.org/go/',
        ),
      );
      final second = await pdfs.add(
        'japanese',
        PdfSourceContent.web(
          title: 'A blog',
          address: 'https://example.org/blog/',
        ),
      );

      await pdfs.delete(first);
      await pdfs.delete(second);

      expect(gateway.deletions, [
        'blank $first',
        'delete $first',
        'blank $second',
        'delete $second',
      ]);
      expect(assetGateway.deleted, isEmpty);
    });

    test('every PDF of a studyset goes before it does', () async {
      await pdfs.import('japanese', bytes: pdf('a'), fileName: 'a.pdf');
      await pdfs.import('japanese', bytes: pdf('b'), fileName: 'b.pdf');
      await pdfs.import('korean', bytes: pdf('c'), fileName: 'c.pdf');

      await pdfs.deleteAllOf('japanese');

      expect(await pdfs.sourcesOf('japanese'), isEmpty);
      expect(await pdfs.sourcesOf('korean'), hasLength(1));
    });
  });

  group('reading', () {
    late String id;

    setUp(() async {
      id = (await pdfs.import(
        'japanese',
        bytes: pdf('a'),
        fileName: 'a.pdf',
      ) as PdfImported).id;
      await pdfs.setPageCount(id, 100);
    });

    test('remembers the furthest page reached, writing only when it '
        'grows', () async {
      await withClock(Clock.fixed(DateTime.utc(2026, 10, 3, 9)), () async {
        await pdfs.reached(id, 5);
        await pdfs.reached(id, 3);
        await pdfs.reached(id, 5);
        await pdfs.reached(id, 9);
      });

      expect(await pdfs.furthestPages(), {id: 9});
      expect(gateway.readingRows.map((row) => row.page), [5, 9]);
    });

    test('a fresh start forgets the pages read; finishing reaches the '
        'last', () async {
      await pdfs.reached(id, 40);

      await pdfs.resetReading(id);
      expect(await pdfs.furthestPages(), isEmpty);
      await pdfs.reached(id, 2);
      expect(await pdfs.furthestPages(), {id: 2});

      await pdfs.finish(id);
      expect(await pdfs.furthestPages(), {id: 100});
    });
  });
}
