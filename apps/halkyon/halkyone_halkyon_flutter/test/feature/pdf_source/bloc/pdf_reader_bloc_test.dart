import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_app/testing.dart'
    show FakeFileServerGateway, MemoryFileCache;
import 'package:halkyone_halkyon_core/core/asset/data/asset_repository.dart';
import 'package:halkyone_halkyon_core/feature/pdf_source/data/pdf_source_repository.dart';
import 'package:halkyone_halkyon_core/testing.dart';
import 'package:halkyone_halkyon_flutter/src/feature/pdf_source/bloc/pdf_reader_bloc.dart';

import '../../../support/fake_pdf_engine.dart';

Uint8List pdf(String text) => Uint8List.fromList(utf8.encode('%PDF-1.7 $text'));

void main() {
  late MemoryFileCache files;
  late AssetRepository assets;
  late PdfSourceRepository pdfs;
  late FakePdfEngine engine;
  late PdfReaderBloc bloc;

  setUp(() {
    files = MemoryFileCache();
    assets = AssetRepository(
      FakeAssetGateway(),
      FakeFileServerGateway(),
      files,
      FakeAssetSealing(),
    );
    pdfs = fakePdfSources(FakePdfSourceGateway(), assets);
    engine = FakePdfEngine();
  });
  tearDown(() async {
    await bloc.close();
    await pdfs.dispose();
    await assets.dispose();
  });

  Future<String> add(String text) async => (await pdfs.import(
    'japanese',
    bytes: pdf(text),
    fileName: 'g.pdf',
  ) as PdfImported).id;

  Future<PdfReaderState> open(
    String id, {
    int? page,
    bool readOnly = false,
  }) {
    bloc = PdfReaderBloc(
      pdfs,
      assets,
      engine,
      id,
      page: page,
      readOnly: readOnly,
    )..add(const PdfReaderEventStarted());
    return bloc.stream.firstWhere((s) => s is! PdfReaderStateLoading);
  }

  test('opens the PDF, notes its page count and chapters, and starts on '
      'its first page', () async {
    final id = await add('pages:40 chapter:1:Kana; chapter:12:Particles;');

    final ready = await open(id) as PdfReaderStateReady;

    expect(ready.document.pageCount, 40);
    expect(ready.chapters, [
      (title: 'Kana', page: 1),
      (title: 'Particles', page: 12),
    ]);
    expect(ready.startPage, 1);
    expect((await pdfs.byId(id))!.content.pageCount, 40);
  });

  test('read only (a suggestion), it opens with a page count that differs '
      'and writes neither it nor the pages shown', () async {
    final id = await add('pages:40');
    await pdfs.setPageCount(id, 3);

    final ready = await open(id, readOnly: true) as PdfReaderStateReady;
    bloc.add(const PdfReaderEventPageShown(17));
    await pumpEventQueue();

    expect(ready.document.pageCount, 40);
    expect((await pdfs.byId(id))!.content.pageCount, 3);
    expect((await pdfs.furthestPages(pdfIds: {id}))[id], isNull);
  });

  test('resumes at the furthest page read, unless a page is asked for or '
      'it was read to the end', () async {
    final id = await add('pages:40');
    await pdfs.reached(id, 17);

    expect((await open(id) as PdfReaderStateReady).startPage, 17);
    await bloc.close();
    expect((await open(id, page: 3) as PdfReaderStateReady).startPage, 3);
    await bloc.close();
    await pdfs.reached(id, 40);
    expect((await open(id) as PdfReaderStateReady).startPage, 1);
  });

  test('records each page shown, the furthest kept', () async {
    final id = await add('pages:40');
    await open(id);

    bloc
      ..add(const PdfReaderEventPageShown(5))
      ..add(const PdfReaderEventPageShown(2));
    await Future<void>.delayed(Duration.zero);
    await Future<void>.delayed(Duration.zero);

    expect(await pdfs.furthestPages(), {id: 5});
  });

  test("says when the file isn't on this device, or can't be read, or the "
      'PDF is gone', () async {
    final id = await add('pages:4');
    files.files.clear();
    expect(
      await open(id),
      PdfReaderStateMissing((await pdfs.byId(id))!.content.assetId),
    );
    await bloc.close();

    final broken = (await pdfs.import(
      'japanese',
      bytes: pdf('fine'),
      fileName: 'b.pdf',
    ) as PdfImported).id;
    engine.failNext = true;
    expect(await open(broken), const PdfReaderStateUnreadable());
    await bloc.close();

    expect(await open('nowhere'), const PdfReaderStateGone());
  });
}
