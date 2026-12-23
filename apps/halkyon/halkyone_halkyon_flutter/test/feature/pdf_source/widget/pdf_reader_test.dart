import 'dart:convert';

import 'package:appflowy_editor/appflowy_editor.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_app/testing.dart'
    show FakeFileServerGateway, MemoryFileCache;
import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:halkyone_halkyon_core/core/asset/data/asset_repository.dart';
import 'package:halkyone_halkyon_core/feature/card/data/card_repository.dart';
import 'package:halkyone_halkyon_core/feature/card/model/card_content.dart';
import 'package:halkyone_halkyon_core/feature/jellyfin/model/jellyfin.dart';
import 'package:halkyone_halkyon_core/feature/note/data/note_repository.dart';
import 'package:halkyone_halkyon_core/feature/pdf_source/data/pdf_source_repository.dart';
import 'package:halkyone_halkyon_core/feature/studyset/data/studyset_payload.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset_content.dart';
import 'package:halkyone_halkyon_core/feature/tag/data/tag_repository.dart';
import 'package:halkyone_halkyon_core/testing.dart';
import 'package:halkyone_halkyon_flutter/src/core/device_settings/model/device_settings.dart';
import 'package:halkyone_halkyon_flutter/src/core/editor/halkyon_content.dart';
import 'package:halkyone_halkyon_flutter/src/core/router/route_paths.dart';
import 'package:halkyone_halkyon_flutter/src/feature/pdf_source/widget/pdf_capture.dart';
import 'package:halkyone_halkyon_flutter/src/feature/pdf_source/widget/reading_progress_bar.dart';
import 'package:material_ui/material_ui.dart' hide Card;

import '../../../support/fake_jellyfin.dart';
import '../../../support/fake_pdf_engine.dart';
import '../../../support/memory_device_settings_store.dart';
import '../../../support/pump_app.dart';
import '../../../support/sample_episode.dart';
import '../../../support/test_dependencies.dart';

void main() {
  late FakeStudysetGateway studysets;
  late FakePdfSourceGateway pdfGateway;
  late FakeAssetGateway assetGateway;
  late MemoryFileCache files;
  late FakeCardGateway cardGateway;
  late FakeNoteGateway noteGateway;
  late FakeTagGateway tagGateway;
  late FakePdfEngine engine;

  setUp(() {
    studysets = FakeStudysetGateway()
      ..receiveRemoteChange(
        'japanese',
        encodeStudysetPayload(StudysetContent.titled('Japanese')),
      );
    pdfGateway = FakePdfSourceGateway();
    assetGateway = FakeAssetGateway();
    files = MemoryFileCache();
    cardGateway = FakeCardGateway();
    noteGateway = FakeNoteGateway();
    tagGateway = FakeTagGateway();
    engine = FakePdfEngine();
  });

  /// A PDF of 40 pages in two chapters, stored before the app starts.
  Future<String> stored({int? readTo}) async {
    final assets = AssetRepository(
      assetGateway,
      FakeFileServerGateway(),
      files,
      FakeAssetSealing(),
    );
    final pdfs = fakePdfSources(pdfGateway, assets);
    addTearDown(() async {
      await pdfs.dispose();
      await assets.dispose();
    });
    final id = (await pdfs.import(
      'japanese',
      bytes: Uint8List.fromList(
        utf8.encode(
          '%PDF-1.7 pages:40 chapter:1:Kana; chapter:5:Particles;',
        ),
      ),
      fileName: 'Grammar.pdf',
    ) as PdfImported).id;
    if (readTo != null) {
      await pdfs.reached(id, readTo);
    }
    return id;
  }

  Future<void> read(
    WidgetTester tester,
    String id, {
    Size size = const Size(1400, 1000),
    MemoryDeviceSettingsStore? settings,
    FakeJellyfinGateway? jellyfin,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await pumpApp(
      tester,
      testDependencies(
        studysetGateway: studysets,
        pdfGateway: pdfGateway,
        assetGateway: assetGateway,
        assetFiles: files,
        cardGateway: cardGateway,
        noteGateway: noteGateway,
        tagGateway: tagGateway,
        pdfEngine: engine,
        deviceSettingsStore: settings,
        deviceSettings: await settings?.read() ?? const DeviceSettings(),
        jellyfinGateway: jellyfin,
        jellyfinStore: jellyfin == null ? null : signedInJellyfin(),
      ),
      location: RoutePaths.pdf(id),
    );
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
  }

  Future<Map<String, int>> furthest() {
    final pdfs = fakePdfSources(
      pdfGateway,
      AssetRepository(
        assetGateway,
        FakeFileServerGateway(),
        files,
        FakeAssetSealing(),
      ),
    );
    addTearDown(pdfs.dispose);
    return pdfs.furthestPages();
  }

  testWidgets('opens on its first page with its chapter; the counter turns '
      'the pages, and reading is kept', (tester) async {
    final id = await stored();
    await read(tester, id);

    expect(find.text('Page 1 of 40'), findsOneWidget);
    expect(find.text('Kana'), findsOneWidget);
    expect(find.text('/ 40'), findsOneWidget);

    await tester.enterText(find.widgetWithText(TextField, '1'), '6');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(find.text('Page 6 of 40'), findsOneWidget);
    expect(find.text('Particles'), findsOneWidget);

    await tester.tap(find.byTooltip('Next page'));
    await tester.pumpAndSettle();
    expect(find.text('Page 7 of 40'), findsOneWidget);
    expect(await furthest(), {id: 7});
  });

  // The developer's list of 17 Dec 2026: ← and → turn the pages, and a bar
  // along the top fills as the book is read, as a newspaper's article does.
  testWidgets('the arrow keys turn the pages, full screen too; a bar along '
      'the top fills as the pages are read', (tester) async {
    final id = await stored();
    await read(tester, id);
    double progress() => tester
        .widget<ReadingProgressBar>(find.byType(ReadingProgressBar))
        .value;
    expect(progress(), 1 / 40);

    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pumpAndSettle();
    expect(find.text('Page 2 of 40'), findsOneWidget);
    expect(progress(), 2 / 40);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
    await tester.pumpAndSettle();
    expect(find.text('Page 1 of 40'), findsOneWidget);

    await tester.tap(find.byTooltip('Fullscreen'));
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pumpAndSettle();
    expect(progress(), 3 / 40);
    await tester.tap(find.byTooltip('Exit fullscreen'));
    await tester.pumpAndSettle();
    expect(find.text('Page 3 of 40'), findsOneWidget);
  });

  testWidgets('the divider beside the pages follows the pointer, and the '
      'share of the room it leaves is kept for every PDF', (tester) async {
    final id = await stored();
    final settings = MemoryDeviceSettingsStore();
    await read(tester, id, settings: settings);
    final handle = find.byWidgetPredicate(
      (widget) =>
          widget is MouseRegion &&
          widget.cursor == SystemMouseCursors.resizeColumn,
    );
    // The window less the rail, 57 wide, and the handle, 16.
    const room = 1400.0 - 57 - 16;
    expect(tester.getTopLeft(handle).dx, 1400 - 16 - 360);

    await tester.drag(
      handle,
      const Offset(-200, 0),
      kind: PointerDeviceKind.mouse,
    );
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(handle).dx, 1400 - 16 - 560);
    expect(settings.writes.last.pdfSidebarShare, closeTo(560 / room, 1e-9));

    // Opened again in a narrower window, the sidebar takes the same share.
    await tester.pumpWidget(const SizedBox());
    await read(tester, id, size: const Size(1200, 1000), settings: settings);
    const narrower = 1200.0 - 57 - 16;
    expect(
      tester.getTopLeft(handle).dx,
      closeTo(1200 - 16 - 560 / room * narrower, 1e-6),
    );
  });

  testWidgets('opens where reading left off', (tester) async {
    final id = await stored(readTo: 12);
    await read(tester, id);

    expect(find.text('Page 12 of 40'), findsOneWidget);
  });

  testWidgets('searches the text, from match to match, and zooms', (
    tester,
  ) async {
    final id = await stored();
    await read(tester, id);

    await tester.tap(find.byTooltip('Search PDF'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextField, 'Find in PDF'), 'は');
    await tester.pump(const Duration(seconds: 1));
    expect(engine.viewers.last.searched, ['は']);
    expect(find.text('1 of 3'), findsOneWidget);
    await tester.tap(find.byTooltip('Next match'));
    await tester.pump();
    expect(find.text('2 of 3'), findsOneWidget);

    await tester.tap(find.byTooltip('Zoom in'));
    await tester.pump();
    expect(find.text('125%'), findsOneWidget);
  });

  testWidgets('selected text goes to a new card, which is tied to its page '
      'and tagged with its chapter', (tester) async {
    final id = await stored();
    await read(tester, id);
    await tester.enterText(find.widgetWithText(TextField, '1'), '5');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();

    engine.select('は marks\nthe topic');
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(TextButton, 'Question'));
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();

    expect(
      find.textContaining('は marks the topic', findRichText: true),
      findsOneWidget,
    );
    // A card is created once it has its answer too, as in the composer.
    expect(
      tester
          .widget<FilledButton>(find.widgetWithText(FilledButton, 'Create'))
          .onPressed,
      isNull,
    );
    engine.select('the topic particle');
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(TextButton, 'Answer'));
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Create'));
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(find.text('Flashcard created'), findsOneWidget);

    final cards = CardRepository(cardGateway);
    final tags = TagRepository(tagGateway);
    addTearDown(cards.dispose);
    addTearDown(tags.dispose);
    final card = (await cards.cardsOf('japanese')).single;
    expect(card.content.source, (pdfId: id, page: 5));
    expect(card.content.front.plainText, 'は marks the topic');
    expect(card.content.back.plainText, 'the topic particle');
    expect((await tags.read()).of(card.id).single.name, 'Particles');
    expect(find.text('Page 5 · 1'), findsOneWidget);
  });

  testWidgets("the page's note is written in the Notes tab and kept for "
      'that page', (tester) async {
    final id = await stored();
    await read(tester, id);

    await tester.tap(find.text('Notes'));
    await tester.pumpAndSettle();
    final editorState = tester
        .widget<AppFlowyEditor>(
          find.descendant(
            of: find.byType(HalkyonContentEditor),
            matching: find.byType(AppFlowyEditor),
          ),
        )
        .editorState;
    final transaction = editorState.transaction
      ..insertText(editorState.getNodeAtPath([0])!, 0, 'ね is a softener');
    await editorState.apply(transaction);
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();

    expect(find.text('Saved'), findsOneWidget);
    final notes = NoteRepository(noteGateway);
    addTearDown(notes.dispose);
    final note = (await notes.notesOf('japanese')).single;
    expect(note.content.source, (pdfId: id, page: 1));
    expect(note.content.body.plainText, 'ね is a softener');
  });

  testWidgets('the format bar beside a PDF ends with a screenshot button, and '
      'the card is written as in the composer, its kind chosen', (
    tester,
  ) async {
    final id = await stored();
    await read(tester, id);
    await tester.tap(find.text('Create flashcard'));
    await tester.pumpAndSettle();

    expect(find.widgetWithText(ChoiceChip, 'Vocabulary'), findsOneWidget);
    await tester.tap(find.byTooltip('Screenshot of the page'));
    await tester.pumpAndSettle();
    expect(find.text('Cancel screenshot'), findsOneWidget);
    await tester.tap(find.text('Cancel screenshot'));
    await tester.pumpAndSettle();
    expect(find.text('Cancel screenshot'), findsNothing);
  });

  testWidgets('a screenshot of a region of the page goes into the card as '
      'an image that knows its page, which a click selects', (tester) async {
    final id = await stored();
    await read(tester, id);
    await tester.tap(find.text('Create flashcard'));
    await tester.pumpAndSettle();
    final question = find.descendant(
      of: find.byType(HalkyonContentEditor).first,
      matching: find.byType(AppFlowyEditor),
    );
    await tester.tap(question);
    await tester.pump(const Duration(seconds: 1));

    await tester.tap(find.byTooltip('Insert').first);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Screenshot of the page'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Screenshot of the page'));
    await tester.pumpAndSettle();
    expect(find.text('Cancel screenshot'), findsOneWidget);

    final overlay = tester.getTopLeft(find.byType(PdfCaptureOverlay));
    await tester.dragFrom(
      overlay + const Offset(70, 100),
      const Offset(140, 200),
    );
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();

    expect(engine.rendered.single.page, 1);
    expect(
      engine.rendered.single.region.left,
      closeTo(70 / 700, 0.01),
    );
    final editorState = tester.widget<AppFlowyEditor>(question).editorState;
    final image = editorState.document.root.children.first;
    expect(image.type, 'image');
    expect(image.attributes[imagePdfKey], id);
    expect(image.attributes[imagePageKey], 1);
    expect(find.text('Screenshot saved'), findsOneWidget);

    // Taller than the field, the image lets it scroll; a click on it once
    // made the editor scroll up and down for ever.
    await tester.tap(
      find.descendant(
        of: find.byType(HalkyonContentEditor).first,
        matching: find.byType(Image),
      ),
    );
    for (var frame = 0; frame < 5; frame++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(editorState.selection?.start.path, image.path);
  });

  testWidgets('on a phone, the pages fill the screen, the panels open from '
      'the bottom', (tester) async {
    final id = await stored();
    await read(tester, id, size: const Size(412, 915));

    expect(find.text('Page 1 of 40'), findsOneWidget);
    expect(find.byTooltip('Zoom in'), findsNothing);
    await tester.tap(find.byTooltip('Expand'));
    await tester.pumpAndSettle();
    expect(find.text('Create flashcard'), findsOneWidget);
    expect(find.byTooltip('Collapse'), findsOneWidget);
  });

  testWidgets('a card made from a PDF shows its page while studied, and '
      'opens the PDF there', (tester) async {
    final id = await stored();
    final cards = CardRepository(cardGateway);
    addTearDown(cards.dispose);
    await cards.create(
      'japanese',
      CardContent(
        front: RichContent.plain('は'),
        back: RichContent.plain('topic'),
        source: (pdfId: id, page: 5),
      ),
    );
    tester.view.physicalSize = const Size(1400, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await pumpApp(
      tester,
      testDependencies(
        studysetGateway: studysets,
        pdfGateway: pdfGateway,
        assetGateway: assetGateway,
        assetFiles: files,
        cardGateway: cardGateway,
        pdfEngine: engine,
      ),
      location: RoutePaths.study('japanese'),
    );
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Grammar'));
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();

    expect(find.text('Page 5 of 40'), findsOneWidget);
  });

  testWidgets('reading on past a chapter with cards of its own suggests '
      'studying them, that chapter alone', (tester) async {
    final id = await stored();
    final cards = CardRepository(cardGateway);
    final tags = TagRepository(tagGateway);
    addTearDown(cards.dispose);
    addTearDown(tags.dispose);
    final card = await cards.create(
      'japanese',
      CardContent(
        front: RichContent.plain('か'),
        back: RichContent.plain('ka'),
        source: (pdfId: id, page: 2),
      ),
    );
    await tags.setTagsOf(card, {await tags.create('Kana')});
    await read(tester, id);
    await tester.enterText(find.widgetWithText(TextField, '1'), '4');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(find.textContaining('Finished'), findsNothing);

    await tester.tap(find.byTooltip('Next page'));
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(
      find.text('Finished “Kana” — study the card you made?'),
      findsOneWidget,
    );

    await tester.tap(find.text('Study now'));
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(find.textContaining('か', findRichText: true), findsOneWidget);
  });

  /// A Markdown file of two chapters, or of [paragraphs] paragraphs,
  /// stored before the app starts, read to [readTo].
  Future<String> storedMarkdown({int? paragraphs, int? readTo}) async {
    final assets = AssetRepository(
      assetGateway,
      FakeFileServerGateway(),
      files,
      FakeAssetSealing(),
    );
    final pdfs = fakePdfSources(pdfGateway, assets);
    addTearDown(() async {
      await pdfs.dispose();
      await assets.dispose();
    });
    final id = (await pdfs.import(
      'japanese',
      bytes: Uint8List.fromList(
        utf8.encode(
          paragraphs == null
              ? '# Kana\n\nHiragana **first**.\n\n'
                    '```\n# a line of code\n```\n\n'
                    '# Particles\n\nは marks the topic.\n'
              : [for (var i = 0; i < paragraphs; i++) 'Line $i.'].join('\n\n'),
        ),
      ),
      fileName: 'Grammar.md',
    ) as PdfImported).id;
    if (readTo != null) {
      await pdfs.reached(id, readTo);
    }
    return id;
  }

  testWidgets('a Markdown file opens formatted, read in shares, without '
      'search or zoom; its source text is a tap away', (tester) async {
    final id = await storedMarkdown();
    await read(tester, id);

    expect(find.textContaining('first', findRichText: true), findsOneWidget);
    expect(find.text('# Kana'), findsNothing);
    // It fits on the screen, so it is read to its end at once.
    expect(find.text('100%'), findsOneWidget);
    expect(await furthest(), {id: 100});
    // The chapter it ends in, as a PDF's.
    expect(find.text('Particles'), findsOneWidget);
    expect(find.byTooltip('Search PDF'), findsNothing);
    expect(find.byTooltip('Zoom in'), findsNothing);

    await tester.tap(find.byTooltip('Show the source text'));
    await tester.pumpAndSettle();
    expect(find.textContaining('**first**'), findsOneWidget);
    await tester.tap(find.byTooltip('Show it formatted'));
    await tester.pumpAndSettle();
    expect(find.textContaining('**first**'), findsNothing);
  });

  testWidgets('a long Markdown file opens where reading left off, in '
      'shares', (tester) async {
    final id = await storedMarkdown(paragraphs: 400, readTo: 51);
    await read(tester, id);

    expect(find.text('50%'), findsOneWidget);
    expect(
      find.textContaining('Line 200.', findRichText: true),
      findsOneWidget,
    );
    expect(find.textContaining('Line 0.', findRichText: true), findsNothing);
  });

  testWidgets("a PDF whose file isn't on this device says so", (tester) async {
    final id = await stored();
    files.files.clear();
    await read(tester, id);

    expect(find.textContaining("isn't on this device yet"), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);
  });

  group("a PDF this device lacks, found on the person's Jellyfin (the "
      "developer's, 27 Nov 2026)", () {
    final pdf = Uint8List.fromList(
      utf8.encode('%PDF-1.7 pages:40 chapter:1:Kana; chapter:5:Particles;'),
    );
    JellyfinItem book(String fileName, int size) => JellyfinItem(
      id: 'book-1',
      name: 'Grammar',
      kind: JellyfinItemKind.book,
      format: 'pdf',
      size: size,
      fileName: fileName,
    );
    FakeJellyfinGateway serving(JellyfinItem book, Uint8List file) =>
        FakeJellyfinGateway(
          tree: {
            'books': [
              const JellyfinItem(
                id: 'lib-books',
                name: 'Books',
                kind: JellyfinItemKind.library,
                collectionType: 'books',
              ),
            ],
            'lib-books': [book],
          },
        )..files[book.id] = file;

    testWidgets('by its name and size is offered, downloaded, checked, and '
        'opens', (tester) async {
      final id = await stored();
      files.files.clear();
      final jellyfin = serving(book('grammar.PDF', pdf.length), pdf);
      await read(tester, id, jellyfin: jellyfin);

      expect(find.text('Found on your Jellyfin'), findsOneWidget);
      await tester.tap(find.text('Download it from there'));
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();

      expect(jellyfin.downloaded, ['book-1']);
      expect(find.text('Page 1 of 40'), findsOneWidget);
    });

    testWidgets('another file of that name and size is refused, and says so', (
      tester,
    ) async {
      final id = await stored();
      files.files.clear();
      final other = Uint8List.fromList(
        utf8.encode('%PDF-1.7 pages:40 chapter:1:Kanji; chapter:5:Grammars;'),
      );
      expect(other.length, pdf.length);
      await read(
        tester,
        id,
        jellyfin: serving(book('Grammar.pdf', other.length), other),
      );

      await tester.tap(find.text('Download it from there'));
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();

      expect(find.textContaining("isn't this PDF"), findsOneWidget);
      expect(find.textContaining("isn't on this device yet"), findsOneWidget);
    });

    testWidgets('one of another size offers nothing', (
      tester,
    ) async {
      final id = await stored();
      files.files.clear();
      await read(
        tester,
        id,
        jellyfin: serving(book('Grammar.pdf', pdf.length + 1), pdf),
      );
      expect(find.text('Found on your Jellyfin'), findsNothing);
    });

    testWidgets('without a Jellyfin, nothing is offered', (tester) async {
      final id = await stored();
      files.files.clear();
      await read(tester, id);
      expect(find.text('Found on your Jellyfin'), findsNothing);
    });
  });
}
