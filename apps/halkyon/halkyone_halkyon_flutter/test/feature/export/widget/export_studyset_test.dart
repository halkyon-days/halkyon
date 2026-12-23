import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_app/testing.dart'
    show FakeFileServerGateway, MemoryFileCache;
import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:halkyone_halkyon_core/core/asset/data/asset_payload.dart';
import 'package:halkyone_halkyon_core/core/asset/data/asset_repository.dart';
import 'package:halkyone_halkyon_core/feature/card/data/card_repository.dart';
import 'package:halkyone_halkyon_core/feature/card/model/card_content.dart';
import 'package:halkyone_halkyon_core/feature/studyset/data/studyset_payload.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset_content.dart';
import 'package:halkyone_halkyon_core/testing.dart';
import 'package:halkyone_halkyon_flutter/src/core/router/route_paths.dart';
import 'package:halkyone_halkyon_flutter/src/core/widget/work_progress_view.dart';
import 'package:halkyone_halkyon_flutter/src/feature/export/data/export_archive.dart';
import 'package:halkyone_halkyon_flutter/src/feature/export/data/export_file.dart';
import 'package:halkyone_halkyon_flutter/src/feature/export/widget/export_studyset.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/data/review_repository.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/model/rating.dart';
import 'package:material_ui/material_ui.dart';

import '../../../support/fake_file_saver.dart';
import '../../../support/fake_review_gateway.dart';
import '../../../support/pump_app.dart';
import '../../../support/test_dependencies.dart';

void main() {
  late FakeStudysetGateway studysets;
  late FakeCardGateway cardGateway;
  late FakeAssetGateway assetGateway;
  late MemoryFileCache cache;
  late FakeFileSaver saver;
  late FakeReviewGateway reviewGateway;
  late _HeldExportArchiver archiver;

  setUp(() {
    studysets = FakeStudysetGateway()
      ..receiveRemoteChange(
        'spanish',
        encodeStudysetPayload(StudysetContent.titled('Spanish vocab')),
      );
    cardGateway = FakeCardGateway();
    assetGateway = FakeAssetGateway();
    cache = MemoryFileCache();
    saver = FakeFileSaver();
    reviewGateway = FakeReviewGateway();
    archiver = _HeldExportArchiver();
  });

  Future<String> card(CardContent content) {
    final cards = CardRepository(cardGateway);
    addTearDown(cards.dispose);
    return cards.create('spanish', content);
  }

  /// Opens the studyset's Export content, and, unless [choose] is null,
  /// chooses it (the format's name, as the sheet shows it), sets
  /// [withProgress] and exports.
  Future<void> exportFromMenu(
    WidgetTester tester, {
    String? choose = 'Markdown',
    bool withProgress = true,
  }) async {
    tester.view.physicalSize = const Size(1200, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await pumpApp(
      tester,
      testDependencies(
        studysetGateway: studysets,
        cardGateway: cardGateway,
        assetGateway: assetGateway,
        assetFiles: cache,
        fileSaver: saver,
        reviewGateway: reviewGateway,
        exportArchiver: archiver,
      ),
      location: RoutePaths.studyset('spanish'),
    );
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(AppBar),
        matching: find.byTooltip('Options'),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Export content'));
    await tester.pumpAndSettle();
    if (choose == null) {
      return;
    }
    await tester.tap(find.text(choose));
    await tester.pumpAndSettle();
    if (!withProgress) {
      await tester.tap(find.text('With my progress'));
      await tester.pumpAndSettle();
    }
    await tester.tap(find.widgetWithText(FilledButton, 'Export'));
    await tester.pumpAndSettle();
  }

  /// The archive saved, by its files' paths.
  Map<String, List<int>> savedArchive() => {
    for (final file in ZipDecoder().decodeBytes(saver.saved.single.bytes).files)
      file.name: file.content,
  };

  testWidgets('Export content offers an archive first, with the progress '
      'and Markdown below; the progress is only asked about for the '
      'archive', (tester) async {
    await exportFromMenu(tester, choose: null);

    expect(
      tester
          .widget<RadioGroup<ExportFormat>>(
            find.byType(RadioGroup<ExportFormat>),
          )
          .groupValue,
      ExportFormat.archive,
    );
    expect(
      tester
          .widget<CheckboxListTile>(
            find.widgetWithText(CheckboxListTile, 'With my progress'),
          )
          .value,
      isTrue,
    );
    await tester.tap(find.text('Markdown'));
    await tester.pumpAndSettle();
    expect(find.text('With my progress'), findsNothing);
  });

  testWidgets('an archive keeps the studyset with its reviews as a zip '
      'named after it, which the import takes back', (tester) async {
    final hola = await card(
      CardContent(
        front: RichContent.plain('hola'),
        back: RichContent.plain('hello'),
      ),
    );
    await ReviewRepository(reviewGateway).record(
      cardId: hola,
      rating: Rating.good,
      reviewedAt: DateTime.utc(2026, 10),
      duration: const Duration(seconds: 2),
    );

    await exportFromMenu(tester, choose: 'Archive');

    final saved = saver.saved.single;
    expect(saved.name, 'Spanish vocab.zip');
    expect(saved.mimeType, 'application/zip');
    final files = savedArchive();
    expect(
      files.keys,
      containsAll(['archive.json', 'studyset.json', 'cards/$hola.json']),
    );
    expect(utf8.decode(files['reviews.json']!), contains('"card": "$hola"'));
    expect(find.text('Exported as an archive (.zip).'), findsOneWidget);
  });

  testWidgets('without the progress, an archive holds no reviews', (
    tester,
  ) async {
    final hola = await card(
      CardContent(
        front: RichContent.plain('hola'),
        back: RichContent.plain('hello'),
      ),
    );
    await ReviewRepository(reviewGateway).record(
      cardId: hola,
      rating: Rating.good,
      reviewedAt: DateTime.utc(2026, 10),
      duration: const Duration(seconds: 2),
    );

    await exportFromMenu(tester, choose: 'Archive', withProgress: false);

    expect(savedArchive().keys, isNot(contains('reviews.json')));
  });

  testWidgets('an archive missing a file this device cannot have now is '
      'not kept, and says so', (tester) async {
    final elsewhere = await assetGateway.insert(
      id: assetGateway.newId(),
      sha256: 'f' * 64,
      mimeType: 'image/png',
      byteSize: 3,
      payload: encodeAssetPayload(fileName: 'cat.png'),
    );
    await card(
      CardContent(
        front: RichContent({
          'document': {
            'type': 'page',
            'children': [
              {
                'type': 'image',
                'data': {'url': assetUrl(elsewhere)},
              },
            ],
          },
        }),
        back: RichContent.plain('gato'),
      ),
    );

    await exportFromMenu(tester, choose: 'Archive');

    expect(saver.saved, isEmpty);
    expect(
      find.text(
        "1 file isn't on this device and couldn't be downloaded. Connect "
        'to the internet and try again.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('as Markdown, it keeps the studyset as a Markdown file, named '
      'after it', (tester) async {
    await card(
      CardContent(
        front: RichContent.plain('hola'),
        back: RichContent.plain('hello'),
      ),
    );

    await exportFromMenu(tester);

    final saved = saver.saved.single;
    expect(saved.name, 'Spanish vocab.md');
    expect(saved.mimeType, 'text/markdown');
    expect(
      utf8.decode(saved.bytes),
      startsWith(
        '# Spanish vocab\n\n## Flashcards\n\n'
        '- **Q:** hola\n  - **A:** hello\n',
      ),
    );
    expect(find.text('Exported as Markdown.'), findsOneWidget);
  });

  testWidgets('with files, it keeps a zip of the document and the files it '
      'links to', (tester) async {
    final assets = AssetRepository(
      assetGateway,
      FakeFileServerGateway(),
      cache,
      FakeAssetSealing(),
    );
    addTearDown(assets.dispose);
    final png = Uint8List.fromList([137, 80, 78, 71, 1, 2, 3]);
    final cat = await assets.add(
      png,
      fileName: 'cat.png',
      mimeType: 'image/png',
      studysetId: null,
    );
    await card(
      CardContent(
        front: RichContent({
          'document': {
            'type': 'page',
            'children': [
              {
                'type': 'image',
                'data': {'url': assetUrl(cat)},
              },
            ],
          },
        }),
        back: RichContent.plain('gato'),
      ),
    );

    await exportFromMenu(tester);

    final saved = saver.saved.single;
    expect(saved.name, 'Spanish vocab.zip');
    final zip = ZipDecoder().decodeBytes(saved.bytes);
    final image = zip.files.singleWhere(
      (file) => file.name.startsWith('files/images/'),
    );
    expect(image.content, png);
    expect(
      utf8.decode(zip.findFile('Spanish vocab.md')!.content),
      contains('![](${image.name})'),
    );
    expect(
      find.text('Exported as Markdown with 1 file (.zip).'),
      findsOneWidget,
    );
  });

  testWidgets('shows its steps under way; Abort keeps nothing (decided '
      '9 Nov 2026)', (tester) async {
    final hold = archiver.hold = Completer<void>();

    await exportFromMenu(tester, choose: 'Archive');
    expect(find.text('Step 3 of 3: Packing'), findsOneWidget);
    await tester.tap(find.byKey(WorkProgressView.abortKey));
    await tester.pump();
    expect(find.text('Aborting…'), findsOneWidget);
    hold.complete();
    await tester.pumpAndSettle();

    expect(saver.saved, isEmpty);
    expect(find.text('Export aborted.'), findsOneWidget);
    expect(find.textContaining('Exported'), findsNothing);
  });

  testWidgets('cancelled where to keep it, it says nothing more', (
    tester,
  ) async {
    saver.cancel = true;

    await exportFromMenu(tester);

    expect(saver.saved, isEmpty);
    expect(find.text('Exporting…'), findsNothing);
    expect(find.textContaining('Exported'), findsNothing);
  });
}

/// Zips as the app does, once [hold] (where set) completes.
class _HeldExportArchiver() implements ExportArchiver {
  Completer<void>? hold;

  @override
  Future<Uint8List> zip(List<ExportFile> files) async {
    await hold?.future;
    return zipExport(files);
  }
}
