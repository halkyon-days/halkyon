import 'dart:convert';
import 'dart:typed_data';

import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_app/testing.dart'
    show FakeFileServerGateway, MemoryFileCache;
import 'package:halkyone_halkyon_core/core/asset/data/asset_repository.dart';
import 'package:halkyone_halkyon_core/feature/pdf_source/data/pdf_source_repository.dart';
import 'package:halkyone_halkyon_core/feature/pdf_source/model/pdf_source.dart';
import 'package:halkyone_halkyon_core/feature/studyset/data/studyset_payload.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset_content.dart';
import 'package:halkyone_halkyon_core/testing.dart';
import 'package:halkyone_halkyon_flutter/src/core/router/route_paths.dart';
import 'package:material_ui/material_ui.dart';

import '../../../support/pump_app.dart';
import '../../../support/test_dependencies.dart';

void main() {
  late FakePdfSourceGateway pdfGateway;
  late FakeAssetGateway assetGateway;

  setUp(() {
    pdfGateway = FakePdfSourceGateway();
    assetGateway = FakeAssetGateway();
  });

  Future<PdfSourceRepository> repository() async {
    final assets = AssetRepository(
      assetGateway,
      FakeFileServerGateway(),
      MemoryFileCache(),
      FakeAssetSealing(),
    );
    final pdfs = fakePdfSources(pdfGateway, assets);
    addTearDown(() async {
      await pdfs.dispose();
      await assets.dispose();
    });
    return pdfs;
  }

  Future<String> withDeadline(
    PdfSourceRepository pdfs,
    String title,
    ReadingDeadline deadline,
  ) async {
    final id = (await pdfs.import(
      'japanese',
      bytes: Uint8List.fromList(utf8.encode('%PDF-1.7 $title')),
      fileName: '$title.pdf',
    ) as PdfImported).id;
    await pdfs.setDeadline(id, deadline);
    return id;
  }

  Future<void> showHome(WidgetTester tester, {String? location}) async {
    tester.view.physicalSize = const Size(1200, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await pumpApp(
      tester,
      testDependencies(
        studysetGateway: FakeStudysetGateway()
          ..receiveRemoteChange(
            'japanese',
            encodeStudysetPayload(StudysetContent.titled('Japanese')),
          ),
        pdfGateway: pdfGateway,
        assetGateway: assetGateway,
      ),
      location: location ?? RoutePaths.home,
    );
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
  }

  testWidgets("Home lists the deadlines running, with today's page, and "
      'those to come; a tap shows them on the timeline', (tester) async {
    await withClock(Clock.fixed(DateTime(2026, 10, 3, 9)), () async {
      final pdfs = await repository();
      final grammar = await withDeadline(
        pdfs,
        'Grammar',
        const ReadingDeadline(
          targetPage: 100,
          due: (year: 2026, month: 10, day: 12),
        ),
      );
      await pdfs.reached(grammar, 40);
      await withDeadline(
        pdfs,
        'Kanji',
        const ReadingDeadline(
          targetPage: 50,
          due: (year: 2026, month: 11, day: 30),
          start: (year: 2026, month: 10, day: 10),
        ),
      );

      await showHome(tester);

      expect(find.text('Reading deadlines'), findsOneWidget);
      expect(find.text('p.40/100 · 10 days left'), findsOneWidget);
      expect(find.text('to p.46 today'), findsOneWidget);
      expect(find.text('Starts in 7 days'), findsOneWidget);

      await tester.tap(find.text('Reading deadlines'));
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      expect(find.text('Reading timeline'), findsOneWidget);
      expect(find.text('p.40/100'), findsOneWidget);
      expect(find.text('Kanji'), findsOneWidget);
    });
  });

  testWidgets('Home shows no deadlines card without any', (tester) async {
    await showHome(tester);

    expect(find.text('Reading deadlines'), findsNothing);
  });
}
