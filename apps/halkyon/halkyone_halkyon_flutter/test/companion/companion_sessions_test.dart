import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_core/halkyone_core.dart';
import 'package:halkyone_halkyon_core/feature/studyset/data/studyset_payload.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset_content.dart';
import 'package:halkyone_halkyon_core/testing.dart';
import 'package:halkyone_halkyon_flutter/src/app/halkyon_frame.dart';
import 'package:halkyone_halkyon_flutter/src/companion/data/web_app_address.dart';
import 'package:halkyone_halkyon_flutter/src/companion/widget/companion_sessions.dart';
import 'package:material_ui/material_ui.dart';

import '../support/fake_sent_passages.dart';
import '../support/test_dependencies.dart';

/// The reading companion's sidebar (Halkyon's ADR 0047, D13): the person's
/// studysets to choose the one they read for, kept on this browser, and
/// Settings' Sync card and account behind the cogs; never the whole app.
void main() {
  late FakeStudysetGateway studysets;
  late MemoryDocumentShelf shelf;

  setUp(() {
    shelf = MemoryDocumentShelf();
    studysets = FakeStudysetGateway()
      ..receiveRemoteChange(
        'japanese',
        encodeStudysetPayload(StudysetContent.titled('Japanese')),
      )
      ..receiveRemoteChange(
        'n3',
        encodeStudysetPayload(StudysetContent.titled('JLPT N3')),
        parentId: 'japanese',
      )
      ..receiveRemoteChange(
        'statistics',
        encodeStudysetPayload(StudysetContent.titled('Statistics')),
      );
  });

  Future<void> pumpCompanion(
    WidgetTester tester, {
    SyncOnce? syncOnce,
    bool syncedBefore = true,
    String? webApp,
  }) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      AppFrameScope(
        frame: halkyonFrame,
        child: AppScope(
          dependencies: testDependencies(
            studysetGateway: studysets,
            chosenStudyset: shelf.document('companion.json'),
            syncOnce: syncOnce,
            syncedBefore: syncedBefore,
            webAppAddress: WebAppAddress(() async => webApp),
          ),
          child: CompanionSessions(sent: FakeSentPassages()),
        ),
      ),
    );
    if (syncOnce == null) {
      await tester.pumpAndSettle();
    } else {
      // A sync still running keeps its indicator moving: no settling.
      for (var i = 0; i < 5; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
    }
  }

  List<String> catchLaunches(WidgetTester tester) {
    final opened = <String>[];
    const channel = MethodChannel('plugins.flutter.io/url_launcher');
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, (
      call,
    ) async {
      if (call.method == 'launch') {
        opened.add((call.arguments as Map)['url'] as String);
      }
      return true;
    });
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        channel,
        null,
      ),
    );
    return opened;
  }

  testWidgets('Open in the web app opens the chosen studyset there, in a tab '
      "of its own (Halkyon's ADR 0047, D18, P4)", (tester) async {
    final opened = catchLaunches(tester);
    await shelf.document('companion.json').write('{"studyset":"n3"}');
    await pumpCompanion(tester, webApp: 'https://app.example.org');

    await tester.tap(find.byTooltip('Open in the web app'));
    await tester.pumpAndSettle();

    expect(opened, ['https://app.example.org/#/library/studysets/n3']);
  });

  testWidgets('with none chosen, Open in the web app opens the library', (
    tester,
  ) async {
    final opened = catchLaunches(tester);
    await pumpCompanion(tester, webApp: 'https://app.example.org/');

    await tester.tap(find.byTooltip('Open in the web app'));
    await tester.pumpAndSettle();

    expect(opened, ['https://app.example.org/#/library']);
  });

  testWidgets('an instance without a web app offers no link to one', (
    tester,
  ) async {
    await pumpCompanion(tester);

    expect(find.byTooltip('Open in the web app'), findsNothing);
  });

  testWidgets('during the first sync the studysets already show, with a line '
      "saying the library is still arriving (Halkyon's ADR 0047, D18, P6)", (
    tester,
  ) async {
    final firstSync = Completer<void>();
    await pumpCompanion(
      tester,
      syncOnce: ({required onMerge}) => firstSync.future,
      syncedBefore: false,
    );

    expect(find.text('Japanese'), findsOneWidget);
    expect(find.textContaining('still arriving'), findsOneWidget);

    firstSync.complete();
    await tester.pumpAndSettle();
    expect(find.textContaining('still arriving'), findsNothing);
  });

  testWidgets('on a browser that synced before, no such line shows', (
    tester,
  ) async {
    final sync = Completer<void>();
    await pumpCompanion(
      tester,
      syncOnce: ({required onMerge}) => sync.future,
    );

    expect(find.text('Japanese'), findsOneWidget);
    expect(find.textContaining('still arriving'), findsNothing);
    sync.complete();
    await tester.pumpAndSettle();
  });

  testWidgets('lists the studysets with their topics, none chosen yet', (
    tester,
  ) async {
    await pumpCompanion(tester);

    expect(find.text('Japanese'), findsOneWidget);
    expect(find.text('JLPT N3'), findsOneWidget);
    expect(find.text('Statistics'), findsOneWidget);
    expect(find.text("Choose the studyset you're reading for."), findsOne);
    expect(find.byType(NavigationBar), findsNothing, reason: 'no tabs');
  });

  testWidgets('a studyset tapped is chosen, shown on top with where it '
      'sits, and kept on this browser', (tester) async {
    await pumpCompanion(tester);

    await tester.tap(find.text('JLPT N3'));
    await tester.pumpAndSettle();

    expect(find.text('Japanese › JLPT N3'), findsOneWidget);
    expect(await shelf.document('companion.json').read(), contains('"n3"'));
  });

  testWidgets('the studyset chosen before is chosen as it opens again', (
    tester,
  ) async {
    await shelf.document('companion.json').write('{"studyset":"statistics"}');

    await pumpCompanion(tester);

    expect(
      find.descendant(
        of: find.byKey(const ValueKey('chosen-studyset')),
        matching: find.text('Statistics'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('one chosen that no longer exists counts as none', (
    tester,
  ) async {
    await shelf.document('companion.json').write('{"studyset":"gone"}');

    await pumpCompanion(tester);

    expect(find.text("Choose the studyset you're reading for."), findsOne);
  });

  testWidgets('the search narrows the list to the studysets matching, '
      'whatever the case', (tester) async {
    await pumpCompanion(tester);

    await tester.enterText(find.byType(TextField), 'n3');
    await tester.pumpAndSettle();

    expect(find.text('JLPT N3'), findsOneWidget);
    expect(find.text('Statistics'), findsNothing);

    await tester.enterText(find.byType(TextField), 'nothing like it');
    await tester.pumpAndSettle();
    expect(find.text('No studyset matches.'), findsOneWidget);
  });

  testWidgets('the cogs open Settings: the Sync card and the account', (
    tester,
  ) async {
    await pumpCompanion(tester);

    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();

    expect(find.byType(SyncStatusCard), findsOneWidget);
    expect(find.byType(AccountTiles), findsOneWidget);
  });
}
