import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_halkyon_core/feature/studyset/data/studyset_payload.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset_content.dart';
import 'package:halkyone_halkyon_core/testing.dart';
import 'package:halkyone_halkyon_flutter/src/core/router/route_paths.dart';
import 'package:halkyone_halkyon_flutter/src/feature/archive/data/archive_importer.dart';
import 'package:halkyone_halkyon_flutter/src/feature/archive/data/archive_reader.dart';
import 'package:material_ui/material_ui.dart';

import '../../../support/fake_file_saver.dart';
import '../../../support/pump_app.dart';
import '../../../support/test_dependencies.dart';

void main() {
  testWidgets("Settings' Export library keeps every top-level studyset in "
      'one archive, named by the day, and says how many (ADR 0055, D11)', (
    tester,
  ) async {
    final studysets = FakeStudysetGateway()
      ..receiveRemoteChange(
        'japanese',
        encodeStudysetPayload(StudysetContent.titled('Japanese')),
      )
      ..receiveRemoteChange(
        'korean',
        encodeStudysetPayload(StudysetContent.titled('Korean')),
      );
    final saver = FakeFileSaver();
    tester.view.physicalSize = const Size(1200, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await withClock(Clock.fixed(DateTime(2026, 11, 20, 9)), () async {
      await pumpApp(
        tester,
        testDependencies(studysetGateway: studysets, fileSaver: saver),
        location: RoutePaths.settings,
      );
      await tester.scrollUntilVisible(
        find.text('Export library'),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('Export library'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Export'));
      await tester.pumpAndSettle();
    });

    final saved = saver.saved.single;
    expect(saved.name, 'Halkyon 2026-11-20.zip');
    expect(
      [for (final archive in readArchives(saved.bytes)) archiveTitle(archive)],
      unorderedEquals(['Japanese', 'Korean']),
    );
    expect(
      find.text('Exported 2 studysets as one archive (.zip).'),
      findsOneWidget,
    );
  });

  testWidgets("the Library's options export it too, below Import (the "
      "developer's, 21 Nov 2026)", (tester) async {
    final studysets = FakeStudysetGateway()
      ..receiveRemoteChange(
        'japanese',
        encodeStudysetPayload(StudysetContent.titled('Japanese')),
      );
    final saver = FakeFileSaver();
    tester.view.physicalSize = const Size(1200, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await pumpApp(
      tester,
      testDependencies(studysetGateway: studysets, fileSaver: saver),
      location: RoutePaths.library,
    );
    await tester.tap(find.byTooltip('Library options'));
    await tester.pumpAndSettle();
    expect(
      tester.getTopLeft(find.text('Export library')).dy,
      greaterThan(tester.getTopLeft(find.text('Import')).dy),
    );
    await tester.tap(find.text('Export library'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Export'));
    await tester.pumpAndSettle();

    expect(
      [
        for (final archive in readArchives(saver.saved.single.bytes))
          archiveTitle(archive),
      ],
      ['Japanese'],
    );
  });
}
