import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_app/testing.dart'
    show FakeFileServerGateway, MemoryFileCache;
import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:halkyone_halkyon_core/core/asset/data/asset_repository.dart';
import 'package:halkyone_halkyon_core/core/content/published_ref.dart';
import 'package:halkyone_halkyon_core/feature/card/data/card_payload.dart';
import 'package:halkyone_halkyon_core/feature/card/data/card_repository.dart';
import 'package:halkyone_halkyon_core/feature/card/model/card.dart';
import 'package:halkyone_halkyon_core/feature/card/model/card_content.dart';
import 'package:halkyone_halkyon_core/feature/explore/data/release_copier.dart';
import 'package:halkyone_halkyon_core/feature/explore/model/published_release.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/data/learning_path_repository.dart';
import 'package:halkyone_halkyon_core/feature/note/data/note_repository.dart';
import 'package:halkyone_halkyon_core/feature/studyset/data/studyset_payload.dart';
import 'package:halkyone_halkyon_core/feature/studyset/data/studyset_repository.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset_content.dart';
import 'package:halkyone_halkyon_core/feature/tag/data/tag_repository.dart';
import 'package:halkyone_halkyon_core/testing.dart';
import 'package:halkyone_halkyon_flutter/src/core/router/route_paths.dart';
import 'package:halkyone_halkyon_flutter/src/feature/card/model/card_browser.dart';
import 'package:halkyone_halkyon_flutter/src/feature/explore/model/explore_studyset.dart';
import 'package:material_ui/material_ui.dart' hide Card;

import '../../support/fake_explore_gateway.dart';
import '../../support/pump_app.dart';
import '../../support/test_dependencies.dart';

/// The JSON a synced [payload] holds.
Map<String, Object?> json(ByteData payload) =>
    jsonDecode(utf8.decode(Uint8List.sublistView(payload)))
        as Map<String, Object?>;

/// Release [version] of Japanese with [cards] (by id: front and back).
PublishedRelease japanese(int version, Map<String, (String, String)> cards) =>
    PublishedRelease(
      publicId: 'japanese',
      version: version,
      items: {
        'studyset.json': {
          'id': 'root',
          'payload': json(
            encodeStudysetPayload(StudysetContent.titled('Japanese')),
          ),
        },
        for (final (i, MapEntry(key: id, value: (front, back)))
            in cards.entries.indexed)
          'cards/$id.json': {
            'id': id,
            'position': 'a$i',
            'payload': json(
              encodeCardPayload(
                CardContent(
                  front: RichContent.plain(front),
                  back: RichContent.plain(back),
                ),
              ),
            ),
          },
      },
    );

ExploreStudyset listed(int version) => ExploreStudyset(
  publicId: 'japanese',
  location: 'halkyon.eu/@alice/japanese',
  handle: 'alice',
  version: version,
  releasedAt: DateTime.utc(2026, 10, 9),
  title: 'Japanese',
  description: RichContent.empty(),
  license: 'CC-BY-SA-4.0',
);

void main() {
  late FakeStudysetGateway studysetGateway;
  late FakeCardGateway cardGateway;
  late String root;

  setUp(() async {
    studysetGateway = FakeStudysetGateway();
    cardGateway = FakeCardGateway();
    final studysets = StudysetRepository(studysetGateway);
    final cards = CardRepository(cardGateway);
    final notes = NoteRepository(FakeNoteGateway());
    final paths = LearningPathRepository(FakeLearningPathGateway());
    final assets = AssetRepository(
      FakeAssetGateway(),
      FakeFileServerGateway(),
      MemoryFileCache(),
      FakeAssetSealing(),
    );
    // The person added release 1 to their library before.
    root =
        await ReleaseCopier(
          studysets,
          cards,
          notes,
          paths,
          fakePdfSources(FakePdfSourceGateway(), assets),
          TagRepository(FakeTagGateway()),
          assets,
        ).copy(
          japanese(1, {'cat': ('猫', 'cat')}),
          location: 'halkyon.eu/@alice/japanese',
          fileOf: (_) async => Uint8List(0),
        );
  });

  Future<void> showCopy(WidgetTester tester, FakeExploreGateway explore) async {
    tester.view.physicalSize = const Size(1200, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await pumpApp(
      tester,
      testDependencies(
        studysetGateway: studysetGateway,
        cardGateway: cardGateway,
        exploreGateway: explore,
      ),
      location: RoutePaths.studyset(root),
    );
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
  }

  testWidgets('a newer release is offered on the copy, with what it brings, '
      'and taken at a tap', (tester) async {
    await showCopy(
      tester,
      FakeExploreGateway(
        published: [listed(2)],
        releases: [
          japanese(1, {'cat': ('猫', 'cat')}),
          japanese(2, {'cat': ('猫', 'a cat'), 'dog': ('犬', 'dog')}),
        ],
      ),
    );

    expect(find.text('v2 is out: 1 changed, 1 new.'), findsOneWidget);
    await tester.tap(find.text('Update'));
    await tester.pumpAndSettle();

    expect(find.text('Updated to v2.'), findsOneWidget);
    expect(find.text('Update'), findsNothing);
    final cards = await CardRepository(cardGateway).cardsOf(root);
    expect(
      [for (final card in cards) card.content.back.plainText],
      [
        'a cat',
        'dog',
      ],
    );
  });

  testWidgets('nothing is offered while the copy holds the latest', (
    tester,
  ) async {
    await showCopy(
      tester,
      FakeExploreGateway(
        published: [listed(1)],
        releases: [
          japanese(1, {'cat': ('猫', 'cat')}),
        ],
      ),
    );

    expect(find.text('Update'), findsNothing);
  });

  testWidgets('a withdrawn studyset offers nothing', (tester) async {
    await showCopy(tester, FakeExploreGateway());

    expect(find.text('Update'), findsNothing);
  });

  test('the card browser finds the cards the author withdrew', () {
    BrowsedCard browsed({required bool withdrawn}) => (
      card: Card(
        id: 'card',
        position: 'a0',
        content: CardContent(
          front: RichContent.plain('去'),
          back: RichContent.plain('gone'),
          published: PublishedRef(
            publication: 'japanese',
            item: 'gone',
            version: 2,
            withdrawn: withdrawn,
          ),
        ),
        heads: const {'revision'},
      ),
      studysetId: 'japanese',
      tags: const [],
      schedule: null,
    );
    final now = DateTime.utc(2026, 10, 9);

    expect(
      isInState(
        browsed(withdrawn: true),
        CardStatus.withdrawn,
        now: now,
        startOfToday: now,
      ),
      isTrue,
    );
    expect(
      isInState(
        browsed(withdrawn: false),
        CardStatus.withdrawn,
        now: now,
        startOfToday: now,
      ),
      isFalse,
    );
  });
}
