import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:halkyone_halkyon_core/feature/card/data/card_payload.dart';
import 'package:halkyone_halkyon_core/feature/card/data/card_repository.dart';
import 'package:halkyone_halkyon_core/feature/card/model/card_content.dart';
import 'package:halkyone_halkyon_core/feature/studyset/data/studyset_payload.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset_content.dart';
import 'package:halkyone_halkyon_core/testing.dart';
import 'package:halkyone_halkyon_flutter/src/core/router/route_paths.dart';
import 'package:halkyone_halkyon_flutter/src/feature/card/widget/card_tile.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart' hide Card;

import '../../../support/pump_app.dart';
import '../../../support/test_dependencies.dart';

/// Rich content with one paragraph of [text].
RichContent paragraph(String text) => RichContent({
  'document': {
    'type': 'page',
    'children': [
      {
        'type': 'paragraph',
        'data': {
          'delta': [
            {'insert': text},
          ],
        },
      },
    ],
  },
});

CardContent card(String front, String back) =>
    CardContent(front: paragraph(front), back: paragraph(back));

void main() {
  late FakeCardGateway gateway;
  late CardRepository cards;

  setUp(() {
    gateway = FakeCardGateway();
    cards = CardRepository(gateway);
  });
  tearDown(() => cards.dispose());

  /// Opens the studyset `japanese`, with the cards the test gave [cards]: the
  /// app reads them from the same [gateway].
  Future<void> showList(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1200, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final studysets = FakeStudysetGateway()
      ..receiveRemoteChange(
        'japanese',
        encodeStudysetPayload(
          StudysetContent(
            title: 'Japanese',
            description: RichContent.empty(),
          ),
        ),
      );
    await pumpApp(
      tester,
      testDependencies(studysetGateway: studysets, cardGateway: gateway),
      location: RoutePaths.studyset('japanese'),
    );
    // Flushes the editor's timers.
    await tester.pump(const Duration(seconds: 1));
  }

  /// A card whose back was changed differently on this device and another.
  Future<void> conflictedCard() async {
    await cards.create('japanese', card('猫', 'cat'));
    final created = (await cards.cardsOf('japanese')).single;
    await cards.save(created, card('猫', 'a cat'));
    gateway.receiveRemoteRevision(
      id: 'rev-9000',
      cardId: created.id,
      parents: created.heads,
      payload: encodeCardPayload(card('猫', 'the cat')),
    );
  }

  testWidgets('says when a studyset has no cards yet', (tester) async {
    await showList(tester);

    expect(find.text('No flashcards yet'), findsOneWidget);
  });

  testWidgets('lists the cards in order, each by its front', (tester) async {
    await cards.create('japanese', card('猫', 'cat'));
    await cards.create('japanese', card('犬', 'dog'));

    await showList(tester);

    expect(
      tester.getTopLeft(find.text('猫')).dy,
      lessThan(tester.getTopLeft(find.text('犬')).dy),
    );
    // The back stays for the composer and studying.
    expect(find.text('dog'), findsNothing);
  });

  testWidgets('marks a card changed on two devices', (tester) async {
    await conflictedCard();

    await showList(tester);

    expect(find.text('Changed on two devices'), findsOneWidget);
  });

  testWidgets("marks a card an assistant made (the developer's, 18 Nov "
      '2026), until it is edited', (tester) async {
    await cards.create('japanese', card('猫', 'cat'));
    await cards.create(
      'japanese',
      card('犬', 'dog'),
      origin: assistantCardOrigin,
    );

    await showList(tester);
    final mark = find.byTooltip(
      'Made by an assistant. The mark goes once the card is edited.',
    );
    expect(mark, findsOneWidget);
    expect(
      find.descendant(
        of: find.widgetWithText(CardTile, '犬'),
        matching: find.byIcon(LucideIcons.sparkles),
      ),
      findsOneWidget,
    );

    // Edited on another device.
    final made = (await cards.cardsOf('japanese')).last;
    gateway.receiveRemoteRevision(
      id: 'rev-9000',
      cardId: made.id,
      parents: made.heads,
      payload: encodeCardPayload(card('犬', 'a dog')),
    );
    await tester.pumpAndSettle();

    expect(mark, findsNothing);
  });

  /// Deletes the card shown through its options, saying yes.
  Future<void> delete(WidgetTester tester) async {
    await tester.tap(
      find.descendant(
        of: find.byType(CardTile),
        matching: find.byTooltip('Options'),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    // A menu item acts once the menu has closed, a frame later.
    await tester.pump();
    await tester.pump();
    await tester.pumpAndSettle();
    expect(find.text('Delete flashcard?'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
    await tester.pumpAndSettle();
  }

  testWidgets("a card's options delete it, after asking; once the time to "
      'undo is over, for good', (tester) async {
    final id = await cards.create('japanese', card('猫', 'cat'));
    await showList(tester);

    await delete(tester);

    expect(find.text('Flashcard deleted'), findsOneWidget);
    expect(find.text('No flashcards yet'), findsOneWidget);
    expect(gateway.deletions, isEmpty);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    expect(gateway.deletions, ['blank $id', 'delete $id']);
  });

  testWidgets('Undo keeps a card deleted a moment ago', (tester) async {
    await cards.create('japanese', card('猫', 'cat'));
    await showList(tester);

    await delete(tester);
    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();

    expect(find.text('猫'), findsOneWidget);
    expect(gateway.deletions, isEmpty);
  });

  testWidgets("a card's options report it and bury it, each shown on the "
      'card and taken back the same way', (tester) async {
    await cards.create('japanese', card('猫', 'cat'));
    await showList(tester);
    Future<void> choose(String item) async {
      await tester.tap(
        find.descendant(
          of: find.byType(CardTile),
          matching: find.byTooltip('Options'),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text(item));
      // A menu item acts once the menu has closed, a frame later.
      await tester.pump();
      await tester.pump();
      await tester.pumpAndSettle();
    }

    await choose('Report an error');
    await tester.tap(find.text('Grammar'));
    await tester.tap(find.widgetWithText(FilledButton, 'Report'));
    await tester.pumpAndSettle();
    expect(find.text('Flagged for fixing'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(CardTile),
        matching: find.text('Grammar'),
      ),
      findsOneWidget,
    );

    await choose('Bury until tomorrow');
    expect(find.text('Buried'), findsOneWidget);

    await choose('Unbury');
    expect(find.text('Buried'), findsNothing);
    await choose('Resolve report');
    expect(
      find.descendant(
        of: find.byType(CardTile),
        matching: find.text('Grammar'),
      ),
      findsNothing,
    );
  });

  testWidgets("a card's More info shows its ids, to copy, and its reviews", (
    tester,
  ) async {
    final id = await cards.create('japanese', card('猫', 'cat'));
    await showList(tester);

    await tester.tap(
      find.descendant(
        of: find.byType(CardTile),
        matching: find.byTooltip('Options'),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('More info'));
    await tester.pump();
    await tester.pump();
    await tester.pumpAndSettle();

    expect(find.text(id), findsOneWidget);
    expect(find.text('japanese'), findsOneWidget);
    expect(find.text('Review count'), findsOneWidget);
    await tester.tap(find.byTooltip('Copy').first);
    await tester.pump();
    expect(find.text('Copied to clipboard'), findsOneWidget);
  });

  /// The "…" of the card whose front is [front].
  Finder optionsOf(String front) => find.descendant(
    of: find.widgetWithText(CardTile, front),
    matching: find.byTooltip('Options'),
  );

  testWidgets(
    "on desktop, a card's whole … opens its options, with no handle to "
    'drag it over it: cards keep the order they came in',
    (tester) async {
      await cards.create('japanese', card('猫', 'cat'));
      await cards.create('japanese', card('犬', 'dog'));
      await showList(tester);

      expect(find.byIcon(Icons.drag_handle), findsNothing);
      expect(find.byTooltip('Drag to reorder'), findsNothing);
      expect(find.text('Reorder'), findsNothing);
      await tester.tap(optionsOf('猫'));
      await tester.pumpAndSettle();
      expect(find.text('Edit'), findsOneWidget);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.linux),
  );

  testWidgets('builds only the cards in view, so a studyset of a thousand '
      'opens as fast as one of ten', (tester) async {
    await cards.createAll('japanese', [
      for (var i = 0; i < 1000; i++) card('Card $i', 'Back $i'),
    ]);
    await showList(tester);

    expect(find.text('Card 0'), findsOneWidget);
    expect(find.text('Card 999', skipOffstage: false), findsNothing);
    expect(
      find.byType(CardTile, skipOffstage: false).evaluate().length,
      lessThan(50),
    );
  });
}
