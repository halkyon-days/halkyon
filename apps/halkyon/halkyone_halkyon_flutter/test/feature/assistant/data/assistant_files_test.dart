import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui' show Rect;

import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_app/testing.dart'
    show FakeFileServerGateway, MemoryFileCache;
import 'package:halkyone_halkyon_core/core/asset/data/asset_repository.dart';
import 'package:halkyone_halkyon_core/feature/pdf_source/model/pdf_source.dart';
import 'package:halkyone_halkyon_core/testing.dart';
import 'package:halkyone_halkyon_flutter/src/feature/assistant/data/assistant_files.dart';

import '../../../support/fake_pdf_engine.dart';

// What a model is sent of the person's files (ADR 0021, D12): images every
// provider reads, none larger than the smallest limit, and a PDF's pages
// as text and drawn whole.

void main() {
  late AssetRepository assets;
  late FakePdfEngine engine;
  late DeviceAssistantFiles files;

  setUp(() {
    assets = AssetRepository(
      FakeAssetGateway(),
      FakeFileServerGateway(),
      MemoryFileCache(),
      FakeAssetSealing(),
    );
    engine = FakePdfEngine();
    files = DeviceAssistantFiles(assets, engine);
  });

  Future<String> add(List<int> bytes, String mimeType) => assets.add(
    Uint8List.fromList(bytes),
    fileName: 'file',
    mimeType: mimeType,
    studysetId: null,
  );

  Future<PdfSource> pdf({int pages = 3}) async => PdfSource(
    id: 'p',
    studysetId: 's',
    content: PdfSourceContent(
      title: 'Genki I',
      fileName: 'genki.pdf',
      assetId: await add(utf8.encode('%PDF- pages:$pages'), 'application/pdf'),
    ),
  );

  test('gives an image a model reads', () async {
    final types = ['image/png', 'image/jpeg', 'image/gif', 'image/webp'];
    for (final (index, type) in types.indexed) {
      // Bytes of its own, or it would be the same file.
      final id = await add([1, 2, 3, index], type);
      final image = await files.image(id);
      expect(image?.mediaType, type);
      expect(image?.bytes, [1, 2, 3, index]);
    }
  });

  test('gives no other file, nor one larger than a provider takes', () async {
    expect(await files.image(await add([1], 'image/svg+xml')), isNull);
    expect(await files.image(await add([2], 'audio/mpeg')), isNull);
    expect(
      await files.image(
        await add(
          List.filled(DeviceAssistantFiles.maxImageBytes + 1, 7),
          'image/png',
        ),
      ),
      isNull,
    );
    expect(await files.image('no-such-asset'), isNull);
  });

  test("reads a page's text, and none of a page it hasn't", () async {
    engine.texts[2] = 'Verbs ending in -ru.';
    final genki = await pdf();

    expect(await files.pageText(genki, 2), 'Verbs ending in -ru.');
    expect(await files.pageText(genki, 4), isNull);
    expect(await files.pageText(genki, 0), isNull);
  });

  test('draws a page whole, as a PNG', () async {
    final genki = await pdf();

    final image = await files.pageImage(genki, 3);

    expect(image?.mediaType, 'image/png');
    expect(image?.bytes, engine.image);
    expect(engine.rendered.single.page, 3);
    expect(engine.rendered.single.region, const Rect.fromLTWH(0, 0, 1, 1));
  });

  test('gives nothing of a PDF it cannot open, nor a page too large', () async {
    final genki = await pdf();
    engine.failNext = true;
    expect(await files.pageText(genki, 1), isNull);

    engine.image = Uint8List(DeviceAssistantFiles.maxImageBytes + 1);
    expect(await files.pageImage(genki, 1), isNull);
  });
}
