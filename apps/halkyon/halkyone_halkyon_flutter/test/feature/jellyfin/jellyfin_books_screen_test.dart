import 'dart:convert';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:flutter/gestures.dart' show PointerDeviceKind;
import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:halkyone_halkyon_core/feature/jellyfin/model/jellyfin.dart';
import 'package:halkyone_halkyon_core/feature/studyset/data/studyset_payload.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset_content.dart';
import 'package:halkyone_halkyon_core/testing.dart';
import 'package:halkyone_halkyon_flutter/src/core/router/route_paths.dart';
import 'package:halkyone_halkyon_flutter/src/feature/explore/model/explore_studyset.dart';
import 'package:halkyone_halkyon_flutter/src/feature/jellyfin/widget/cover_card.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/fake_explore_gateway.dart';
import '../../support/fake_jellyfin.dart';
import '../../support/fake_pdf_engine.dart';
import '../../support/pump_app.dart';
import '../../support/sample_episode.dart';
import '../../support/test_dependencies.dart';

/// Books from Jellyfin (Halkyon's ADR 0048): the Library's button and a
/// studyset's + menu leading to them (D1), what Halkyon can't open dimmed
/// (D3), reading one alone (D4) and adding it (D5).
void main() {
  const library = JellyfinItem(
    id: 'lib-books',
    name: 'Books',
    kind: JellyfinItemKind.library,
    collectionType: 'books',
  );
  const genki = JellyfinItem(
    id: 'book-pdf',
    name: 'Genki I',
    kind: JellyfinItemKind.book,
    format: 'pdf',
    size: 4800000,
  );
  const novel = JellyfinItem(
    id: 'book-epub',
    name: 'Norwegian Wood',
    kind: JellyfinItemKind.book,
    format: 'epub',
  );

  late FakeJellyfinGateway jellyfin;
  late FakePdfSourceGateway pdfs;
  late FakeExploreGateway explore;

  setUp(() {
    jellyfin = FakeJellyfinGateway(
      tree: {
        'books': [library],
        'lib-books': [genki, novel],
      },
    )..files['book-pdf'] = Uint8List.fromList(utf8.encode('%PDF- pages:3'));
    pdfs = FakePdfSourceGateway();
    explore = FakeExploreGateway();
  });

  /// What a book's, folder's or library's card says below its cover.
  Finder card(String title) => find.byWidgetPredicate(
    (widget) => widget is Text && widget.data == title && widget.maxLines == 2,
    description: 'card "$title"',
  );

  Finder chip(String label) => find.widgetWithText(FilterChip, label);

  Future<void> show(
    WidgetTester tester,
    String location, {
    bool signedIn = true,
    Size size = const Size(1200, 1400),
    FakePdfEngine? pdfEngine,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final studysets = FakeStudysetGateway()
      ..receiveRemoteChange(
        'japanese',
        encodeStudysetPayload(
          StudysetContent(title: 'Japanese', description: RichContent.empty()),
        ),
      );
    await pumpApp(
      tester,
      testDependencies(
        studysetGateway: studysets,
        jellyfinGateway: jellyfin,
        jellyfinStore: signedIn ? signedInJellyfin() : MemoryJellyfinStore(),
        pdfGateway: pdfs,
        pdfEngine: pdfEngine,
        exploreGateway: explore,
      ),
      location: location,
    );
    await tester.pumpAndSettle();
  }

  testWidgets('the Library offers Jellyfin once the device has an account '
      'there; a server of books alone opens them', (tester) async {
    await show(tester, RoutePaths.library);
    await tester.tap(find.byTooltip('Jellyfin'));
    await tester.pumpAndSettle();

    // The one library there is, skipped.
    expect(card('Genki I'), findsOneWidget);
    expect(card('Books'), findsNothing);
  });

  testWidgets('several libraries are chosen from first; a folder alone in '
      'one is skipped', (tester) async {
    const comics = JellyfinItem(
      id: 'lib-comics',
      name: 'Comics',
      kind: JellyfinItemKind.library,
      collectionType: 'books',
    );
    const shelf = JellyfinItem(
      id: 'folder-1',
      name: 'Shelf',
      kind: JellyfinItemKind.folder,
    );
    jellyfin = FakeJellyfinGateway(
      tree: {
        'books': [library, comics],
        'lib-books': [shelf],
        'folder-1': [genki, novel],
      },
    );
    await show(tester, RoutePaths.books());
    expect(card('Comics'), findsOneWidget);

    await tester.tap(card('Books'));
    await tester.pumpAndSettle();
    expect(card('Shelf'), findsNothing);
    expect(card('Genki I'), findsOneWidget);
  });

  testWidgets('a tap shows what is known of a book', (tester) async {
    jellyfin = FakeJellyfinGateway(
      tree: {
        'books': [library],
        'lib-books': [
          const JellyfinItem(
            id: 'maps',
            name: 'Maps - Ann Lee et al. [ISBN-9780306406157]',
            kind: JellyfinItemKind.book,
            format: 'pdf',
            size: 4800000,
            publishers: ['North'],
            genres: ['Geography'],
            year: 2021,
            overview: 'How maps are made.',
          ),
        ],
      },
    );
    await show(tester, RoutePaths.books());
    final tile = find.ancestor(
      of: find.text('Maps'),
      matching: find.byType(CoverCard),
    );
    expect(
      find.descendant(of: tile, matching: find.text('Ann Lee and others')),
      findsWidgets,
    );
    expect(find.textContaining('9780306406157'), findsNothing);

    await tester.tap(card('Maps'));
    await tester.pumpAndSettle();
    expect(find.text('North · 2021'), findsOneWidget);
    expect(find.text('Geography'), findsOneWidget);
    expect(find.text('PDF · 4.8 MB'), findsOneWidget);
    expect(find.text('ISBN 9780306406157'), findsOneWidget);
    expect(find.text('How maps are made.'), findsOneWidget);
    expect(find.text('Add to a studyset'), findsOneWidget);
    expect(find.text('Read'), findsOneWidget);
  });

  // The developer's feedback of 18 Dec 2026.
  testWidgets('the books come in as a wave', (tester) async {
    jellyfin = FakeJellyfinGateway(
      tree: {
        'books': [library],
        'lib-books': [genki, novel],
      },
    );
    await show(tester, RoutePaths.books());
    expect(
      find.ancestor(
        of: card('Genki I'),
        matching: find.byType(StaggeredEntrance),
      ),
      findsOneWidget,
    );
  });

  // The developer's feedback of 18 Dec 2026: as a profile's picture.
  testWidgets("a tap on a book's cover in its sheet shows it over the whole "
      'window, which a tap closes', (tester) async {
    jellyfin = FakeJellyfinGateway(
      tree: {
        'books': [library],
        'lib-books': [
          const JellyfinItem(
            id: 'maps',
            name: 'Maps',
            kind: JellyfinItemKind.book,
            format: 'pdf',
            hasImage: true,
          ),
        ],
      },
    );
    await show(tester, RoutePaths.books());
    await tester.tap(card('Maps'));
    await tester.pumpAndSettle();
    expect(find.byType(InteractiveViewer), findsNothing);

    final cover = find.byWidgetPredicate(
      (widget) => widget is Hero && widget.tag == ('cover', 'maps'),
    );
    await tester.tap(cover);
    await tester.pumpAndSettle();
    expect(find.byType(InteractiveViewer), findsOneWidget);

    await tester.tap(find.byType(InteractiveViewer));
    await tester.pumpAndSettle();
    expect(find.byType(InteractiveViewer), findsNothing);
    expect(find.text('Read'), findsOneWidget, reason: 'back on its sheet');
  });

  testWidgets('a mouse over a book shows its details and what can be done '
      'with it on its cover', (tester) async {
    await show(tester, RoutePaths.books());
    expect(find.byTooltip('Read'), findsNothing);

    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    addTearDown(mouse.removePointer);
    await mouse.addPointer(location: Offset.zero);
    await mouse.moveTo(tester.getCenter(card('Genki I')));
    await tester.pumpAndSettle();

    expect(find.text('PDF · 4.8 MB'), findsOneWidget);
    expect(find.byTooltip('Read'), findsOneWidget);
    expect(find.byTooltip('Add to a studyset'), findsOneWidget);
  });

  testWidgets('the search and the filters look through every folder, on the '
      'device, and offer only what the books have', (tester) async {
    const shelf = JellyfinItem(
      id: 'folder-1',
      name: 'Shelf',
      kind: JellyfinItemKind.folder,
    );
    jellyfin = FakeJellyfinGateway(
      tree: {
        'books': [library],
        'lib-books': [shelf, genki],
        'folder-1': [
          novel,
          const JellyfinItem(
            id: 'maps',
            name: 'Maps - Ann Lee [ISBN-9780306406157]',
            kind: JellyfinItemKind.book,
            format: 'pdf',
          ),
        ],
      },
    );
    await show(tester, RoutePaths.books());
    expect(card('Shelf'), findsOneWidget);
    expect(card('Maps'), findsNothing);
    expect(chip('Publisher'), findsNothing);
    expect(chip('Genre'), findsNothing);

    // The search grows out of the app bar's button (the developer's list of
    // 17 Dec 2026).
    await tester.tap(find.byTooltip('Search'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'ann');
    await tester.pumpAndSettle();
    expect(card('Maps'), findsOneWidget);
    expect(card('Genki I'), findsNothing);
    expect(card('Shelf'), findsNothing);

    await tester.enterText(find.byType(TextField), '978-0306');
    await tester.pumpAndSettle();
    expect(card('Maps'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'zebra');
    await tester.pumpAndSettle();
    expect(find.text('No books match.'), findsOneWidget);
    await tester.tap(find.byTooltip('Close search'));
    await tester.pumpAndSettle();

    await tester.tap(chip('Format'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(CheckboxListTile, 'EPUB'));
    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();
    expect(card('Norwegian Wood'), findsOneWidget);
    expect(card('Genki I'), findsNothing);
    expect(tester.widget<FilterChip>(chip('EPUB')).selected, isTrue);

    await tester.tap(chip('Readable here'));
    await tester.pumpAndSettle();
    expect(find.text('No books match.'), findsOneWidget);
    await tester.tap(find.text('Clear search & filters'));
    await tester.pumpAndSettle();
    expect(card('Shelf'), findsOneWidget);
  });

  testWidgets('a book begun on this device comes first, to read on', (
    tester,
  ) async {
    await show(tester, RoutePaths.books());
    expect(find.text('Continue reading'), findsNothing);

    await tester.tap(card('Genki I'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Read'));
    await tester.pumpAndSettle();
    expect(find.text('Page 1 of 3'), findsOneWidget);
    await tester.tap(find.byTooltip('Next page'));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(LucideIcons.arrowLeft).first);
    await tester.pumpAndSettle();

    expect(find.text('Continue reading'), findsOneWidget);
    expect(find.text('All books'), findsOneWidget);
    expect(card('Genki I'), findsNWidgets(2));
  });

  testWidgets('every book has a cover of its own, from a phone to a wide '
      'window', (tester) async {
    for (final size in const [Size(390, 800), Size(1920, 1080)]) {
      await show(tester, RoutePaths.books(), size: size);
      final cover = tester.getRect(find.byType(ItemCover).first);
      expect(cover.height / cover.width, closeTo(1.5, 0.01));
      expect(cover.width, inInclusiveRange(130, 215));
      expect(find.byType(ItemCover), findsNWidgets(2));
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('without a Jellyfin account, the Library offers no books', (
    tester,
  ) async {
    await show(tester, RoutePaths.library, signedIn: false);

    expect(find.byTooltip('Jellyfin'), findsNothing);
  });

  testWidgets("a format Halkyon can't open is listed, dimmed, saying so, "
      'and opens nothing', (tester) async {
    await show(tester, RoutePaths.books(parentId: 'lib-books', name: 'Books'));

    expect(find.text("Halkyon can't open EPUB files yet"), findsOneWidget);
    expect(
      tester
          .widget<CoverCard>(
            find.ancestor(
              of: card('Norwegian Wood'),
              matching: find.byType(CoverCard),
            ),
          )
          .dimmed,
      isTrue,
    );
    await tester.tap(card('Norwegian Wood'));
    await tester.pumpAndSettle();
    expect(find.text('Read'), findsNothing);
    expect(find.text('Add to a studyset'), findsNothing);
    expect(jellyfin.downloaded, isEmpty);
  });

  testWidgets("a studyset's + sheet leads to the books, and a book added "
      'from there becomes a file of that studyset', (tester) async {
    await show(tester, RoutePaths.studyset('japanese'));
    await tester.tap(find.text('Add material'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('From Jellyfin'));
    await tester.pumpAndSettle();
    await tester.tap(card('Genki I'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add to this studyset'));
    await tester.pumpAndSettle();

    expect(find.text('Added "Genki I".'), findsOneWidget);
    final added = await pdfs.sources(studysetId: 'japanese');
    expect(added, hasLength(1));
    expect(jellyfin.downloaded, ['book-pdf']);
  });

  testWidgets('a book read alone keeps its page, and is added from the '
      'reader to a studyset picked there, at that page, without downloading '
      'it again', (tester) async {
    await show(tester, RoutePaths.readBook('book-pdf'));
    expect(find.byTooltip('Genki I'), findsOneWidget);
    expect(find.text('Page 1 of 3'), findsOneWidget);

    await tester.tap(find.byTooltip('Add to a studyset'));
    await tester.pumpAndSettle();
    expect(find.text('Add to which studyset?'), findsOneWidget);
    await tester.tap(find.text('Japanese'));
    await tester.pumpAndSettle();

    final added = await pdfs.sources(studysetId: 'japanese');
    expect(added, hasLength(1));
    // The page shown while reading alone is where the PDF's reading stands.
    expect(
      pdfs.readingRows.where((row) => row.pdfSourceId == added.single.id),
      isNotEmpty,
    );
    expect(jellyfin.downloaded, ['book-pdf']);
  });

  testWidgets('a book read alone offers no flashcard or note for the text '
      'selected in it', (tester) async {
    final engine = FakePdfEngine();
    await show(tester, RoutePaths.readBook('book-pdf'), pdfEngine: engine);

    engine.select('は marks the topic');
    await tester.pumpAndSettle();

    expect(find.widgetWithText(TextButton, 'Question'), findsNothing);
    expect(find.widgetWithText(TextButton, 'Answer'), findsNothing);
  });

  testWidgets('an account that may not download is told so', (tester) async {
    jellyfin.files.clear();

    await show(tester, RoutePaths.readBook('book-pdf'));

    expect(
      find.textContaining('may not download files'),
      findsOneWidget,
    );
  });

  testWidgets('a book added is marked with its studyset, and one a release '
      'on Explore holds with that, once downloaded here', (tester) async {
    explore.onExplore.add(
      PublishedFileOnExplore(
        sha256: sha256.convert(jellyfin.files['book-pdf']!).toString(),
        publicId: 'pub-1',
        title: 'Genki, chapter by chapter',
        version: 1,
      ),
    );
    await show(tester, RoutePaths.books(parentId: 'lib-books', name: 'Books'));
    // Never downloaded here, so nothing is known of it.
    expect(find.textContaining('On Explore'), findsNothing);

    await tester.tap(card('Genki I'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add to a studyset'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Japanese'));
    await tester.pumpAndSettle();

    // The card says the first; its details both.
    expect(find.text('In Japanese'), findsOneWidget);
    await tester.tap(card('Genki I'));
    await tester.pumpAndSettle();
    expect(find.text('In Japanese'), findsNWidgets(2));
    expect(
      find.text('On Explore: Genki, chapter by chapter'),
      findsOneWidget,
    );
  });
}
