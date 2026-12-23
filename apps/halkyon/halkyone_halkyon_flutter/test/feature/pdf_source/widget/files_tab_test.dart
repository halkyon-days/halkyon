import 'dart:convert';

import 'package:clock/clock.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_app/testing.dart';
import 'package:halkyone_halkyon_core/core/asset/data/asset_repository.dart';
import 'package:halkyone_halkyon_core/feature/pdf_source/data/pdf_source_repository.dart';
import 'package:halkyone_halkyon_core/feature/pdf_source/model/pdf_source.dart';
import 'package:halkyone_halkyon_core/feature/studyset/data/studyset_payload.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset_content.dart';
import 'package:halkyone_halkyon_core/testing.dart';
import 'package:halkyone_halkyon_flutter/src/core/router/route_paths.dart';
import 'package:halkyone_halkyon_flutter/src/feature/studyset/bloc/content_tab_cubit.dart';
import 'package:material_ui/material_ui.dart';

import '../../../support/pump_app.dart';
import '../../../support/test_dependencies.dart';

Uint8List pdf(String text) => Uint8List.fromList(utf8.encode('%PDF-1.7 $text'));

void main() {
  late FakeStudysetGateway studysets;
  late FakePdfSourceGateway pdfGateway;
  late FakeAssetGateway assetGateway;
  late FakeFilePicker files;
  late MemoryFileCache cache;

  setUp(() {
    studysets = FakeStudysetGateway()
      ..receiveRemoteChange(
        'japanese',
        encodeStudysetPayload(StudysetContent.titled('Japanese')),
      );
    pdfGateway = FakePdfSourceGateway();
    assetGateway = FakeAssetGateway();
    files = FakeFilePicker();
    cache = MemoryFileCache();
  });

  /// A repository of the test's own on the app's fake gateways, to store
  /// PDFs before the app reads them.
  PdfSourceRepository repository() {
    final assets = AssetRepository(
      assetGateway,
      FakeFileServerGateway(),
      cache,
      FakeAssetSealing(),
    );
    final pdfs = fakePdfSources(pdfGateway, assets);
    addTearDown(() async {
      await pdfs.dispose();
      await assets.dispose();
    });
    return pdfs;
  }

  Future<void> showApp(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1200, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await pumpApp(
      tester,
      testDependencies(
        studysetGateway: studysets,
        pdfGateway: pdfGateway,
        assetGateway: assetGateway,
        assetFiles: cache,
        files: files,
      ),
      location: RoutePaths.studyset('japanese'),
    );
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
  }

  /// A menu item acts in the frame after its menu closes.
  Future<void> choose(WidgetTester tester, String item) async {
    await tester.tap(find.text(item));
    await tester.pump();
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
  }

  Future<void> upload(WidgetTester tester, String name, Uint8List bytes) async {
    files.next = (name: name, bytes: bytes);
    await tester.tap(find.text('Add material'));
    await tester.pumpAndSettle();
    await choose(tester, 'Upload a file');
  }

  testWidgets('a PDF uploaded from Add material shows in Files, titled by '
      'its name', (tester) async {
    await showApp(tester);

    await upload(tester, 'Grammar Guide.pdf', pdf('grammar'));

    expect(files.asked.single, ['pdf', 'md', 'markdown']);
    expect(find.text('Added "Grammar Guide".'), findsOneWidget);
    expect(shownPart(tester), StudysetPart.material);
    expect(find.text('Grammar Guide'), findsOneWidget);
  });

  testWidgets('a file the studyset holds already asks first; a copy is added '
      'only when asked for', (tester) async {
    await repository().import(
      'japanese',
      bytes: pdf('grammar'),
      fileName: 'Grammar.pdf',
    );
    await showApp(tester);

    await upload(tester, 'Copy.pdf', pdf('grammar'));
    expect(find.text('PDF already here'), findsOneWidget);
    await tester.tap(find.text('Keep the one there'));
    await tester.pumpAndSettle();
    expect(await pdfGateway.sources(), hasLength(1));

    await upload(tester, 'Copy.pdf', pdf('grammar'));
    await tester.tap(find.text('Add a copy'));
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(await pdfGateway.sources(), hasLength(2));
    expect(find.text('Copy'), findsOneWidget);
  });

  testWidgets("a file that isn't a PDF is refused, and says so", (
    tester,
  ) async {
    await showApp(tester);

    await upload(tester, 'notes.pdf', Uint8List.fromList(utf8.encode('text')));

    expect(find.text("This file isn't a PDF."), findsOneWidget);
    expect(await pdfGateway.sources(), isEmpty);
  });

  testWidgets('a row shows its pages, how far it is read and its deadline; '
      'a studyset of PDFs only opens on them', (tester) async {
    final pdfs = repository();
    final id = (await pdfs.import(
      'japanese',
      bytes: pdf('grammar'),
      fileName: 'Grammar.pdf',
    ) as PdfImported).id;
    await pdfs.setPageCount(id, 240);
    await pdfs.reached(id, 60);
    await pdfs.setDeadline(
      id,
      const ReadingDeadline(
        targetPage: 120,
        due: (year: 2026, month: 10, day: 12),
      ),
    );

    await withClock(Clock.fixed(DateTime(2026, 10, 3, 9)), () async {
      await showApp(tester);
    });

    expect(shownPart(tester), StudysetPart.material);
    expect(find.textContaining('240 pages'), findsOneWidget);
    expect(find.text('25% read'), findsOneWidget);
    expect(find.text('6/day to reach page 120 in 10 days'), findsOneWidget);
  });

  testWidgets('a web source shows with its address, opens it in the '
      "browser, and offers nothing a file's pages need (Halkyon's ADR 0047, "
      'D3)', (tester) async {
    final opened = <String>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/url_launcher'),
      (call) async {
        if (call.method == 'launch') {
          opened.add((call.arguments as Map)['url'] as String);
        }
        return true;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        const MethodChannel('plugins.flutter.io/url_launcher'),
        null,
      ),
    );
    await repository().add(
      'japanese',
      PdfSourceContent.web(
        title: 'Learning Go',
        address: 'https://example.org/go/',
      ),
    );

    await showApp(tester);
    expect(find.text('Learning Go'), findsOneWidget);
    expect(find.text('example.org/go/'), findsOneWidget);

    await tester.tap(find.text('Learning Go'));
    await tester.pumpAndSettle();
    expect(opened, ['https://example.org/go/']);

    await tester.longPress(find.text('Learning Go'));
    await tester.pumpAndSettle();
    expect(find.text('Rename'), findsOneWidget);
    expect(find.text('Set reading deadline'), findsNothing);
  });

  testWidgets('sorts by name from the Sort menu, in the row of the tabs', (
    tester,
  ) async {
    final pdfs = repository();
    for (final name in ['b', 'c', 'a']) {
      await pdfs.import('japanese', bytes: pdf(name), fileName: '$name.pdf');
    }
    await showApp(tester);
    double top(String title) => tester.getTopLeft(find.text(title)).dy;
    // In the person's own order by default: as added, until reordered.
    expect(top('b'), lessThan(top('c')));
    expect(top('c'), lessThan(top('a')));
    final sort = find.byTooltip('Sort').hitTestable();
    expect(
      tester.getCenter(sort).dy,
      moreOrLessEquals(tester.getCenter(find.byType(TabBar)).dy, epsilon: 4),
    );

    await tester.tap(sort);
    await tester.pumpAndSettle();
    await choose(tester, 'Name (A–Z)');

    expect(top('a'), lessThan(top('b')));
    expect(top('b'), lessThan(top('c')));
  });

  testWidgets('Reorder beside the files shows the custom order, whatever the '
      'files were sorted by, and drags a file elsewhere in it, until '
      'Done', (tester) async {
    final pdfs = repository();
    for (final name in ['b', 'a']) {
      await pdfs.import('japanese', bytes: pdf(name), fileName: '$name.pdf');
    }
    await showApp(tester);
    await tester.tap(find.byTooltip('Sort').hitTestable());
    await tester.pumpAndSettle();
    await choose(tester, 'Name (A–Z)');
    double top(String title) => tester.getTopLeft(find.text(title)).dy;
    expect(top('a'), lessThan(top('b')));

    // With its word where there is room, else its icon.
    final reorder = find.text('Reorder').hitTestable();
    await tester.tap(
      reorder.evaluate().isNotEmpty
          ? reorder
          : find.byTooltip('Reorder files').hitTestable(),
    );
    await tester.pumpAndSettle();
    expect(find.byTooltip('Drag to reorder'), findsNWidgets(2));
    expect(find.byTooltip('Sort').hitTestable(), findsNothing);
    expect(top('b'), lessThan(top('a')));

    // The first file, dragged below the second.
    final row = tester.getSize(find.widgetWithText(ListTile, 'b'));
    final drag = await tester.startGesture(
      tester.getCenter(find.byTooltip('Drag to reorder').first),
    );
    for (var step = 0; step < 6; step++) {
      await drag.moveBy(Offset(0, row.height * 1.5 / 6));
      await tester.pump(const Duration(milliseconds: 50));
    }
    await drag.up();
    await tester.pumpAndSettle();
    expect(
      [
        for (final source in await pdfs.sourcesOf('japanese'))
          source.content.title,
      ],
      ['a', 'b'],
    );

    final done = find.text('Done').hitTestable();
    await tester.tap(
      done.evaluate().isNotEmpty ? done : find.byTooltip('Done').hitTestable(),
    );
    await tester.pumpAndSettle();
    expect(find.byTooltip('Drag to reorder'), findsNothing);
    expect(find.byTooltip('Sort').hitTestable(), findsOneWidget);
    expect(top('a'), lessThan(top('b')));
  });

  testWidgets('renames, and deletes with a moment to undo', (tester) async {
    await repository().import(
      'japanese',
      bytes: pdf('kana'),
      fileName: 'kana.pdf',
    );
    await showApp(tester);

    await tester.tap(find.byTooltip('Actions'));
    await tester.pumpAndSettle();
    await choose(tester, 'Rename');
    await tester.enterText(find.byType(TextField), 'Hiragana');
    await tester.tap(find.text('Save'));
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(find.text('Hiragana'), findsOneWidget);

    await tester.tap(find.byTooltip('Actions'));
    await tester.pumpAndSettle();
    await choose(tester, 'Delete');
    await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(find.text('Hiragana'), findsNothing);
    expect(find.text('PDF deleted'), findsOneWidget);

    await tester.tap(find.text('Undo'));
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(find.text('Hiragana'), findsOneWidget);
    expect(pdfGateway.deletions, isEmpty);
  });

  testWidgets("a PDF's More info shows its ids and its file, as other "
      "things' More info does", (tester) async {
    await repository().import(
      'japanese',
      bytes: pdf('kana'),
      fileName: 'kana.pdf',
    );
    await showApp(tester);

    await tester.tap(find.byTooltip('Actions'));
    await tester.pumpAndSettle();
    await choose(tester, 'More info');

    expect(find.text('Item ID'), findsOneWidget);
    expect(find.text('japanese'), findsOneWidget);
    expect(find.text('File'), findsOneWidget);
    expect(find.text('kana.pdf'), findsOneWidget);
    expect(find.text('Pages'), findsOneWidget);
  });

  testWidgets('a deadline may be to finish a chapter, read from the PDF', (
    tester,
  ) async {
    final pdfs = repository();
    final id = (await pdfs.import(
      'japanese',
      bytes: pdf('pages:40 chapter:1:Kana; chapter:5:Particles;'),
      fileName: 'g.pdf',
    ) as PdfImported).id;
    await pdfs.setPageCount(id, 40);
    await showApp(tester);

    await tester.tap(find.byTooltip('Actions'));
    await tester.pumpAndSettle();
    await choose(tester, 'Set reading deadline');
    await tester.tap(find.text('Or finish a chapter'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Kana  ·  to p.4').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save deadline'));
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();

    expect((await pdfs.byId(id))!.content.deadline!.targetPage, 4);
  });

  testWidgets('a deadline set from the row shows its pace', (tester) async {
    final pdfs = repository();
    final id = (await pdfs.import(
      'japanese',
      bytes: pdf('k'),
      fileName: 'k.pdf',
    ) as PdfImported).id;
    await pdfs.setPageCount(id, 40);
    await showApp(tester);

    await tester.tap(find.byTooltip('Actions'));
    await tester.pumpAndSettle();
    await choose(tester, 'Set reading deadline');
    expect(find.text('Reach page (of 40)'), findsOneWidget);
    await tester.tap(find.text('Save deadline'));
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();

    final deadline = (await pdfs.byId(id))!.content.deadline!;
    expect(deadline.targetPage, 40);
    expect(find.textContaining('/day to reach page 40'), findsOneWidget);
  });
}
