import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:halkyone_halkyon_core/feature/card/data/card_repository.dart';
import 'package:halkyone_halkyon_core/feature/card/model/card_content.dart';
import 'package:halkyone_halkyon_core/feature/studyset/data/studyset_payload.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset_content.dart';
import 'package:halkyone_halkyon_core/feature/tag/data/tag_repository.dart';
import 'package:halkyone_halkyon_core/testing.dart';
import 'package:halkyone_halkyon_flutter/src/core/router/route_paths.dart';
import 'package:halkyone_halkyon_flutter/src/feature/settings/data/settings_repository.dart';
import 'package:halkyone_halkyon_flutter/src/feature/tag/widget/tag_chip.dart';
import 'package:material_ui/material_ui.dart' hide Card;

import '../../../support/fake_settings_gateway.dart';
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

void main() {
  late FakeCardGateway cardGateway;
  late FakeTagGateway tagGateway;
  late FakeSettingsGateway settingsGateway;
  late CardRepository cards;
  late TagRepository tags;

  setUp(() {
    cardGateway = FakeCardGateway();
    tagGateway = FakeTagGateway();
    settingsGateway = FakeSettingsGateway();
    cards = CardRepository(cardGateway);
    tags = TagRepository(tagGateway);
  });
  tearDown(() async {
    await tags.dispose();
    await cards.dispose();
  });

  /// A card in the studyset `japanese` with [front], and the tags [named].
  Future<String> tagged(String front, [List<String> named = const []]) async {
    final id = await cards.create(
      'japanese',
      CardContent(front: paragraph(front), back: paragraph('')),
    );
    await tags.setTagsOf(id, {
      for (final name in named) await tags.create(name),
    });
    return id;
  }

  /// Opens the studyset `japanese` (or [studysetId]), with the cards and
  /// tags the test stored through [cards] and [tags]: the app reads them
  /// from the same gateways.
  Future<void> showList(
    WidgetTester tester, {
    String studysetId = 'japanese',
  }) async {
    // Wide enough for the flashcards' filter beside four tabs, in the test
    // font's square letters.
    tester.view.physicalSize = const Size(1600, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    ByteData titled(String title) => encodeStudysetPayload(
      StudysetContent(title: title, description: RichContent.empty()),
    );
    final studysets = FakeStudysetGateway()
      ..receiveRemoteChange('japanese', titled('Japanese'))
      ..receiveRemoteChange('kana', titled('Kana'), parentId: 'japanese')
      ..receiveRemoteChange('french', titled('French'));
    await pumpApp(
      tester,
      testDependencies(
        studysetGateway: studysets,
        cardGateway: cardGateway,
        tagGateway: tagGateway,
        settingsGateway: settingsGateway,
      ),
      location: RoutePaths.studyset(studysetId),
    );
    // Flushes the description view's timers.
    await tester.pump(const Duration(seconds: 1));
  }

  /// Opens the card with [front] in its editor.
  Future<void> openCard(WidgetTester tester, String front) async {
    await tester.tap(find.text(front));
    await tester.pump();
    // Flushes the editor's timers.
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
  }

  /// Opens the tags sheet from the card list's menu.
  Future<void> manageTags(WidgetTester tester) async {
    // The menu as it shows; the folded ways of showing the tools are there
    // too, unseen.
    await tester.tap(find.byTooltip('More').hitTestable());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Manage tags'));
    // A menu item acts once the menu has closed, a frame later.
    await tester.pump();
    await tester.pump();
    await tester.pumpAndSettle();
  }

  Finder chip<T extends Widget>(String label) => find.widgetWithText(T, label);

  bool selected(WidgetTester tester, String label) =>
      tester.widget<FilterChip>(chip<FilterChip>(label)).selected;

  testWidgets('a tag created in the picker is chosen, and leaving the '
      'composer gives it to the card, which the list then shows', (
    tester,
  ) async {
    await tagged('猫');
    await showList(tester);
    await openCard(tester, '猫');

    await tester.tap(find.text('Add tags'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, 'Noun');
    await tester.pump();
    // The tag keeps the case typed.
    await tester.tap(find.text('Create "Noun"'));
    await tester.pumpAndSettle();
    expect(find.text('Create tag'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Create'));
    await tester.pumpAndSettle();
    expect(selected(tester, 'Noun'), isTrue);
    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();

    expect(chip<TagChip>('Noun'), findsOneWidget);
    // Leaving the composer saves the card.
    await tester.tap(find.byType(BackButton));
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();

    expect(find.widgetWithText(TagLabel, 'Noun'), findsOneWidget);
  });

  testWidgets("the picker lists the card's own tags first, staying put as "
      "they are tapped (the developer's, 1 Dec 2026)", (tester) async {
    await tagged('猫', ['verb']);
    await tags.create('adjective');
    await tags.create('noun');
    await showList(tester);
    await openCard(tester, '猫');

    await tester.tap(find.text('Tags'));
    await tester.pumpAndSettle();
    List<String> order() => [
      for (final chip in tester.widgetList<SelectableTagChip>(
        find.byType(SelectableTagChip),
      ))
        chip.tag.name,
    ];
    expect(order(), ['verb', 'adjective', 'noun']);

    await tester.tap(chip<FilterChip>('verb'));
    await tester.tap(chip<FilterChip>('noun'));
    await tester.pump();
    expect(order(), ['verb', 'adjective', 'noun']);
    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(BackButton));
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
  });

  testWidgets('the picker narrows the tags to those starting with what is '
      'typed, and taking a tag away can be saved', (tester) async {
    await tagged('猫', ['verb']);
    await tags.create('noun');
    await tags.create('adjective');
    await showList(tester);
    await openCard(tester, '猫');

    await tester.tap(find.text('Tags'));
    await tester.pumpAndSettle();
    expect(selected(tester, 'verb'), isTrue);
    expect(selected(tester, 'noun'), isFalse);
    await tester.enterText(find.byType(TextField).last, 'v');
    await tester.pump();
    expect(chip<FilterChip>('noun'), findsNothing);
    expect(chip<FilterChip>('adjective'), findsNothing);
    await tester.tap(chip<FilterChip>('verb'));
    await tester.pump();
    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();

    expect(find.text('Add tags'), findsOneWidget);
    await tester.tap(find.byType(BackButton));
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(TagLabel, 'verb'), findsNothing);
  });

  testWidgets('managing tags: each with its count; renaming to an existing '
      'name says it merges; deleting asks and can be undone', (tester) async {
    await tagged('猫', ['noun']);
    await tags.create('verb');
    await showList(tester);
    await manageTags(tester);

    expect(find.text('noun (1)'), findsOneWidget);
    expect(find.text('verb (0)'), findsOneWidget);

    await tester.tap(find.byTooltip('Edit tag').first);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, 'Verb');
    await tester.pump();
    expect(
      find.text(
        "There is a tag 'verb' already: saving merges this one into it.",
      ),
      findsOneWidget,
    );
    await tester.enterText(find.byType(TextField).last, 'nouns');
    await tester.pump();
    await tester.tap(find.widgetWithText(FilledButton, 'Save'));
    await tester.pumpAndSettle();
    expect(find.text('nouns (1)'), findsOneWidget);

    await tester.tap(find.byTooltip('Delete tag').first);
    await tester.pumpAndSettle();
    expect(find.text("Delete the tag 'nouns'?"), findsOneWidget);
    expect(
      find.text('It is removed from 1 flashcard, on all your devices.'),
      findsOneWidget,
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
    await tester.pumpAndSettle();
    expect(find.text('nouns (1)'), findsNothing);
    expect(find.text("Deleted the tag 'nouns'"), findsOneWidget);

    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(find.text('nouns (1)'), findsOneWidget);
  });

  // The developer's, 18 Dec 2026: a book's chapter tags stay in its studyset.
  testWidgets("a studyset's Manage tags shows the tags of its cards and of "
      "those inside it, and those of no card, not other studysets' tags", (
    tester,
  ) async {
    await tagged('猫', ['noun']);
    final kana = await cards.create(
      'kana',
      CardContent(front: paragraph('あ'), back: paragraph('a')),
    );
    await tags.setTagsOf(kana, {await tags.create('hiragana')});
    final french = await cards.create(
      'french',
      CardContent(front: paragraph('chat'), back: paragraph('cat')),
    );
    await tags.setTagsOf(french, {await tags.create('chapitre 1')});
    await tags.create('unused');
    await showList(tester);
    await manageTags(tester);

    expect(find.text('noun (1)'), findsOneWidget);
    expect(find.text('hiragana (1)'), findsOneWidget);
    expect(find.text('unused (0)'), findsOneWidget);
    expect(find.textContaining('chapitre'), findsNothing);
  });

  // The developer's, 18 Dec 2026: the card editor's tags as Manage tags',
  // from the card's whole tree, so that a topic finds its siblings' tags.
  testWidgets("a card's tags are chosen among those of its whole tree, of "
      "no card and its own, not other studysets' tags", (tester) async {
    await tagged('猫', ['noun']);
    final kana = await cards.create(
      'kana',
      CardContent(front: paragraph('あ'), back: paragraph('a')),
    );
    await tags.setTagsOf(kana, {await tags.create('hiragana')});
    final french = await cards.create(
      'french',
      CardContent(front: paragraph('chat'), back: paragraph('cat')),
    );
    await tags.setTagsOf(french, {
      await tags.create('chapitre 1'),
      await tags.create('animal'),
    });
    // a tag of another studyset's the card already has
    await tags.setTagsOf(kana, {
      await tags.create('hiragana'),
      await tags.create('animal'),
    });
    await tags.create('unused');
    await showList(tester, studysetId: 'kana');
    await openCard(tester, 'あ');

    await tester.tap(find.text('Tags'));
    await tester.pumpAndSettle();
    final offered = [
      for (final chip in tester.widgetList<SelectableTagChip>(
        find.byType(SelectableTagChip),
      ))
        chip.tag.name,
    ];
    expect(offered, unorderedEquals(['hiragana', 'animal', 'noun', 'unused']));
  });

  testWidgets('with tags made for Jellyfin, Manage tags offers to hide them '
      'while studying; hidden, they show faint there and in the picker', (
    tester,
  ) async {
    await tagged('猫', ['noun']);
    await tags.create('あかね噺', fromJellyfin: true);
    await showList(tester);
    await manageTags(tester);

    double opacityOf(String text) =>
        tester
            .widgetList<Opacity>(
              find.ancestor(
                of: find.text(text),
                matching: find.byType(Opacity),
              ),
            )
            .firstOrNull
            ?.opacity ??
        1;

    final hide = find.widgetWithText(
      SwitchListTile,
      'Hide tags from Jellyfin while studying',
    );
    expect(hide, findsOneWidget);
    expect(tester.widget<SwitchListTile>(hide).value, isFalse);
    expect(opacityOf('あかね噺 (0)'), 1);

    await tester.tap(hide);
    await tester.pumpAndSettle();

    expect(tester.widget<SwitchListTile>(hide).value, isTrue);
    expect(opacityOf('あかね噺 (0)'), lessThan(1));
    expect(opacityOf('noun (1)'), 1);
    final settings = SettingsRepository(settingsGateway);
    addTearDown(settings.dispose);
    expect((await settings.read()).hideJellyfinTags, isTrue);
  });

  testWidgets('without tags made for Jellyfin, there is nothing to hide', (
    tester,
  ) async {
    await tagged('猫', ['noun']);
    await showList(tester);
    await manageTags(tester);

    expect(find.byType(SwitchListTile), findsNothing);
  });

  testWidgets('a new tag cannot take a name that exists', (tester) async {
    await tags.create('noun');
    await tagged('猫');
    await showList(tester);
    await manageTags(tester);

    await tester.tap(find.text('Add tag'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, ' Noun');
    await tester.pump();

    expect(find.text("The tag 'noun' exists already."), findsOneWidget);
    expect(
      tester
          .widget<FilledButton>(find.widgetWithText(FilledButton, 'Create'))
          .onPressed,
      isNull,
    );
  });

  testWidgets('the cards narrow to those with a tag, among the tags they '
      'have, by the filter beside their options, and say so only then', (
    tester,
  ) async {
    await tagged('猫', ['noun']);
    await tagged('食べる', ['verb']);
    await tags.create('unused');
    await showList(tester);

    final filter = find.byTooltip('Filter').hitTestable();
    expect(
      tester.getCenter(filter).dx,
      lessThan(tester.getCenter(find.byTooltip('More').hitTestable()).dx),
    );
    expect(find.byType(InputChip), findsNothing);
    expect(chip<FilterChip>('Tag'), findsNothing);
    await tester.tap(filter);
    await tester.pumpAndSettle();
    // The card browser's sheet: Type, Tag and Status in a switch.
    await tester.tap(find.text('Tag'));
    await tester.pumpAndSettle();
    expect(find.text('unused'), findsNothing);
    await tester.tap(find.widgetWithText(RadioListTile<int>, 'verb'));
    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();

    expect(find.text('食べる'), findsOneWidget);
    expect(find.text('猫'), findsNothing);

    final narrowed = chip<InputChip>('verb');
    expect(narrowed, findsOneWidget);
    await tester.tap(filter);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tag •'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('All tags'));
    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();
    expect(find.text('猫'), findsOneWidget);
    expect(find.byType(InputChip), findsNothing);

    await tester.tap(filter);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tag'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(RadioListTile<int>, 'verb'));
    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();
    await tester.tap(narrowed);
    await tester.pumpAndSettle();
    expect(find.text('猫'), findsOneWidget, reason: 'the chip takes it off');
  });

  testWidgets('without tags the filters have no Tag, Type and Status '
      'staying', (tester) async {
    await tagged('猫');
    await showList(tester);

    await tester.tap(find.byTooltip('Filter').hitTestable());
    await tester.pumpAndSettle();
    expect(find.text('Type'), findsOneWidget);
    expect(find.text('Tag'), findsNothing);
    expect(find.text('Status'), findsOneWidget);
  });
}
