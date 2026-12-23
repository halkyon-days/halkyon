import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_halkyon_core/feature/jellyfin/model/jellyfin.dart';
import 'package:halkyone_halkyon_core/feature/studyset/data/studyset_payload.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset_content.dart';
import 'package:halkyone_halkyon_core/testing.dart';
import 'package:halkyone_halkyon_flutter/src/core/router/route_paths.dart';
import 'package:material_ui/material_ui.dart';

import '../../../support/pump_app.dart';
import '../../../support/sample_episode.dart';
import '../../../support/test_dependencies.dart';

// The developer's list of 17 Dec 2026: the studyset a library is tied to is
// picked from the tree the move sheet shows, with a search on top.
void main() {
  late FakeStudysetGateway studysets;

  setUp(() => studysets = FakeStudysetGateway());

  void stored(String id, String title, {String? parent}) =>
      studysets.receiveRemoteChange(
        id,
        encodeStudysetPayload(StudysetContent.titled(title)),
        parentId: parent,
      );

  /// The Library's Jellyfin, a second library beside the sample's, with
  /// the picker asked for by a tap on that library.
  Future<void> pick(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1200, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final jellyfin = sampleJellyfin();
    jellyfin.tree['']!.add(
      const JellyfinItem(
        id: 'library-2',
        name: 'Films',
        kind: JellyfinItemKind.library,
      ),
    );
    await pumpApp(
      tester,
      testDependencies(
        studysetGateway: studysets,
        jellyfinGateway: jellyfin,
        jellyfinStore: signedInJellyfin(),
      ),
      location: RoutePaths.jellyfinLibraries,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Films').last);
    await tester.pumpAndSettle();
    expect(find.text('For which studyset?'), findsOneWidget);
  }

  testWidgets('shows the top level, each opening to what is inside', (
    tester,
  ) async {
    stored('japanese', 'Japanese');
    stored('kana', 'Kana', parent: 'japanese');
    stored('latin', 'Latin');
    await pick(tester);

    expect(find.text('Japanese'), findsOneWidget);
    expect(find.text('Latin'), findsOneWidget);
    expect(find.text('Kana'), findsNothing);

    await tester.tap(find.byTooltip('Show sub-studysets'));
    await tester.pumpAndSettle();
    expect(find.text('Kana'), findsOneWidget);

    await tester.tap(find.text('Kana'));
    await tester.pumpAndSettle();
    expect(find.text('For which studyset?'), findsNothing);
  });

  testWidgets('a search lists what matches at any depth, flat, each with '
      'the studyset it is in above it', (tester) async {
    stored('japanese', 'Japanese');
    stored('kana', 'Kana', parent: 'japanese');
    stored('kanji', 'Kanji', parent: 'kana');
    stored('latin', 'Latin');
    await pick(tester);

    await tester.enterText(find.byType(TextField), 'kan');
    await tester.pumpAndSettle();

    expect(find.text('Kana'), findsOneWidget);
    expect(find.text('Kanji'), findsOneWidget);
    expect(find.text('Latin'), findsNothing);
    // Each match's parent as a small line above it.
    expect(find.text('Japanese'), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('Japanese')).dy,
      lessThan(tester.getTopLeft(find.text('Kana')).dy),
    );
    expect(find.text('Japanese › Kana'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'xyz');
    await tester.pumpAndSettle();
    expect(find.text('No studyset matches your search'), findsOneWidget);
  });
}
