import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:halkyone_halkyon_core/feature/card/data/card_payload.dart';
import 'package:halkyone_halkyon_core/feature/card/data/card_repository.dart';
import 'package:halkyone_halkyon_core/feature/card/model/card_content.dart';
import 'package:halkyone_halkyon_core/feature/studyset/data/studyset_payload.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset_content.dart';
import 'package:halkyone_halkyon_core/feature/tag/data/tag_repository.dart';
import 'package:halkyone_halkyon_core/testing.dart';
import 'package:halkyone_halkyon_flutter/src/core/router/route_paths.dart';
import 'package:halkyone_halkyon_flutter/src/feature/card/widget/card_browser_screen.dart';
import 'package:halkyone_halkyon_flutter/src/feature/card/widget/card_filters_sheet.dart';
import 'package:halkyone_halkyon_flutter/src/feature/card/widget/composer/card_composer_screen.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../support/fake_dictionary_gateway.dart';
import '../../../support/pump_app.dart';
import '../../../support/test_dependencies.dart';

void main() {
  late FakeCardGateway cardGateway;
  late FakeTagGateway tagGateway;
  late CardRepository cards;
  late TagRepository tags;

  setUp(() {
    cardGateway = FakeCardGateway();
    tagGateway = FakeTagGateway();
    cards = CardRepository(cardGateway);
    tags = TagRepository(tagGateway);
  });
  tearDown(() async {
    await cards.dispose();
    await tags.dispose();
  });

  /// The studyset `japanese` with a word, a question and another word, on
  /// a window of [width].
  Future<void> show(
    WidgetTester tester, {
    double width = 1400,
    String? location,
    Future<void> Function()? before,
  }) async {
    tester.view.physicalSize = Size(width, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final studysets = FakeStudysetGateway()
      ..receiveRemoteChange(
        'japanese',
        encodeStudysetPayload(StudysetContent.titled('Japanese')),
      );
    await cards.create(
      'japanese',
      CardContent(
        type: CardType.vocabulary,
        front: RichContent.plain('食べる'),
        back: RichContent.empty(),
        reading: 'たべる',
        meanings: const ['to eat'],
      ),
    );
    await cards.create(
      'japanese',
      CardContent(
        front: RichContent.plain('Capital of Japan?'),
        back: RichContent.plain('Tokyo'),
      ),
    );
    await cards.create(
      'japanese',
      CardContent(
        type: CardType.vocabulary,
        front: RichContent.plain('猫'),
        back: RichContent.empty(),
        reading: 'ねこ',
        meanings: const ['cat'],
      ),
    );
    await before?.call();
    await pumpApp(
      tester,
      testDependencies(
        studysetGateway: studysets,
        cardGateway: cardGateway,
        tagGateway: tagGateway,
      ),
      location: location ?? RoutePaths.cardBrowser('japanese'),
    );
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
  }

  testWidgets("Browse beside the flashcards' tab opens the browser, every "
      'card a tile with its two sides', (tester) async {
    await show(tester, location: RoutePaths.studyset('japanese'));

    await tester.tap(find.text('Browse'));
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();

    expect(find.text('Japanese — flashcards'), findsOneWidget);
    // How many, beside the name.
    expect(
      find.descendant(of: find.byType(CountBadge), matching: find.text('3')),
      findsOneWidget,
    );
    expect(find.text('Tokyo', findRichText: true), findsOneWidget);
    expect(find.text('to eat'), findsOneWidget);
    expect(find.text('cat'), findsOneWidget);
  });

  testWidgets(
    'what narrows them goes while scrolling down the cards and comes back '
    "scrolling up (the developer's, 27 Nov 2026)",
    (tester) async {
      for (var i = 0; i < 60; i++) {
        await cards.create(
          'japanese',
          CardContent(
            front: RichContent.plain('Question $i'),
            back: RichContent.plain('Answer $i'),
          ),
        );
      }
      await show(tester, width: 400);
      await tester.tap(find.byTooltip('Filter'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Q&A only'));
      await tester.tap(find.byTooltip('Close'));
      await tester.pumpAndSettle();
      Finder type() => find.widgetWithText(InputChip, 'Q&A only').hitTestable();
      expect(type(), findsOneWidget);

      await tester.drag(find.byType(GridView), const Offset(0, -800));
      await tester.pumpAndSettle();
      expect(type(), findsNothing);

      await tester.drag(find.byType(GridView), const Offset(0, 300));
      await tester.pumpAndSettle();
      expect(type(), findsOneWidget);
    },
  );

  testWidgets('a card an assistant made is marked on its tile', (
    tester,
  ) async {
    await cards.create(
      'japanese',
      CardContent(
        front: RichContent.plain('Capital of France?'),
        back: RichContent.plain('Paris'),
      ),
      origin: assistantCardOrigin,
    );

    await show(tester);

    expect(
      find.byTooltip(
        'Made by an assistant. The mark goes once the card is edited.',
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.ancestor(
          of: find.text('Paris', findRichText: true),
          matching: find.byType(CardPreview),
        ),
        matching: find.byIcon(LucideIcons.sparkles),
      ),
      findsOneWidget,
    );
  });

  testWidgets('with the sub-studysets, a line below the name says so', (
    tester,
  ) async {
    await show(
      tester,
      location: RoutePaths.cardBrowser('japanese', subtree: true),
    );

    expect(find.text('Japanese — flashcards'), findsOneWidget);
    expect(find.text('With its sub-studysets'), findsOneWidget);
    expect(
      tester.getRect(find.text('With its sub-studysets')).top,
      greaterThanOrEqualTo(
        tester.getRect(find.text('Japanese — flashcards')).bottom,
      ),
    );
  });

  testWidgets('the menu adds readings to the hints of the cards shown, in a '
      "Japanese or Chinese studyset (the developer's, 27 Nov 2026)", (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1400, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    Future<String> sushi(String meaning) => cards.create(
      'words',
      CardContent(
        type: CardType.vocabulary,
        front: RichContent.plain('寿司'),
        back: RichContent.empty(),
        meanings: [meaning],
        hints: [RichContent.plain('寿司を食べた。')],
      ),
    );
    final other = await sushi('sushi');
    final found = await sushi('vinegared rice');
    await pumpApp(
      tester,
      testDependencies(
        studysetGateway: FakeStudysetGateway()
          ..receiveRemoteChange(
            'words',
            encodeStudysetPayload(
              StudysetContent(
                title: 'Words',
                description: RichContent.empty(),
                frontLanguage: 'ja',
                backLanguage: 'en',
              ),
            ),
          ),
        cardGateway: cardGateway,
        dictionaryGateway: FakeDictionaryGateway(
          words: [
            word('1385430', '寿司', reading: 'すし', glosses: ['sushi']),
          ],
        ),
      ),
      location: RoutePaths.cardBrowser('words'),
    );
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Search'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'vinegared');
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('More'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add readings to hints'));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('Only the card shown gets them.'),
      findsOneWidget,
    );
    await tester.tap(find.text('Add readings'));
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();

    expect(
      (await cards.byId(found))!.content.hints.single,
      isNot(RichContent.plain('寿司を食べた。')),
    );
    expect(
      (await cards.byId(other))!.content.hints.single,
      RichContent.plain('寿司を食べた。'),
      reason: 'the search left it out',
    );
  });

  testWidgets('a studyset in neither language has no such entry', (
    tester,
  ) async {
    await show(tester);

    await tester.tap(find.byTooltip('More'));
    await tester.pumpAndSettle();
    expect(find.text('Add readings to hints'), findsNothing);
  });

  testWidgets('a search narrows the cards, by reading too; one finding '
      'nothing offers to clear it', (tester) async {
    await show(tester);

    await tester.tap(find.byTooltip('Search'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'neko');
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();
    expect(find.text('cat'), findsOneWidget);
    expect(find.text('to eat'), findsNothing);

    await tester.enterText(find.byType(TextField), 'zebra');
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();
    expect(find.text('No flashcards match'), findsOneWidget);
    await tester.tap(find.text('Clear search & filters'));
    await tester.pumpAndSettle();
    expect(find.text('to eat'), findsOneWidget);
  });

  testWidgets(
    'the filters narrow them to a kind, at once, the chip naming it',
    (tester) async {
      await show(tester);

      await tester.tap(find.byTooltip('Filter'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Words only'));
      await tester.tap(find.byTooltip('Close'));
      await tester.pumpAndSettle();

      expect(find.text('Tokyo', findRichText: true), findsNothing);
      expect(find.text('cat'), findsOneWidget);
      // What narrows shows, a tap taking it off; the button counts it.
      expect(
        find.descendant(
          of: find.byType(CardFilterButton),
          matching: find.text('1'),
        ),
        findsOneWidget,
      );
      await tester.tap(find.widgetWithText(InputChip, 'Words only'));
      await tester.pumpAndSettle();
      expect(find.text('Tokyo', findRichText: true), findsOneWidget);
      expect(find.byType(InputChip), findsNothing);
    },
  );

  // The developer's feedback of 18 Dec 2026 (F23).
  testWidgets('one filter button opens Type, Tag and Status in a switch, '
      'each narrowing at once', (tester) async {
    late String verbs;
    await show(
      tester,
      before: () async {
        verbs = await tags.create('verbs');
        final words = await cards.cardsOf('japanese');
        await tags.addTags({
          words.singleWhere((c) => c.content.reading == 'たべる').id: {verbs},
        });
      },
    );
    expect(find.byType(FilterChip), findsNothing);

    await tester.tap(find.byTooltip('Filter'));
    await tester.pumpAndSettle();
    expect(find.text('Type'), findsOneWidget);
    expect(find.text('Tag'), findsOneWidget);
    expect(find.text('Status'), findsOneWidget);

    await tester.tap(find.text('Tag'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('verbs'));
    await tester.pumpAndSettle();
    expect(find.text('Tag •'), findsOneWidget);
    await tester.tap(find.text('Status'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('New'));
    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();

    expect(find.text('to eat'), findsOneWidget);
    expect(find.text('cat'), findsNothing);
    expect(find.widgetWithText(InputChip, 'verbs'), findsOneWidget);
    expect(find.widgetWithText(InputChip, 'New'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(CardFilterButton),
        matching: find.text('2'),
      ),
      findsOneWidget,
    );

    await tester.tap(find.byTooltip('Filter'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Clear filters'));
    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();
    expect(find.text('cat'), findsOneWidget);
  });

  testWidgets("the filters' switch holds still as Type, Tag and Status, of "
      "different lengths, take turns (the developer's, 19 Dec 2026)", (
    tester,
  ) async {
    await show(
      tester,
      before: () async {
        final made = {
          for (final name in ['verbs', 'nouns', 'n5', 'n4', 'food', 'travel'])
            await tags.create(name),
        };
        final words = await cards.cardsOf('japanese');
        await tags.addTags({words.first.id: made});
      },
    );
    await tester.tap(find.byTooltip('Filter'));
    await tester.pumpAndSettle();
    final at = tester.getTopLeft(find.text('Type'));
    for (final part in ['Tag', 'Status', 'Type']) {
      await tester.tap(find.text(part));
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(find.text('Type')), at, reason: part);
    }
  });

  testWidgets('a character shows its meanings and readings, and the filter '
      'finds characters alone', (tester) async {
    await cards.create(
      'japanese',
      CardContent(
        type: CardType.character,
        front: RichContent.plain('食'),
        back: RichContent.empty(),
        meanings: const ['eat'],
        onReadings: const ['ショク'],
        kunReadings: const ['た.べる'],
      ),
    );
    await show(tester);

    final answer = find.text('eat\nOn: ショク\nKun: た.べる');
    expect(answer, findsOneWidget);
    await tester.tap(find.byTooltip('Filter'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Characters only'));
    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();
    expect(find.text('cat'), findsNothing);
    expect(answer, findsOneWidget);

    // A kun reading is found without its okurigana dot.
    await tester.tap(find.byTooltip('Search'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'taberu');
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();
    expect(answer, findsOneWidget);
  });

  testWidgets('cards behind the dictionary say so, and take its '
      'corrections at a tap', (tester) async {
    tester.view.physicalSize = const Size(1400, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await cards.create(
      'words',
      CardContent(
        type: CardType.vocabulary,
        front: RichContent.plain('食べる'),
        back: RichContent.empty(),
        reading: 'たべる',
        senses: const [
          VocabularySense(glosses: ['to eat']),
        ],
        entry: (source: 'jmdict', id: '1358280'),
        entryVersion: 'v1',
      ).normalized,
    );
    await pumpApp(
      tester,
      testDependencies(
        studysetGateway: FakeStudysetGateway()
          ..receiveRemoteChange(
            'words',
            encodeStudysetPayload(
              StudysetContent(
                title: 'Words',
                description: RichContent.empty(),
                frontLanguage: 'ja',
                backLanguage: 'en',
              ),
            ),
          ),
        cardGateway: cardGateway,
        dictionaryGateway: FakeDictionaryGateway(
          words: [
            word(
              '1358280',
              '食べる',
              reading: 'たべる',
              glosses: ['to eat', 'to consume'],
              version: 'v2',
            ),
          ],
        ),
      ),
      location: RoutePaths.cardBrowser('words'),
    );
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();

    expect(
      find.text(
        '1 card is behind the dictionary: its entry was corrected since it '
        'was made.',
      ),
      findsOneWidget,
    );
    expect(find.byType(LoadingDash), findsNothing);
    final writing = cardGateway.holdRevisions = Completer<void>();
    await tester.tap(find.text('Take the corrections'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(
      find.byType(LoadingDash),
      findsOneWidget,
      reason:
          'a dash runs under the filters while they go in (the '
          "developer's, 27 Nov 2026)",
    );

    cardGateway.holdRevisions = null;
    writing.complete();
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();

    expect(find.byType(LoadingDash), findsNothing);
    expect(find.text('1 card updated.'), findsOneWidget);
    expect(find.text('Take the corrections'), findsNothing);
    final updated = (await cards.cardsOf('words')).single.content;
    expect(updated.meanings, ['to eat', 'to consume']);
    expect(updated.entryVersion, 'v2');
  });

  testWidgets('cards chosen are deleted together, and Undo brings them '
      'back', (tester) async {
    await show(tester);

    await tester.tap(find.byTooltip('Select'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('to eat'));
    await tester.tap(find.text('cat'));
    await tester.pumpAndSettle();
    expect(find.text('2 selected'), findsOneWidget);
    // The level of actions that fits shows; the others wait unseen.
    await tester.tap(find.text('Delete').hitTestable());
    await tester.pumpAndSettle();

    expect(find.text('2 flashcards deleted'), findsOneWidget);
    expect(find.text('cat'), findsNothing);
    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(find.text('cat'), findsOneWidget);
  });

  testWidgets('the detail view shows one card beside the list, the next a '
      'tap away; it stays chosen on this device', (tester) async {
    await show(tester);

    await tester.tap(find.byTooltip('Detail'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Next'), findsOneWidget);
    await tester.tap(find.byTooltip('Next'));
    await tester.pumpAndSettle();

    expect(find.text('Tokyo', findRichText: true), findsWidgets);
  });

  testWidgets('in the detail view the list follows the card shown, down '
      'and back up', (tester) async {
    for (var i = 1; i <= 40; i++) {
      await cards.create(
        'japanese',
        CardContent(
          front: RichContent.plain('Question $i'),
          back: RichContent.plain('Answer $i'),
        ),
      );
    }
    await show(tester);
    await tester.tap(find.byTooltip('Detail'));
    await tester.pumpAndSettle();
    final list = tester.getRect(find.byType(ListView).first);
    void expectInView(String front) {
      final tile = tester.getRect(find.text(front).first);
      expect(tile.top, greaterThanOrEqualTo(list.top));
      expect(tile.bottom, lessThanOrEqualTo(list.bottom));
    }

    // From the first of the 40, made before the three of every test.
    for (var i = 0; i < 38; i++) {
      await tester.tap(find.byTooltip('Next'));
      await tester.pumpAndSettle();
    }
    expectInView('Question 39');
    for (var i = 0; i < 30; i++) {
      await tester.tap(find.byTooltip('Previous'));
      await tester.pumpAndSettle();
    }
    expectInView('Question 9');
  });

  testWidgets('on a phone, what can be done to the chosen cards sits at '
      "the screen's foot, and one card shows above a strip of them", (
    tester,
  ) async {
    await show(tester, width: 400);

    await tester.tap(find.byTooltip('Select'));
    await tester.pumpAndSettle();
    expect(find.text('Move'), findsOneWidget);
    expect(find.text('Edit tags'), findsOneWidget);
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Detail'));
    await tester.pumpAndSettle();
    expect(find.byType(PageView), findsOneWidget);
    expect(find.byTooltip('Next'), findsNothing);
  });

  testWidgets('from the expanded window on, what can be done to the chosen '
      "cards ends at the row's end", (tester) async {
    await show(tester);

    await tester.tap(find.byTooltip('Select'));
    await tester.pumpAndSettle();

    final done = tester.getRect(
      find.widgetWithText(FilledButton, 'Done').hitTestable(),
    );
    final row = tester.getRect(find.byTooltip('Select').first);
    expect(done.right, moreOrLessEquals(row.right, epsilon: 4));
  });

  testWidgets('on a phone in the detail view, choosing cards shows the '
      'grid, where a tap chooses a card rather than opening it; Done '
      'returns to the detail', (tester) async {
    await show(tester, width: 400);
    await tester.tap(find.byTooltip('Detail'));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Select'));
    await tester.pumpAndSettle();
    expect(find.byType(PageView), findsNothing);
    await tester.tap(find.text('cat'));
    await tester.pumpAndSettle();
    expect(find.text('1 selected'), findsOneWidget);
    expect(find.byType(CardComposerScreen), findsNothing);

    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    expect(find.byType(PageView), findsOneWidget);
  });

  // The developer's feedback of 18 Dec 2026 (F21, F25, F26).
  group('choosing cards', () {
    Future<void> choose(WidgetTester tester, List<String> cards) async {
      await tester.tap(find.byTooltip('Select'));
      await tester.pumpAndSettle();
      for (final card in cards) {
        await tester.tap(find.text(card));
      }
      await tester.pumpAndSettle();
    }

    testWidgets('only Done is filled: Delete is outlined as Move; no hint '
        'about choosing a range shows', (tester) async {
      await show(tester);
      await choose(tester, ['cat']);

      expect(
        find.widgetWithText(OutlinedButton, 'Delete').hitTestable(),
        findsOneWidget,
      );
      expect(
        find.widgetWithText(OutlinedButton, 'Move').hitTestable(),
        findsOneWidget,
      );
      expect(
        find.widgetWithText(FilledButton, 'Delete').hitTestable(),
        findsNothing,
      );
      expect(
        find.widgetWithText(FilledButton, 'Done').hitTestable(),
        findsOneWidget,
      );
      expect(find.textContaining('in between'), findsNothing);
    });

    testWidgets('as the window narrows the actions fold one by one into the '
        '⋮ menu, from the last', (tester) async {
      // Wide: the test's font is wider than any real one.
      await show(tester, width: 2000);
      await choose(tester, ['cat']);
      for (final action in ['Move', 'Edit tags', 'Delete', 'Reset progress']) {
        expect(
          find.widgetWithText(OutlinedButton, action).hitTestable(),
          findsOneWidget,
          reason: action,
        );
      }
    });

    testWidgets('narrower, Reset progress is the first to fold into ⋮', (
      tester,
    ) async {
      await show(tester, width: 1350);
      await choose(tester, ['cat']);
      expect(
        find.widgetWithText(OutlinedButton, 'Move').hitTestable(),
        findsOneWidget,
      );
      expect(
        find.widgetWithText(OutlinedButton, 'Reset progress').hitTestable(),
        findsNothing,
      );
      await tester.tap(find.byTooltip('More actions').hitTestable());
      await tester.pumpAndSettle();
      expect(
        find.widgetWithText(MenuItemButton, 'Reset progress'),
        findsOneWidget,
      );
    });

    testWidgets('Edit tags shows every tag, those all the chosen cards have '
        'ticked and those only some have dashed; ticking gives it to all, '
        'unticking takes it from all', (tester) async {
      late String eat;
      late String cat;
      await show(
        tester,
        before: () async {
          final verbs = await tags.create('verbs');
          final animals = await tags.create('animals');
          await tags.create('jlpt-n5');
          final words = await cards.cardsOf('japanese');
          eat = words.singleWhere((c) => c.content.reading == 'たべる').id;
          cat = words.singleWhere((c) => c.content.reading == 'ねこ').id;
          await tags.addTags({
            eat: {verbs},
            cat: {verbs, animals},
          });
        },
      );
      await choose(tester, ['to eat', 'cat']);

      await tester.tap(
        find.widgetWithText(OutlinedButton, 'Edit tags').hitTestable(),
      );
      await tester.pumpAndSettle();
      FilterChip chip(String name) => tester.widget<FilterChip>(
        find.widgetWithText(FilterChip, name),
      );
      expect(chip('verbs').selected, isTrue);
      expect(chip('animals').selected, isFalse);
      expect(
        find.descendant(
          of: find.widgetWithText(FilterChip, 'animals'),
          matching: find.byIcon(LucideIcons.minus),
        ),
        findsOneWidget,
        reason: 'on some of them',
      );
      expect(chip('jlpt-n5').selected, isFalse);

      await tester.tap(find.widgetWithText(FilterChip, 'animals'));
      await tester.tap(find.widgetWithText(FilterChip, 'verbs'));
      await tester.pump();
      await tester.tap(
        find.widgetWithText(FilledButton, 'Apply').hitTestable(),
      );
      await tester.pumpAndSettle();

      expect(find.text('Changed the tags of 2 flashcards'), findsOneWidget);
      final tagging = await tags.read();
      expect(tagging.of(eat).map((t) => t.name), ['animals']);
      expect(tagging.of(cat).map((t) => t.name), ['animals']);
    });
  });

  // The developer's feedback of 18 Dec 2026 (F22, F24, F27), after Vaia's.
  group('its layout', () {
    testWidgets('on a phone the cards are a list, one a row, its button a '
        'list; wider, a grid', (tester) async {
      await show(tester, width: 400);
      expect(find.byTooltip('List'), findsOneWidget);
      expect(find.byTooltip('Grid'), findsNothing);
      final cat = tester.getRect(
        find.ancestor(of: find.text('cat'), matching: find.byType(CardPreview)),
      );
      expect(cat.width, greaterThan(400 - 40));

      await show(tester);
      expect(find.byTooltip('Grid'), findsOneWidget);
    });

    testWidgets("on a phone, Editor and Study sit at the screen's foot, "
        'not in the app bar; choosing cards puts its actions there', (
      tester,
    ) async {
      await show(tester, width: 400);
      final bar = tester.getRect(find.byType(AppBar));
      final study = tester.getRect(find.text('Study'));
      final editor = tester.getRect(find.text('Editor'));
      expect(study.top, greaterThan(1600 - 120));
      expect(editor.top, greaterThan(1600 - 120));
      expect(editor.left, lessThan(study.left));
      expect(study.top, greaterThan(bar.bottom));

      await tester.tap(find.byTooltip('Select'));
      await tester.pumpAndSettle();
      expect(find.text('Study'), findsNothing);
      expect(find.text('Move'), findsOneWidget);
    });

    testWidgets('wider, the search sits between Editor and ⋮ and opens '
        'over Study and Editor, which stay where they are', (tester) async {
      await show(tester);
      final study = tester.getRect(find.text('Study'));
      final search = tester.getRect(find.byTooltip('Search'));
      final more = tester.getRect(find.byTooltip('More'));
      expect(study.right, lessThan(search.left));
      expect(search.right, lessThanOrEqualTo(more.left));

      await tester.tap(find.byTooltip('Search'));
      await tester.pumpAndSettle();
      expect(find.text('Study').hitTestable(), findsNothing);
      expect(tester.getRect(find.byTooltip('More')), more);
    });
  });
}
