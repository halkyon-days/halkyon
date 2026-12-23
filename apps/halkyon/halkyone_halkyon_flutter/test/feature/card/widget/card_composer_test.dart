import 'dart:async';

import 'package:appflowy_editor/appflowy_editor.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_core/halkyone_core.dart';
import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:halkyone_halkyon_core/feature/card/data/card_payload.dart';
import 'package:halkyone_halkyon_core/feature/card/data/card_repository.dart';
import 'package:halkyone_halkyon_core/feature/card/model/card_content.dart';
import 'package:halkyone_halkyon_core/feature/studyset/data/studyset_payload.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset_content.dart';
import 'package:halkyone_halkyon_core/testing.dart';
import 'package:halkyone_halkyon_flutter/src/core/editor/halkyon_content.dart';
import 'package:halkyone_halkyon_flutter/src/core/router/route_paths.dart';
import 'package:halkyone_halkyon_flutter/src/feature/card/bloc/card_composer_bloc.dart';
import 'package:halkyone_halkyon_flutter/src/feature/card/widget/composer/card_face.dart';
import 'package:halkyone_halkyon_flutter/src/feature/geo_map/data/geo_map_repository.dart';
import 'package:halkyone_halkyon_flutter/src/feature/geo_map/widget/region_map.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:material_ui/material_ui.dart' hide Card;

import '../../../support/fake_grammar_gateway.dart';
import '../../../support/loaded_maps.dart';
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

/// [count] paragraphs, `Line 1` on.
RichContent lines(int count) => RichContent({
  'document': {
    'type': 'page',
    'children': [
      for (var i = 1; i <= count; i++)
        {
          'type': 'paragraph',
          'data': {
            'delta': [
              {'insert': 'Line $i'},
            ],
          },
        },
    ],
  },
});

/// A document that can't be written.
class _FullDocument() implements StoredDocument {
  @override
  Future<String?> read() async => null;

  @override
  Future<void> write(String text) async =>
      throw DocumentStorageException('full');

  @override
  Future<void> delete() async {}
}

void main() {
  late FakeCardGateway gateway;
  late CardRepository cards;

  setUp(() {
    gateway = FakeCardGateway();
    cards = CardRepository(gateway);
  });
  tearDown(() => cards.dispose());

  /// Lets the editors' timers run out and the screen settle.
  Future<void> settle(WidgetTester tester) async {
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
  }

  /// [text] within a field of the card, not the list of cards beside it.
  Finder inField(String text) => find.descendant(
    of: find.byType(CardFace),
    matching: find.text(text, findRichText: true),
  );

  /// Opens the studyset `japanese`, with the cards the test gave [cards], in
  /// a window of [size].
  Future<void> showStudyset(
    WidgetTester tester, {
    GeoMapRepository? maps,
    Size size = const Size(1400, 1600),
    String? frontLanguage,
    String? backLanguage,
    FakeGrammarGateway? grammar,
    List<String>? grammarLanguages,
    StoredDocument? cardDrafts,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final studysets = FakeStudysetGateway()
      ..receiveRemoteChange(
        'japanese',
        encodeStudysetPayload(
          StudysetContent(
            title: 'Japanese',
            description: RichContent.empty(),
            frontLanguage: frontLanguage,
            backLanguage: backLanguage,
          ),
        ),
      );
    await pumpApp(
      tester,
      testDependencies(
        studysetGateway: studysets,
        cardGateway: gateway,
        maps: maps,
        grammarGateway: grammar,
        grammarLanguages: grammarLanguages,
        cardDrafts: cardDrafts,
      ),
      location: RoutePaths.studyset('japanese'),
    );
    await settle(tester);
  }

  /// Opens the card with [front] in the composer.
  Future<void> open(WidgetTester tester, String front) async {
    await tester.tap(find.text(front));
    await settle(tester);
  }

  /// Opens the map from a map question's answer.
  Future<void> pickOnMap(WidgetTester tester) async {
    await tester.tap(find.byType(ChevronField));
    await settle(tester);
  }

  /// Chooses [item] of the card's ⋮ menu.
  Future<void> action(WidgetTester tester, String item) async {
    await tester.tap(find.byTooltip('More actions'));
    await tester.pumpAndSettle();
    await tester.tap(find.text(item));
    // A menu item acts once the menu has closed, a frame later.
    await tester.pump();
    await tester.pump();
    await settle(tester);
  }

  testWidgets('Create flashcards opens the composer on a new card of a '
      'studyset without any; leaving it untouched asks nothing', (
    tester,
  ) async {
    await showStudyset(tester);

    await tester.tap(find.text('Add material'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Create flashcards'));
    await tester.pump();
    await tester.pump();
    await settle(tester);

    expect(find.text('Create flashcards for "Japanese"'), findsOneWidget);
    expect(find.text('Front'), findsOneWidget);
    await tester.tap(find.byType(BackButton));
    await settle(tester);

    expect(find.text('No flashcards yet'), findsOneWidget);
    expect(gateway.written, isEmpty);
  });

  testWidgets("a card's front is checked as it is written in the "
      "studyset's front language, its back in the back's (ADR 0024)", (
    tester,
  ) async {
    final grammar = FakeGrammarGateway();
    await cards.create('japanese', card('猫', 'cat'));
    await showStudyset(
      tester,
      frontLanguage: 'ja',
      backLanguage: 'en-GB',
      grammar: grammar,
      grammarLanguages: ['ja', 'en'],
    );
    await open(tester, '猫');

    await tester.tap(inField('猫'));
    await settle(tester);
    expect(grammar.checked, [('猫', 'ja')]);

    await tester.tap(inField('cat'));
    await settle(tester);
    expect(grammar.checked.last, ('cat', 'en-GB'));
  });

  testWidgets('a card opens in the composer among the others; an edit is '
      'saved on leaving it', (tester) async {
    await cards.create('japanese', card('猫', 'cat'));
    await cards.create('japanese', card('犬', 'dog'));
    await showStudyset(tester);
    await open(tester, '犬');

    // Both cards are in the stack; the one tapped is open.
    expect(find.text('dog'), findsWidgets);
    expect(find.text('Edit flashcards in "Japanese"'), findsOneWidget);
    await tester.tap(find.text('Vocabulary'));
    await settle(tester);
    await tester.enterText(find.byType(TextField).first, 'いぬ');
    await tester.enterText(find.byType(TextField).at(1), 'dog');
    await tester.tap(find.text('New flashcard'));
    await settle(tester);

    final saved = (await cards.cardsOf('japanese')).last.content;
    expect(saved.type, CardType.vocabulary);
    expect(saved.reading, 'いぬ');
    expect(saved.meanings, ['dog']);
    expect(saved.back, RichContent.empty());
    expect(find.text('All changes saved'), findsOneWidget);
  });

  testWidgets('a card an assistant made is marked in the composer, until '
      'the person changes it', (tester) async {
    await cards.create(
      'japanese',
      card('猫', 'cat'),
      origin: assistantCardOrigin,
    );
    await showStudyset(tester);
    await open(tester, '猫');

    final mark = find.byTooltip(
      'Made by an assistant. The mark goes once the card is edited.',
    );
    expect(mark, findsOneWidget);

    await tester.tap(find.text('Vocabulary'));
    await settle(tester);

    expect(mark, findsNothing);
  });

  testWidgets('hints and an explanation are written beside the card: '
      'removed one by one, added, kept unless blank', (
    tester,
  ) async {
    await cards.create(
      'japanese',
      CardContent(
        front: paragraph('食べる'),
        back: paragraph('to eat'),
        hints: [paragraph('a verb'), paragraph('ichidan')],
        explanation: paragraph('食 is food'),
      ),
    );
    await showStudyset(tester);
    await open(tester, '食べる');
    expect(find.text('Hint 2'), findsOneWidget);
    expect(find.text('Explanation'), findsOneWidget);

    await tester.tap(find.byTooltip('Remove hint').first);
    await settle(tester);
    expect(find.text('Hint 2'), findsNothing);
    expect(
      find.textContaining('ichidan', findRichText: true),
      findsOneWidget,
    );
    await tester.tap(find.byTooltip('Remove explanation'));
    await settle(tester);
    expect(find.text('Explanation'), findsNothing);

    await tester.tap(find.widgetWithText(TextButton, 'Add hint'));
    await settle(tester);
    expect(find.text('Hint 2'), findsOneWidget);
    await tester.tap(find.text('New flashcard'));
    await settle(tester);

    final saved = (await cards.cardsOf('japanese')).first.content;
    expect(saved.hints, [paragraph('ichidan')]);
    expect(saved.explanation, isNull);
  });

  testWidgets("a word's senses are written as such, their grammar kept, its "
      'meanings taken from them', (tester) async {
    await cards.create(
      'japanese',
      CardContent(
        type: CardType.vocabulary,
        front: paragraph('食べる'),
        back: RichContent.empty(),
        meanings: const ['to eat', 'to live on'],
        senses: const [
          VocabularySense(glosses: ['to eat'], pos: ['v1']),
          VocabularySense(glosses: ['to live on']),
        ],
      ),
    );
    await showStudyset(tester);
    await open(tester, '食べる');
    expect(find.text('Ichidan'), findsOneWidget);

    await tester.tap(find.byTooltip('Remove sense').first);
    await settle(tester);
    await tester.enterText(
      find.widgetWithText(TextField, 'to live on'),
      'to make a living',
    );
    await tester.tap(find.text('New flashcard'));
    await settle(tester);

    final saved = (await cards.cardsOf('japanese')).first.content;
    expect(saved.senses, const [
      VocabularySense(glosses: ['to make a living']),
    ]);
    expect(saved.meanings, ['to make a living']);
  });

  testWidgets('New flashcard opens the new card, also while the changed one '
      'it leaves is being saved', (tester) async {
    await cards.create('japanese', card('猫', 'cat'));
    await showStudyset(tester);
    await open(tester, '猫');

    await tester.tap(find.text('Vocabulary'));
    await settle(tester);
    await tester.enterText(find.byType(TextField).first, 'ねこ');
    await tester.enterText(find.byType(TextField).at(1), 'cat');
    await tester.tap(find.text('New flashcard'));
    await settle(tester);

    // The new card took the type of the one before, and none of its fields.
    expect(find.text('Reading'), findsOneWidget);
    expect(
      tester.widget<TextField>(find.byType(TextField).first).controller?.text,
      isEmpty,
    );
    expect((await cards.cardsOf('japanese')).single.content.reading, 'ねこ');
  });

  testWidgets('Duplicate opens the copy, also while the changed card it '
      'leaves is being saved', (tester) async {
    await cards.create('japanese', card('猫', 'cat'));
    await showStudyset(tester);
    await open(tester, '猫');

    await tester.tap(find.text('Vocabulary'));
    await settle(tester);
    await tester.enterText(find.byType(TextField).first, 'ねこ');
    await tester.enterText(find.byType(TextField).at(1), 'cat');
    await action(tester, 'Duplicate');
    // What is written now goes into the copy.
    await tester.enterText(find.byType(TextField).first, 'こねこ');
    await tester.enterText(find.byType(TextField).at(1), 'kitten');
    await tester.tap(find.text('New flashcard'));
    await settle(tester);

    expect(
      [
        for (final card in await cards.cardsOf('japanese'))
          card.content.reading,
      ],
      unorderedEquals(['ねこ', 'こねこ']),
    );
  });

  testWidgets('on a tablet a tap on a field opens its editor in place, '
      'which stays above the keyboard', (tester) async {
    await cards.create('japanese', card('猫', 'cat'));
    await showStudyset(tester, size: const Size(700, 1000));
    await open(tester, '猫');

    await tester.tap(inField('cat'));
    await settle(tester);
    expect(find.byType(HalkyonContentEditor), findsOneWidget);
    expect(find.byType(CardFace), findsWidgets, reason: 'in place');
    tester.view.viewInsets = const FakeViewPadding(bottom: 400);
    await settle(tester);

    expect(
      tester.getBottomLeft(find.byType(HalkyonContentEditor)).dy,
      lessThanOrEqualTo(1000 - 400),
    );
  });

  group("on a phone a field opens in the whole window (the developer's, 27 "
      'Nov 2026)', () {
    testWidgets('named, with the format bar, Insert first, so blocks go into '
        'cards on phones too; Save brings them into the card', (
      tester,
    ) async {
      await cards.create('japanese', card('猫', 'cat'));
      await showStudyset(tester, size: const Size(412, 915));
      await open(tester, '猫');

      await tester.tap(find.text('cat', findRichText: true));
      await settle(tester);
      expect(find.byType(CardFace), findsNothing, reason: 'its own window');
      expect(find.widgetWithText(AppBar, 'Back'), findsOneWidget);
      expect(find.byTooltip('Bold'), findsOneWidget);

      await tester.tap(find.byTooltip('Insert'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Formula'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Formula'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'x^2');
      await tester.tap(find.text('Save').last);
      await settle(tester);
      await tester.tap(find.widgetWithText(FilledButton, 'Save'));
      await settle(tester);
      expect(find.byType(CardFace), findsWidgets);
      await tester.tap(find.byType(BackButton));
      await settle(tester);

      final back = (await cards.cardsOf('japanese')).single.content.back;
      final blocks =
          (back.editorJson['document']! as Map<String, Object?>)['children']!
              as List<Object?>;
      expect(blocks, contains(containsPair('type', mathBlockType)));
    });

    testWidgets('a hint added opens in its window at once; left without '
        'Save, nothing is written', (tester) async {
      await cards.create('japanese', card('猫', 'cat'));
      await showStudyset(tester, size: const Size(412, 915));
      await open(tester, '猫');

      await tester.tap(find.byTooltip('More actions'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Add hint'));
      await tester.pump();
      await settle(tester);
      expect(find.widgetWithText(AppBar, 'Hint 1'), findsOneWidget);

      await tester.tap(find.byType(CloseButton));
      await settle(tester);
      expect(find.byType(CardFace), findsWidgets);
      expect(find.widgetWithText(AppBar, 'Hint 1'), findsNothing);
    });

    testWidgets("the single answer's Add answer stays below it, unopened", (
      tester,
    ) async {
      await cards.create('japanese', card('Capital of Japan?', 'Tokyo'));
      await showStudyset(tester, size: const Size(412, 915));
      await open(tester, 'Capital of Japan?');

      expect(find.text('Add answer'), findsOneWidget);
    });
  });

  testWidgets('a field being written in place has the format bar, Insert '
      'first', (tester) async {
    await cards.create('japanese', card('猫', 'cat'));
    await showStudyset(tester, size: const Size(700, 1000));
    await open(tester, '猫');

    await tester.tap(inField('cat'));
    await settle(tester);
    expect(find.byTooltip('Bold'), findsOneWidget);
    // A short field opens as low as a field gets, the bar within.
    expect(
      tester.getSize(find.byType(HalkyonContentEditor)).height,
      CardFace.defaultMinEditorHeight,
    );

    await tester.tap(find.byTooltip('Insert'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Formula'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Formula'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'x^2');
    await tester.tap(find.text('Save'));
    await settle(tester);
    await tester.tap(find.byType(BackButton));
    await settle(tester);

    final back = (await cards.cardsOf('japanese')).single.content.back;
    final blocks =
        (back.editorJson['document']! as Map<String, Object?>)['children']!
            as List<Object?>;
    expect(blocks, contains(containsPair('type', mathBlockType)));
  });

  testWidgets('the / menu takes the focus without closing its field, so the '
      'block chosen goes into the card', (tester) async {
    await cards.create('japanese', card('猫', 'cat'));
    await showStudyset(tester, size: const Size(700, 1000));
    await open(tester, '猫');

    await tester.tap(inField('cat'));
    await settle(tester);
    final editor = tester.widget<AppFlowyEditor>(
      find.descendant(
        of: find.byType(HalkyonContentEditor),
        matching: find.byType(AppFlowyEditor),
      ),
    );
    final slash = editor.characterShortcutEvents.singleWhere(
      (event) => event.character == '/',
    );
    await slash.handler(editor.editorState);
    await tester.pumpAndSettle();
    expect(find.byType(HalkyonContentEditor), findsOneWidget);

    // The menu builds only the items near what it shows.
    final menu = find.descendant(
      of: find.byType(SelectionMenuWidget),
      matching: find.byType(Scrollable),
    );
    await tester.scrollUntilVisible(find.text('Formula'), 40, scrollable: menu);
    await tester.ensureVisible(find.text('Formula'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Formula'));
    await tester.pumpAndSettle();
    expect(find.byType(SelectionMenuWidget), findsNothing);
    await tester.enterText(find.byType(TextField), 'x^2');
    await tester.tap(find.text('Save'));
    await settle(tester);
    await tester.tap(find.byType(BackButton));
    await settle(tester);

    final back = (await cards.cardsOf('japanese')).single.content.back;
    final blocks =
        (back.editorJson['document']! as Map<String, Object?>)['children']!
            as List<Object?>;
    expect(blocks, contains(containsPair('type', mathBlockType)));
  });

  testWidgets('the card types stay on one row on a phone, scrolling '
      'sideways, none of their names broken', (tester) async {
    await cards.create('japanese', card('猫', 'cat'));
    await showStudyset(tester, size: const Size(412, 915));
    await open(tester, '猫');

    const types = ['Flashcard', 'Vocabulary', 'Matching', 'Map', 'Character'];
    for (final type in types) {
      final name = tester.renderObject<RenderParagraph>(find.text(type));
      expect(
        name.size.width,
        moreOrLessEquals(name.getMaxIntrinsicWidth(double.infinity)),
        reason: type,
      );
      expect(
        tester.getCenter(find.text(type)).dy,
        tester.getCenter(find.text(types.first)).dy,
        reason: type,
      );
    }
    await tester.ensureVisible(find.text('Map'));
    await tester.pumpAndSettle();
    expect(find.text('Map').hitTestable(), findsOneWidget);
    await tester.ensureVisible(find.text('Vocabulary'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Vocabulary'));
    await settle(tester);
    expect(find.text('Reading'), findsOneWidget);
  });

  testWidgets('a field too tall for its preview fades out at the bottom; '
      'one that fits does not', (tester) async {
    await cards.create(
      'japanese',
      CardContent(front: paragraph('猫'), back: lines(20)),
    );
    await showStudyset(tester);
    await open(tester, '猫');

    Finder fadeIn(Finder face) =>
        find.descendant(of: face, matching: find.byType(ShaderMask));
    expect(fadeIn(find.byType(CardFace).first), findsNothing);
    expect(fadeIn(find.byType(CardFace).last), findsOneWidget);
  });

  testWidgets('a second answer, added from the open answer, makes a '
      'multiple-choice card, one answer right, the new one open to write', (
    tester,
  ) async {
    await cards.create('japanese', card('Capital of Japan?', 'Tokyo'));
    await showStudyset(tester);
    await open(tester, 'Capital of Japan?');
    // Offered while the answer is written.
    expect(find.text('Add answer'), findsNothing);
    await tester.tap(inField('Tokyo'));
    await settle(tester);

    await tester.tap(find.text('Add answer'));
    await settle(tester);

    expect(find.text('Answers'), findsOneWidget);
    expect(find.text('Correct answer'), findsOneWidget);
    expect(find.text('Wrong answer'), findsOneWidget);
    // The new answer is the one open, framed by its card alone.
    expect(find.byType(HalkyonContentEditor), findsOneWidget);
    expect(
      find.ancestor(
        of: find.byType(HalkyonContentEditor),
        matching: find.byWidgetPredicate(
          (widget) => widget is CardFace && widget.accent != null,
        ),
      ),
      findsOneWidget,
    );
    expect(inField('Tokyo'), findsOneWidget);
    // The only right answer can't turn wrong, and a notice says why (the
    // developer's, 1 Dec 2026: it read as a switch that didn't work).
    await tester.tap(find.byType(Switch).first);
    await settle(tester);
    expect(find.text('Correct answer'), findsOneWidget);
    expect(find.text('At least one answer must be right.'), findsOneWidget);
  });

  testWidgets('a field being written closes at a click elsewhere, and at a '
      "finger's tap, but not as a finger scrolls the page", (tester) async {
    await cards.create('japanese', card('猫', 'cat'));
    await showStudyset(tester);
    await open(tester, '猫');
    final outside = tester.getCenter(find.text('Back'));

    await tester.tap(inField('cat'));
    await settle(tester);
    expect(find.byType(HalkyonContentEditor), findsOneWidget);
    await tester.tapAt(outside, kind: PointerDeviceKind.mouse);
    await settle(tester);
    expect(find.byType(HalkyonContentEditor), findsNothing);

    await tester.tap(inField('cat'));
    await settle(tester);
    await tester.dragFrom(outside, const Offset(0, -40));
    await settle(tester);
    expect(find.byType(HalkyonContentEditor), findsOneWidget);
    await tester.tapAt(tester.getCenter(find.text('Back')));
    await settle(tester);
    expect(find.byType(HalkyonContentEditor), findsNothing);
  });

  testWidgets('a field closed after writing in it is not left lit as if '
      'the pointer were over it', (tester) async {
    await cards.create('japanese', card('猫', 'cat'));
    await showStudyset(tester);
    await open(tester, '猫');
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    addTearDown(mouse.removePointer);
    await mouse.addPointer(
      location: tester.getCenter(inField('cat')),
    );
    await tester.pump();
    await mouse.down(tester.getCenter(inField('cat')));
    await mouse.up();
    await settle(tester);
    expect(find.byType(HalkyonContentEditor), findsOneWidget);

    // Into the question, the pointer leaving the answer on its way.
    final front = tester.getCenter(inField('猫'));
    await mouse.moveTo(front);
    await mouse.down(front);
    await mouse.up();
    await settle(tester);

    final answer = find.ancestor(
      of: inField('cat'),
      matching: find.byType(AnimatedContainer),
    );
    final decoration =
        tester.widget<AnimatedContainer>(answer.first).decoration!
            as BoxDecoration;
    expect(decoration.color, Colors.transparent);
  });

  /// A card with code on its back, opened and the answer's field open.
  Future<void> openCode(WidgetTester tester) async {
    await cards.create(
      'japanese',
      CardContent(
        front: paragraph('Code'),
        back: RichContent(const {
          'document': {
            'type': 'page',
            'children': [
              {
                'type': codeBlockType,
                'data': {
                  'language': 'dart',
                  'delta': [
                    {'insert': 'main() {}'},
                  ],
                },
              },
              {
                'type': 'paragraph',
                'data': {
                  'delta': [
                    {'insert': 'after'},
                  ],
                },
              },
            ],
          },
        }),
      ),
    );
    await showStudyset(tester);
    await open(tester, 'Code');
    await tester.tap(inField('main() {}'));
    await settle(tester);
  }

  testWidgets('code taken out of a card is saved on leaving, and gone on '
      'coming back', (tester) async {
    await openCode(tester);
    await tester.tap(find.byTooltip('Remove'));
    await settle(tester);
    await tester.tap(find.byType(BackButton));
    await settle(tester);

    expect(
      (await cards.cardsOf('japanese')).single.content.back,
      paragraph('after'),
    );
    await open(tester, 'Code');
    expect(inField('main() {}'), findsNothing);
  });

  testWidgets('code changed in a card is saved on leaving, and there on '
      'coming back', (tester) async {
    await openCode(tester);
    await tester.tap(inField('main() {}'));
    await settle(tester);
    await tester.enterText(find.byType(TextField), 'run() {}');
    await tester.tap(find.text('Save'));
    await settle(tester);
    await tester.tap(find.byType(BackButton));
    await settle(tester);

    expect(
      (await cards.cardsOf('japanese')).single.content.back.plainText,
      'run() {}\nafter',
    );
    await open(tester, 'Code');
    expect(inField('run() {}'), findsOneWidget);
  });

  group('leaving while a card is still being saved', () {
    Future<void> leave(WidgetTester tester) async {
      await openCode(tester);
      await tester.tap(find.byTooltip('Remove'));
      await settle(tester);
      gateway.holdRevisions = Completer();
      await tester.tap(find.byType(BackButton));
      await tester.pump(const Duration(seconds: 6));
      await tester.pumpAndSettle();
    }

    testWidgets('says so, and stays if asked to', (tester) async {
      await leave(tester);

      expect(find.text('Still saving'), findsOneWidget);
      await tester.tap(find.text('Stay'));
      await settle(tester);
      expect(find.text('Saving…'), findsOneWidget);
      expect(find.byType(CardFace), findsWidgets);

      gateway.holdRevisions!.complete();
      await settle(tester);
      expect(find.text('All changes saved'), findsOneWidget);
    });

    testWidgets('leaves, and shows the change on coming back, which is stored '
        'in the end', (tester) async {
      await leave(tester);
      await tester.tap(find.text('Leave'));
      await settle(tester);
      expect(find.byType(CardFace), findsNothing);

      await open(tester, 'Code');
      expect(inField('main() {}'), findsNothing);
      expect(inField('after'), findsOneWidget);

      gateway.holdRevisions!.complete();
      await settle(tester);
      expect(
        (await cards.cardsOf('japanese')).single.content.back,
        paragraph('after'),
      );
    });

    testWidgets('a change whose saving fails in the end is kept in the '
        'composer, whatever changes meanwhile', (tester) async {
      await leave(tester);
      await tester.tap(find.text('Stay'));
      await settle(tester);
      // The stored cards are read again while it waits.
      final id = (await cards.cardsOf('japanese')).single.id;
      await cards.bury(id, DateTime(2026));
      await settle(tester);
      gateway
        ..failNextRevision = Exception('full')
        ..holdRevisions!.complete();
      await settle(tester);

      expect(find.text('Save failed — retry'), findsOneWidget);
      expect(inField('main() {}'), findsNothing);
      expect(inField('after'), findsOneWidget);
    });

    testWidgets('asks nothing once it is saved within the five seconds', (
      tester,
    ) async {
      await openCode(tester);
      await tester.tap(find.byTooltip('Remove'));
      await settle(tester);
      gateway.holdRevisions = Completer();
      await tester.tap(find.byType(BackButton));
      await tester.pump(const Duration(seconds: 2));
      gateway.holdRevisions!.complete();
      await settle(tester);

      expect(find.text('Still saving'), findsNothing);
      expect(find.byType(CardFace), findsNothing);
    });
  });

  group('a card that is incomplete', () {
    /// Makes the card `猫` a word without a meaning.
    Future<void> writeWord(WidgetTester tester) async {
      await open(tester, '猫');
      await tester.tap(find.text('Vocabulary'));
      await settle(tester);
      await tester.enterText(find.byType(TextField).first, 'ねこ');
      await tester.pump();
    }

    setUp(() => cards.create('japanese', card('猫', 'cat')));

    testWidgets('leaves without asking, stored as it was, and is there on '
        'coming back, saying what it lacks', (tester) async {
      await showStudyset(tester);
      await writeWord(tester);
      await tester.tap(find.byType(BackButton));
      await settle(tester);

      expect(find.byType(AlertDialog), findsNothing);
      expect(find.byType(CardFace), findsNothing);
      expect(gateway.written, hasLength(1));

      await open(tester, '猫');
      expect(find.widgetWithText(TextField, 'ねこ'), findsOneWidget);
      expect(find.text('Not finished'), findsOneWidget);
      expect(
        find.text(
          'Not finished, so kept on this device alone and not studied yet. '
          'Add a meaning.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('says so in the collapsed stack too', (tester) async {
      await showStudyset(tester);
      await writeWord(tester);
      await tester.tap(find.byType(BackButton));
      await settle(tester);
      await open(tester, '猫');
      await tester.tap(find.byTooltip('Collapse stack'));
      await settle(tester);

      expect(find.byTooltip('Not finished'), findsOneWidget);
    });

    testWidgets('asks before it is lost where it can be kept nowhere', (
      tester,
    ) async {
      await showStudyset(tester, cardDrafts: _FullDocument());
      await writeWord(tester);
      await tester.tap(find.byType(BackButton));
      await settle(tester);

      expect(find.text('Discard unsaved flashcard?'), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await settle(tester);
      expect(find.text('Discard unsaved flashcard?'), findsNothing);
      expect(find.byType(CardFace), findsWidgets);
    });
  });

  testWidgets('a card changed differently on two devices shows every '
      'version; keeping one saves it on leaving, which settles it', (
    tester,
  ) async {
    await cards.create('japanese', card('猫', 'cat'));
    final created = (await cards.cardsOf('japanese')).single;
    await cards.save(created, card('猫', 'a cat'));
    gateway.receiveRemoteRevision(
      id: 'rev-9000',
      cardId: created.id,
      parents: created.heads,
      payload: encodeCardPayload(card('猫', 'the cat')),
    );
    await showStudyset(tester);
    await open(tester, '猫');

    expect(
      find.textContaining('changed in two ways at once'),
      findsOneWidget,
    );
    expect(find.text('Keep this'), findsNWidgets(2));
    await tester.tap(find.text('Keep this').first);
    await settle(tester);
    await tester.tap(find.byType(BackButton));
    await settle(tester);

    final resolved = (await cards.cardsOf('japanese')).single;
    expect(resolved.hasConflict, isFalse);
    expect(resolved.content.back, paragraph('a cat'));
    expect(find.text('Create flashcards for "Japanese"'), findsNothing);
  });

  testWidgets('what is written in a card in conflict is offered first, and '
      'kept settles it', (tester) async {
    await cards.create('japanese', card('猫', 'cat'));
    final created = (await cards.cardsOf('japanese')).single;
    await cards.save(
      created,
      card('猫', 'cat').withField(CardField.hints, [paragraph('mew')]),
    );
    gateway.receiveRemoteRevision(
      id: 'rev-9000',
      cardId: created.id,
      parents: created.heads,
      payload: encodeCardPayload(
        card('猫', 'cat').withField(CardField.hints, [paragraph('miaow')]),
      ),
    );
    await showStudyset(tester);
    await open(tester, '猫');
    expect(find.text('Keep what I wrote'), findsNothing);

    // As written in its field.
    final context = tester.element(find.byType(CardFace).first);
    final bloc = context.read<CardComposerBloc>();
    bloc.add(
      CardComposerEventChanged(
        created.id,
        bloc.state.byId(created.id)!.content.withField(CardField.hints, [
          paragraph('purr'),
        ]),
      ),
    );
    await settle(tester);

    expect(find.text('Hints: what you wrote'), findsOneWidget);
    await tester.ensureVisible(find.text('Keep what I wrote'));
    await tester.tap(find.text('Keep what I wrote'));
    await settle(tester);
    expect(find.text('Keep this'), findsNothing);
    await tester.tap(find.byType(BackButton));
    await settle(tester);

    final stored = (await cards.cardsOf('japanese')).single;
    expect(stored.hasConflict, isFalse);
    expect(stored.content.hints, [paragraph('purr')]);
  });

  testWidgets('deleting a stored card asks first, then blanks and removes '
      'it', (tester) async {
    final id = await cards.create('japanese', card('猫', 'cat'));
    await showStudyset(tester);
    await open(tester, '猫');

    await action(tester, 'Delete');
    expect(find.text('Delete this flashcard?'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await settle(tester);
    expect(gateway.deletions, isEmpty);

    await action(tester, 'Delete');
    await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
    await settle(tester);

    expect(gateway.deletions, ['blank $id', 'delete $id']);
  });

  testWidgets('a character card takes its meanings and its on and kun '
      'readings, each kind on one line', (tester) async {
    await cards.create('japanese', card('食', 'food'));
    await showStudyset(tester);
    await open(tester, '食');

    await tester.tap(find.text('Character'));
    await settle(tester);
    expect(find.text('On readings'), findsOneWidget);
    expect(find.text('Kun readings'), findsOneWidget);
    await tester.enterText(find.byType(TextField).at(0), 'eat');
    await tester.enterText(find.byType(TextField).at(1), 'ショク、ジキ');
    await tester.enterText(find.byType(TextField).at(2), 'く.う, た.べる');
    await tester.tap(find.byType(BackButton));
    await settle(tester);

    final saved = (await cards.cardsOf('japanese')).single.content;
    expect(saved.type, CardType.character);
    expect(saved.front.plainText, '食');
    expect(saved.meanings, ['eat']);
    expect(saved.onReadings, ['ショク', 'ジキ']);
    expect(saved.kunReadings, ['く.う', 'た.べる']);
    expect(saved.back, RichContent.empty());
  });

  testWidgets('a map question takes the region tapped on a screen of its '
      'own, where nothing scrolls, as its answer once saved', (tester) async {
    await cards.create('japanese', card('Where is Tokyo?', 'east'));
    await showStudyset(tester, maps: await loadedMaps(tester));
    await open(tester, 'Where is Tokyo?');

    await tester.tap(find.text('Map'));
    await settle(tester);
    expect(find.byType(RegionMap), findsNothing);
    await pickOnMap(tester);
    expect(find.text('No region picked yet'), findsOneWidget);
    expect(
      find.ancestor(
        of: find.byType(RegionMap),
        matching: find.byType(Scrollable),
      ),
      findsNothing,
    );
    expect(tester.widget<RegionMap>(find.byType(RegionMap)).wheelZooms, true);
    tester.widget<RegionMap>(find.byType(RegionMap)).onRegionTapped!('JP-13');
    await settle(tester);
    expect(find.text('Tokyo · 東京都'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Save'));
    await settle(tester);
    expect(find.byType(RegionMap), findsNothing);
    expect(find.text('Tokyo · 東京都'), findsOneWidget);
    await tester.tap(find.byType(BackButton));
    await settle(tester);

    final saved = (await cards.cardsOf('japanese')).single.content;
    expect(saved.type, CardType.multipleChoice);
    expect(saved.map, 'japan');
    expect(saved.answers.single.region, 'JP-13');
    expect(saved.answers.single.content.plainText, 'Tokyo');
    expect(saved.back, RichContent.empty());
  });

  testWidgets("a map question on the world's countries names the world's "
      "map; a country is named in the studyset's language too", (
    tester,
  ) async {
    await cards.create('japanese', card('Where is Cyprus?', 'east'));
    await showStudyset(
      tester,
      maps: await loadedMaps(tester),
      frontLanguage: 'ja',
    );
    await open(tester, 'Where is Cyprus?');

    await tester.tap(find.text('Map'));
    await settle(tester);
    expect(find.text('Countries of the world'), findsNothing);
    await pickOnMap(tester);
    tester.widget<RegionMap>(find.byType(RegionMap)).onRegionTapped!('JP-13');
    await settle(tester);
    tester.widget<RegionMap>(find.byType(RegionMap)).onRegionTapped!('CY');
    await settle(tester);
    await tester.tap(find.widgetWithText(FilledButton, 'Save'));
    await settle(tester);
    // Beside the app's language, the studyset's: Japanese.
    expect(find.text('Cyprus · キプロス'), findsOneWidget);
    await tester.tap(find.byType(BackButton));
    await settle(tester);

    final saved = (await cards.cardsOf('japanese')).single.content;
    expect(saved.map, 'world');
    expect(saved.answers.single.region, 'CY');
    expect(saved.answers.single.content.plainText, 'Cyprus');
  });

  testWidgets("a map question opens on the layer the studyset's map "
      'questions share: Japan, for Tokyo and Osaka', (tester) async {
    for (final (question, region, name) in [
      ('Where is Tokyo?', 'JP-13', 'Tokyo'),
      ('Where is Osaka?', 'JP-27', 'Ōsaka'),
    ]) {
      await cards.create(
        'japanese',
        CardContent(
          type: CardType.multipleChoice,
          front: RichContent.plain(question),
          back: RichContent.empty(),
          answers: [
            CardAnswer(
              content: RichContent.plain(name),
              correct: true,
              region: region,
            ),
          ],
          map: 'japan',
        ),
      );
    }
    await cards.create('japanese', card('Where is Kyoto?', 'west'));
    await showStudyset(tester, maps: await loadedMaps(tester));
    await open(tester, 'Where is Kyoto?');

    await tester.tap(find.text('Map'));
    await settle(tester);
    await pickOnMap(tester);

    expect(tester.widget<RegionMap>(find.byType(RegionMap)).around, {
      'JP-13',
      'JP-27',
    });
    expect(find.widgetWithText(TextButton, 'East Asia'), findsOneWidget);
    expect(
      find.widgetWithText(ActionChip, 'Kansai', skipOffstage: false),
      findsOneWidget,
    );
  });

  testWidgets('leaving the map without saving keeps the answer', (
    tester,
  ) async {
    await cards.create('japanese', card('Where is Tokyo?', 'east'));
    await showStudyset(tester, maps: await loadedMaps(tester));
    await open(tester, 'Where is Tokyo?');
    await tester.tap(find.text('Map'));
    await settle(tester);

    await pickOnMap(tester);
    tester.widget<RegionMap>(find.byType(RegionMap)).onRegionTapped!('JP-13');
    await settle(tester);
    await tester.tap(find.byType(CloseButton));
    await settle(tester);

    expect(find.byType(RegionMap), findsNothing);
    expect(find.text('Tap to pick the region on the map'), findsOneWidget);
  });
}
