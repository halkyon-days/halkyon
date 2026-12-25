import 'package:clock/clock.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_app/testing.dart';
import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:halkyone_halkyon_core/core/citation/model/source.dart';
import 'package:halkyone_halkyon_core/feature/card/data/card_repository.dart';
import 'package:halkyone_halkyon_core/feature/card/model/card_content.dart';
import 'package:halkyone_halkyon_core/feature/jellyfin/model/jellyfin.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/data/learning_path_repository.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/model/exercise.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/model/learning_path.dart';
import 'package:halkyone_halkyon_core/feature/learning_path/model/step_content.dart';
import 'package:halkyone_halkyon_core/feature/note/data/note_repository.dart';
import 'package:halkyone_halkyon_core/feature/note/model/note_content.dart';
import 'package:halkyone_halkyon_core/feature/pdf_source/data/pdf_source_payload.dart';
import 'package:halkyone_halkyon_core/feature/pdf_source/model/pdf_source.dart';
import 'package:halkyone_halkyon_core/feature/study/model/studyset_study_options.dart';
import 'package:halkyone_halkyon_core/feature/studyset/data/studyset_payload.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/exam_plan.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset_content.dart';
import 'package:halkyone_halkyon_core/testing.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/core/dependencies/person_dependencies.dart';
import 'package:halkyone_halkyon_flutter/src/core/router/route_paths.dart';
import 'package:halkyone_halkyon_flutter/src/core/widget/pill_switch.dart';
import 'package:halkyone_halkyon_flutter/src/feature/card/widget/card_list.dart';
import 'package:halkyone_halkyon_flutter/src/feature/jellyfin/widget/cover_card.dart';
import 'package:halkyone_halkyon_flutter/src/feature/learning_path/model/progress.dart';
import 'package:halkyone_halkyon_flutter/src/feature/learning_path/widget/path_runner_screen.dart';
import 'package:halkyone_halkyon_flutter/src/feature/pdf_source/widget/pdf_reader_screen.dart';
import 'package:halkyone_halkyon_flutter/src/feature/publish/widget/share_button.dart';
import 'package:halkyone_halkyon_flutter/src/feature/settings/data/settings_repository.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/model/rating.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/widget/study_progress.dart';
import 'package:halkyone_halkyon_flutter/src/feature/studyset/bloc/exam_cubit.dart';
import 'package:halkyone_halkyon_flutter/src/feature/studyset/widget/library_screen.dart';
import 'package:halkyone_halkyon_flutter/src/feature/studyset/widget/license_footer.dart';
import 'package:halkyone_halkyon_flutter/src/feature/studyset/widget/studyset_breadcrumb.dart';
import 'package:halkyone_halkyon_flutter/src/feature/studyset/widget/studyset_navigation.dart';
import 'package:halkyone_halkyon_flutter/src/feature/studyset/widget/studyset_panel_parts.dart';
import 'package:halkyone_halkyon_flutter/src/feature/studyset/widget/studyset_parts.dart';
import 'package:halkyone_halkyon_flutter/src/feature/studyset/widget/studyset_rail.dart';
import 'package:halkyone_halkyon_flutter/src/feature/studyset/widget/studyset_screen.dart';
import 'package:halkyone_halkyon_flutter/src/feature/studyset/widget/studyset_side_panel.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../support/fake_jellyfin.dart';
import '../../../support/fake_settings_gateway.dart';
import '../../../support/pump_app.dart';
import '../../../support/sample_episode.dart';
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
  late FakeStudysetGateway gateway;
  late FakeCardGateway cardGateway;
  late FakeLearningPathGateway pathGateway;
  late FakeNoteGateway noteGateway;
  late FakePdfSourceGateway pdfGateway;

  setUp(() {
    noteGateway = FakeNoteGateway();
    pdfGateway = FakePdfSourceGateway();
    gateway = FakeStudysetGateway();
    cardGateway = FakeCardGateway();
    pathGateway = FakeLearningPathGateway();
  });

  /// Shows the app at [location] in a window [width] wide. Every person
  /// shares the gateways unless [auth] is given; then each gets their own.
  Future<void> showApp(
    WidgetTester tester, {
    String location = RoutePaths.library,
    double width = 1200,
    FakeAuthGateway? auth,
    FakeJellyfinGateway? jellyfin,
  }) async {
    tester.view.physicalSize = Size(width, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await pumpApp(
      tester,
      auth == null
          ? testDependencies(
              studysetGateway: gateway,
              cardGateway: cardGateway,
              pathGateway: pathGateway,
              noteGateway: noteGateway,
              pdfGateway: pdfGateway,
              jellyfinGateway: jellyfin,
              jellyfinStore: jellyfin == null ? null : signedInJellyfin(),
            )
          : testDependencies(
              authGateway: auth,
            ),
      location: location,
    );
    // Flushes the description view's timers.
    await tester.pump(const Duration(seconds: 1));
  }

  /// A studyset on this device before the app starts.
  void stored(
    String id,
    String title, {
    String? parent,
    String position = 'a0',
    RichContent? description,
    String? license,
    String? licenseHolder,
    int? licenseYear,
    List<Source> bibliography = const [],
    String? frontLanguage,
    String? backLanguage,
    String? colorName,
    List<ExamPlan> examPlans = const [],
    ExamChoice? exam,
    DateTime? starredAt,
  }) => gateway.receiveRemoteChange(
    id,
    encodeStudysetPayload(
      StudysetContent(
        title: title,
        description: description ?? RichContent.empty(),
        colorName: colorName,
        license: license,
        licenseHolder: licenseHolder,
        licenseYear: licenseYear,
        bibliography: bibliography,
        frontLanguage: frontLanguage,
        backLanguage: backLanguage,
        examPlans: examPlans,
        exam: exam,
      ),
    ),
    parentId: parent,
    position: position,
    starredAt: starredAt,
  );

  /// The CJK font the studyset's screen sets first.
  String firstCjkFont(WidgetTester tester) => Theme.of(
    tester.element(find.byType(StudysetScreen)),
  ).textTheme.bodyLarge!.fontFamilyFallback!.first;

  /// Opens the studyset titled [title] from the library, so its screen has
  /// the library below it.
  /// The part [name] of the split beside the material (Topics,
  /// Introduction, Bibliography).
  Finder sidePart(String name) => find.descendant(
    of: find.byKey(StudysetSidePanel.switchKey),
    matching: find.text(name),
  );

  /// Shows the part [name] of the split beside the material.
  Future<void> chooseSide(WidgetTester tester, String name) async {
    await tester.tap(sidePart(name));
    await tester.pumpAndSettle();
  }

  Future<void> openFromLibrary(
    WidgetTester tester,
    String title, {
    double width = 1200,
  }) async {
    await showApp(tester, width: width);
    await tester.tap(find.text(title));
    await tester.pumpAndSettle();
  }

  /// Chooses [option] in the studyset's options in the app bar.
  Future<void> choose(WidgetTester tester, String option) async {
    await tester.tap(
      find.descendant(
        of: find.byType(AppBar),
        matching: find.byTooltip('Options'),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text(option));
    await tester.pumpAndSettle();
  }

  Future<String> card(String studysetId, String front) {
    final cards = CardRepository(cardGateway);
    addTearDown(cards.dispose);
    return cards.create(
      studysetId,
      CardContent(front: paragraph(front), back: paragraph('back')),
    );
  }

  group('A studyset whose topics hold its material', () {
    testWidgets("says where an empty tab's material is, each topic with how "
        'much it holds, opening it; Browse lists them all', (tester) async {
      stored('japanese', 'Japanese');
      stored('kana', 'Kana', parent: 'japanese');
      stored('grammar', 'Grammar', parent: 'japanese', position: 'a1');
      stored('particles', 'Particles', parent: 'grammar');
      await card('kana', 'あ');
      await card('kana', 'い');
      await card('particles', 'は');
      await showApp(
        tester,
        location: RoutePaths.studyset('japanese'),
        width: 400,
      );
      await tester.pumpAndSettle();

      expect(find.text('The flashcards are in its topics'), findsOneWidget);
      expect(find.text('No flashcards yet'), findsNothing);
      // At the top of the room below the tabs, where an empty tab says it
      // too, whatever the topics' list takes (the developer's, 27 Nov 2026;
      // both stood in the middle, and so apart).
      final inTopics = tester
          .getTopLeft(find.text('The flashcards are in its topics'))
          .dy;
      await tester.tap(find.text('Notes'));
      await tester.pumpAndSettle();
      expect(find.text('The notes are in its topics'), findsNothing);
      expect(tester.getTopLeft(find.text('No notes yet')).dy, inTopics);
      await tester.tap(find.text('Flashcards'));
      await tester.pumpAndSettle();
      final kana = find.ancestor(
        of: find.text('Kana').last,
        matching: find.byType(ListTile),
      );
      expect(
        find.descendant(of: kana, matching: find.text('2')),
        findsOneWidget,
      );
      // Everything inside a topic counts: Grammar holds Particles' card.
      final grammar = find.ancestor(
        of: find.text('Grammar').last,
        matching: find.byType(ListTile),
      );
      expect(
        find.descendant(of: grammar, matching: find.text('1')),
        findsOneWidget,
      );
      expect(find.text('Browse all 3'), findsOneWidget);
      // The tab counts its own alone.
      expect(
        find.descendant(of: find.byType(Tab), matching: find.text('3')),
        findsNothing,
      );

      await tester.tap(kana);
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: find.byType(StudysetBreadcrumb),
          matching: find.text('Kana'),
        ),
        findsWidgets,
      );
    });

    testWidgets("Browse stays beside the flashcards' tab while they are all "
        'in its topics, opening them all', (
      tester,
    ) async {
      stored('japanese', 'Japanese');
      stored('kana', 'Kana', parent: 'japanese');
      await card('kana', 'あ');
      await showApp(tester, location: RoutePaths.studyset('japanese'));
      await tester.pumpAndSettle();

      expect(find.text('The flashcards are in its topics'), findsOneWidget);
      // The filters narrow its own cards alone, which it hasn't got.
      expect(find.text('Filter'), findsNothing);
      await tester.tap(find.text('Browse').hitTestable());
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      expect(find.text('Japanese — flashcards'), findsOneWidget);
      expect(find.text('With its sub-studysets'), findsOneWidget);
    });

    testWidgets('without flashcards in it or its topics, Browse goes', (
      tester,
    ) async {
      stored('japanese', 'Japanese');
      stored('kana', 'Kana', parent: 'japanese');
      await showApp(tester, location: RoutePaths.studyset('japanese'));
      await tester.pumpAndSettle();

      expect(find.text('No flashcards yet'), findsOneWidget);
      expect(find.text('Browse'), findsNothing);
    });

    testWidgets('an empty tab whose topics hold none of it says so as ever', (
      tester,
    ) async {
      stored('japanese', 'Japanese');
      stored('kana', 'Kana', parent: 'japanese');
      await card('kana', 'あ');
      await showApp(
        tester,
        location: RoutePaths.studyset('japanese'),
        width: 400,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Notes'));
      await tester.pumpAndSettle();

      expect(find.text('No notes yet'), findsOneWidget);
      expect(find.text('The notes are in its topics'), findsNothing);
    });
  });

  group("the offer to add readings to hints (the developer's, 27 Nov "
      '2026)', () {
    Future<SettingsRepository> open(
      WidgetTester tester,
      FakeSettingsGateway settingsGateway, {
      String at = 'japanese',
    }) async {
      tester.view.physicalSize = const Size(1200, 1000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await pumpApp(
        tester,
        testDependencies(
          studysetGateway: gateway,
          cardGateway: cardGateway,
          settingsGateway: settingsGateway,
        ),
        location: RoutePaths.studyset(at),
      );
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      final settings = SettingsRepository(settingsGateway);
      addTearDown(settings.dispose);
      return settings;
    }

    Future<void> hinted(String studysetId) =>
        CardRepository(cardGateway).create(
          studysetId,
          CardContent(
            front: paragraph('寿司'),
            back: paragraph('sushi'),
            hints: [RichContent.plain('寿司を食べた。')],
          ),
        );

    testWidgets('opening a Japanese studyset, from a topic too, whose hints '
        'lack readings offers them once, for its whole tree', (tester) async {
      stored('japanese', 'Japanese', frontLanguage: 'ja', backLanguage: 'en');
      stored('n5', 'N5', parent: 'japanese');
      await hinted('n5');
      final settingsGateway = FakeSettingsGateway();

      final settings = await open(tester, settingsGateway, at: 'n5');

      expect(
        find.textContaining("Some of this studyset's hints have no readings"),
        findsOneWidget,
      );
      expect(
        find.textContaining("Its topics' hints get them too."),
        findsOneWidget,
      );
      await tester.tap(find.text('Not now'));
      await tester.pumpAndSettle();
      expect((await settings.read()).hintReadingsOffered, {'japanese'});
    });

    testWidgets('once offered, on any device, it is offered no more', (
      tester,
    ) async {
      stored('japanese', 'Japanese', frontLanguage: 'ja', backLanguage: 'en');
      await hinted('japanese');
      final settingsGateway = FakeSettingsGateway();
      // Written as another device would, before the app opens.
      await tester.runAsync(() async {
        final before = SettingsRepository(settingsGateway);
        await before.update(
          (settings) => settings.withHintReadingsOffered('japanese'),
        );
        await before.dispose();
      });

      await open(tester, settingsGateway);
      expect(find.text('Not now'), findsNothing);
    });

    testWidgets('a German studyset offers nothing', (tester) async {
      stored('german', 'German', frontLanguage: 'de', backLanguage: 'en');
      await hinted('german');

      await open(tester, FakeSettingsGateway(), at: 'german');
      expect(find.text('Not now'), findsNothing);
    });
  });

  testWidgets('beside the rail on a narrow desktop window, Add material is '
      'an icon, so the app bar fits', (tester) async {
    stored('japanese', 'Japanese');
    await showApp(
      tester,
      location: RoutePaths.studyset('japanese'),
      width: 900,
    );

    expect(find.byTooltip('Add material'), findsOneWidget);
    expect(find.widgetWithText(FilledButton, 'Add material'), findsNothing);
  });

  group('Its colour washes down from the top', () {
    Color? wash(WidgetTester tester) => tester
        .widget<TopGradient>(
          find.descendant(
            of: find.byType(StudysetScreen),
            matching: find.byType(TopGradient),
          ),
        )
        .color;

    testWidgets('its own', (tester) async {
      stored('japanese', 'Japanese', colorName: 'fern');
      await showApp(tester, location: RoutePaths.studyset('japanese'));

      expect(wash(tester), PaletteColor.fern.background);
    });

    testWidgets('the nearest one above it', (tester) async {
      stored('languages', 'Languages', colorName: 'plum');
      stored('japanese', 'Japanese', parent: 'languages');
      await showApp(tester, location: RoutePaths.studyset('japanese'));

      expect(wash(tester), PaletteColor.plum.background);
    });

    testWidgets('cobalt where none has one', (tester) async {
      stored('japanese', 'Japanese');
      await showApp(tester, location: RoutePaths.studyset('japanese'));

      expect(wash(tester), Brand.primary);
    });
  });

  testWidgets('shows where a studyset sits, what it is about, its topics and '
      'its flashcards', (tester) async {
    stored('japanese', 'Japanese');
    stored(
      'kana',
      'Kana',
      parent: 'japanese',
      description: paragraph('The two syllabaries.'),
    );
    stored('hiragana', 'Hiragana', parent: 'kana');

    await showApp(tester, location: RoutePaths.studyset('kana'));

    Finder step(String text) => find.descendant(
      of: find.byType(StudysetBreadcrumb),
      matching: find.text(text),
    );
    // The library is its icon, named by its tooltip (Myrmex's ADR 0033).
    expect(step('Library'), findsNothing);
    expect(
      find.descendant(
        of: find.byType(StudysetBreadcrumb),
        matching: find.byTooltip('Library'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byType(StudysetBreadcrumb),
        matching: find.byIcon(LucideIcons.book),
      ),
      findsOneWidget,
    );
    expect(step('Japanese'), findsOneWidget);
    expect(step('Kana'), findsOneWidget);
    expect(step('›'), findsNWidgets(2));
    // What it is about is a part of the split beside the material, which
    // opens on the topics (the developer's decisions of 10 Nov 2026).
    expect(
      find.textContaining('The two syllabaries.', findRichText: true),
      findsNothing,
    );
    expect(sidePart('Topics'), findsOneWidget);
    expect(find.text('Hiragana'), findsOneWidget);
    expect(find.text('All topics'), findsOneWidget);
    // What the topic and all topics hold: nothing.
    expect(find.text('Empty'), findsNWidgets(2));
    expect(find.text('Flashcards'), findsOneWidget);
    expect(find.text('No flashcards yet'), findsOneWidget);

    await chooseSide(tester, 'Introduction');
    expect(
      find.textContaining('The two syllabaries.', findRichText: true),
      findsOneWidget,
    );
    expect(find.text('Hiragana'), findsNothing);
  });

  // The developer's feedback of 18 Dec 2026.
  testWidgets('the topics and the bibliography come in as a wave, the '
      'introduction written out line by line as its tab opens', (
    tester,
  ) async {
    stored(
      'japanese',
      'Japanese',
      description: paragraph('Learn it all.'),
      bibliography: const [
        Source(authors: 'Tae Kim', year: '2014', title: 'A Guide'),
      ],
    );
    stored('kana', 'Kana', parent: 'japanese');
    await showApp(tester, location: RoutePaths.studyset('japanese'));
    expect(
      find.ancestor(
        of: find.text('Kana'),
        matching: find.byType(StaggeredEntrance),
      ),
      findsOneWidget,
    );

    await tester.tap(sidePart('Introduction'));
    await tester.pump();
    await tester.pump();
    Finder revealing() => find.ancestor(
      of: find.textContaining('Learn it all.', findRichText: true),
      matching: find.byType(ShaderMask),
    );
    expect(revealing(), findsOneWidget);
    await tester.pumpAndSettle();
    expect(revealing(), findsNothing, reason: 'written out whole');

    await chooseSide(tester, 'Bibliography');
    expect(
      find.ancestor(
        of: find.text('Kim, T. (2014). A Guide.'),
        matching: find.byType(StaggeredEntrance),
      ),
      findsOneWidget,
    );
  });

  testWidgets('a step of the way leads up there, and back leads further '
      'up', (tester) async {
    stored('japanese', 'Japanese');
    stored('kana', 'Kana', parent: 'japanese');
    stored('hiragana', 'Hiragana', parent: 'kana');
    await showApp(tester, location: RoutePaths.studyset('hiragana'));

    await tester.tap(find.text('Japanese'));
    await tester.pumpAndSettle();
    expect(
      find.descendant(of: find.byType(AppBar), matching: find.text('Japanese')),
      findsOneWidget,
    );

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byType(StudysetScreen), findsNothing);
  });

  testWidgets('creates a topic, which takes the colour of the studyset it '
      'is in and opens on top of it', (tester) async {
    stored('japanese', 'Japanese');
    await openFromLibrary(tester, 'Japanese');
    expect(find.text('No sub-studysets yet.'), findsOneWidget);

    await tester.tap(find.text('New sub-studyset'));
    await tester.pumpAndSettle();
    // Taking the colour is a box beside the colour.
    expect(
      tester.getRect(find.text('Inherit')).left,
      greaterThan(tester.getRect(find.byType(PaletteColorPicker)).right),
    );
    expect(
      find.text('Choose a subject'),
      findsNothing,
      reason: "a sub-studyset's subject is its top studyset's",
    );
    await tester.enterText(find.widgetWithText(TextField, 'Title'), 'Kana');
    await tester.pump();
    await tester.tap(find.text('Create'));
    await tester.pumpAndSettle();
    final (id, payload) = gateway.writes.last;
    expect(decodeStudysetPayload(payload).colorName, isNull);

    await tester.tap(find.text('Kana'));
    await tester.pumpAndSettle();
    expect(
      find.descendant(of: find.byType(AppBar), matching: find.text('Kana')),
      findsOneWidget,
    );
    expect(id, isNotEmpty);

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(
      find.descendant(of: find.byType(AppBar), matching: find.text('Japanese')),
      findsOneWidget,
    );
  });

  testWidgets('reordering the topics keeps All topics in view', (
    tester,
  ) async {
    stored('japanese', 'Japanese');
    stored('kana', 'Kana', parent: 'japanese');
    stored('kanji', 'Kanji', parent: 'japanese', position: 'a1');
    await openFromLibrary(tester, 'Japanese');

    await tester.tap(find.byTooltip('Reorder'));
    await tester.pumpAndSettle();

    expect(find.byTooltip('Drag to reorder'), findsNWidgets(2));
    expect(find.text('All topics'), findsOneWidget);
  });

  testWidgets("the lines under the split's tabs and the material's run at "
      "one height (the developer's, 27 Nov 2026)", (tester) async {
    stored('japanese', 'Japanese');
    stored('kana', 'Kana', parent: 'japanese');
    await openFromLibrary(tester, 'Japanese', width: 1400);

    final side = tester.getRect(
      find.descendant(
        of: find.byKey(StudysetSidePanel.switchKey),
        matching: find.byType(Divider),
      ),
    );
    final material = tester.getRect(
      find
          .descendant(
            of: find.byType(MaterialPart),
            matching: find.byType(Divider),
          )
          .first,
    );
    expect(side.bottom, material.bottom);
  });

  testWidgets('one topic offers no Reorder (27 Nov 2026)', (tester) async {
    stored('japanese', 'Japanese');
    stored('kana', 'Kana', parent: 'japanese');
    await openFromLibrary(tester, 'Japanese');

    expect(find.text('Kana'), findsWidgets);
    expect(find.byTooltip('Reorder'), findsNothing);
  });

  testWidgets('a long press on a topic opens its options, every '
      "studyset's", (tester) async {
    stored('japanese', 'Japanese');
    stored('kana', 'Kana', parent: 'japanese');
    await openFromLibrary(tester, 'Japanese');

    await tester.longPress(find.text('Kana'));
    await tester.pumpAndSettle();

    for (final option in [
      'Edit',
      'Move to…',
      'Study options',
      'Add to favorites',
      'Import content',
      'Export content',
      'Reset progress',
      'Archive',
      'Delete',
      'More info',
    ]) {
      expect(find.text(option), findsOneWidget, reason: option);
    }
  });

  group("favourites from a studyset's menus, a topic's too (the "
      "developer's, 17 Nov 2026: a topic had none)", () {
    /// When the studyset [id] was starred; null for none.
    Future<DateTime?> starredAt(String id) async =>
        (await gateway.all()).singleWhere((row) => row.id == id).starredAt;

    /// The heart in the studyset's header, as a button taking a tap.
    Finder heartButton(String tooltip) => find
        .descendant(of: find.byType(AppBar), matching: find.byTooltip(tooltip))
        .hitTestable();

    testWidgets('with a mouse, a heart comes first, before Study, while the '
        "pointer is over them, and a click makes it a favourite; a favourite's "
        "heart stays, and a click takes it out with Undo (the developer's, "
        '27 Nov and 2 Dec 2026)', (tester) async {
      stored('japanese', 'Japanese');
      await openFromLibrary(tester, 'Japanese');
      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      addTearDown(mouse.removePointer);
      await mouse.addPointer(location: const Offset(1190, 990));
      await tester.pumpAndSettle();
      expect(heartButton('Add to favorites'), findsNothing);

      Finder inHeader(String text) => find.descendant(
        of: find.byType(AppBar),
        matching: find.text(text),
      );
      // Only over the buttons it stands among, not the whole header (the
      // developer's, 1 Dec 2026).
      await mouse.moveTo(tester.getCenter(inHeader('Japanese')));
      await tester.pumpAndSettle();
      expect(heartButton('Add to favorites'), findsNothing);
      await mouse.moveTo(tester.getCenter(inHeader('Study')));
      await tester.pumpAndSettle();
      // The heart, Study, Add material, then Share and the options.
      final heartX = tester.getCenter(heartButton('Add to favorites')).dx;
      expect(heartX, lessThan(tester.getCenter(inHeader('Study')).dx));
      expect(
        tester.getCenter(inHeader('Study')).dx,
        lessThan(tester.getCenter(inHeader('Add material')).dx),
      );
      expect(
        tester.getCenter(inHeader('Add material')).dx,
        lessThan(tester.getCenter(find.byType(ShareButton)).dx),
      );
      await tester.tap(heartButton('Add to favorites'));
      await tester.pumpAndSettle();
      expect(await starredAt('japanese'), isNotNull);
      final since = await starredAt('japanese');

      await mouse.moveTo(const Offset(1190, 990));
      await tester.pumpAndSettle();
      expect(
        heartButton('Remove from favorites'),
        findsOneWidget,
        reason: "a favourite's heart shows without the pointer",
      );
      await tester.tap(heartButton('Remove from favorites'));
      await tester.pumpAndSettle();
      expect(await starredAt('japanese'), isNull);
      await tester.tap(find.text('Undo'));
      await tester.pumpAndSettle();
      expect(await starredAt('japanese'), since);
    });

    testWidgets("a favourite's heart keeps its room as the mouse leaves the "
        'window and comes back, as Linux has it (2 Dec 2026: the buttons '
        'beside it jumped)', (tester) async {
      stored('japanese', 'Japanese', starredAt: DateTime.utc(2026, 11, 20));
      await openFromLibrary(tester, 'Japanese');
      Offset studyAt() => tester.getCenter(
        find.descendant(of: find.byType(AppBar), matching: find.text('Study')),
      );
      final without = studyAt();
      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      await mouse.addPointer(location: const Offset(1190, 990));
      await tester.pumpAndSettle();
      expect(studyAt(), without);
      await mouse.removePointer();
      await tester.pumpAndSettle();
      expect(studyAt(), without);
    });

    testWidgets("on touch, a favourite's heart only says so", (tester) async {
      stored('japanese', 'Japanese', starredAt: DateTime.utc(2026, 11, 20));
      await showApp(
        tester,
        location: RoutePaths.studyset('japanese'),
        width: 400,
      );
      await tester.pumpAndSettle();

      final heart = find.descendant(
        of: find.byType(AppBar),
        matching: find.byIcon(Icons.favorite),
      );
      expect(heart, findsOneWidget);
      expect(
        find.ancestor(of: heart, matching: find.byType(IconButton)),
        findsNothing,
        reason: 'not a button',
      );
      await tester.tap(heart, warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(await starredAt('japanese'), isNotNull);
    });

    testWidgets("a topic's options add it to the favourites, and remove it", (
      tester,
    ) async {
      stored('japanese', 'Japanese');
      stored('kana', 'Kana', parent: 'japanese');
      await openFromLibrary(tester, 'Japanese');
      Future<void> chooseOnKana(String option) async {
        await tester.longPress(
          find.descendant(
            of: find.byType(StudysetRail),
            matching: find.text('Kana'),
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text(option));
        await tester.pumpAndSettle();
      }

      expect(await starredAt('kana'), isNull);
      await chooseOnKana('Add to favorites');
      expect(await starredAt('kana'), isNotNull);
      expect(await starredAt('japanese'), isNull);

      await chooseOnKana('Remove from favorites');
      expect(await starredAt('kana'), isNull);
    });

    testWidgets("the studyset's own options in the app bar, a topic's "
        'screen too', (tester) async {
      stored('japanese', 'Japanese');
      stored('kana', 'Kana', parent: 'japanese');
      await openFromLibrary(tester, 'Japanese');

      await choose(tester, 'Add to favorites');
      expect(await starredAt('japanese'), isNotNull);
      await choose(tester, 'Remove from favorites');
      expect(await starredAt('japanese'), isNull);

      await tester.tap(
        find.descendant(
          of: find.byType(StudysetRail),
          matching: find.text('Kana'),
        ),
      );
      await tester.pumpAndSettle();
      await choose(tester, 'Add to favorites');
      expect(await starredAt('kana'), isNotNull);
    });
  });

  testWidgets("resetting a topic's progress asks what of it starts afresh, "
      'naming only what it has', (tester) async {
    stored('japanese', 'Japanese');
    stored('kana', 'Kana', parent: 'japanese');
    await card('kana', 'あ');
    await openFromLibrary(tester, 'Japanese');

    // The topic in the rail; the empty tabs list it too.
    await tester.longPress(
      find.descendant(
        of: find.byType(StudysetRail),
        matching: find.text('Kana'),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Reset progress'));
    await tester.pump();
    await tester.pumpAndSettle();

    expect(find.text('Reset progress?'), findsOneWidget);
    expect(find.text('1 flashcard starts again as new'), findsOneWidget);
    expect(find.text('Reading of PDFs'), findsNothing);
    expect(find.text('Learning paths'), findsNothing);
    await tester.tap(find.widgetWithText(CheckboxListTile, 'Flashcards'));
    await tester.pump();
    expect(
      tester
          .widget<FilledButton>(find.widgetWithText(FilledButton, 'Reset'))
          .onPressed,
      isNull,
    );
    await tester.tap(find.widgetWithText(CheckboxListTile, 'Flashcards'));
    await tester.pump();
    await tester.tap(find.widgetWithText(FilledButton, 'Reset'));
    await tester.pumpAndSettle();
    expect(find.text('Progress reset'), findsOneWidget);
  });

  testWidgets('studies everything inside a studyset', (tester) async {
    stored('japanese', 'Japanese');
    stored('kana', 'Kana', parent: 'japanese');
    await card('kana', 'あ');
    await openFromLibrary(tester, 'Japanese');

    await tester.tap(find.text('Learn 1 flashcard'));
    await tester.pumpAndSettle();

    expect(find.textContaining('あ', findRichText: true), findsOneWidget);
  });

  // The developer's, 18 Dec 2026.
  testWidgets("with nothing left within the day's limits, Study says Keep "
      'going, quieter', (
    tester,
  ) async {
    stored('japanese', 'Japanese');
    final id = await card('japanese', '猫');
    await openFromLibrary(tester, 'Japanese');
    await PersonDependencies.of(
      tester.element(find.byType(StudysetScreen)),
    ).reviews.record(
      cardId: id,
      // Out of its learning steps, due in days.
      rating: Rating.easy,
      reviewedAt: clock.now(),
      duration: const Duration(seconds: 5),
    );
    await showApp(tester, location: RoutePaths.studyset('japanese'));
    await tester.pumpAndSettle();

    expect(find.text('Keep going'), findsOneWidget);
    final pill = tester.widget<Material>(
      find
          .ancestor(
            of: find.text('Keep going'),
            matching: find.byType(Material),
          )
          .first,
    );
    final scheme = Theme.of(tester.element(find.text('Keep going')))
        .colorScheme;
    expect(pill.color, scheme.secondaryContainer);
  });

  testWidgets('with nothing to study, Study is off and says why', (
    tester,
  ) async {
    stored('japanese', 'Japanese');
    await openFromLibrary(tester, 'Japanese');

    expect(find.text('Study'), findsOneWidget);
    expect(find.byTooltip('Nothing to study yet'), findsOneWidget);
  });

  testWidgets('with a path not finished, Study offers to start it beside the '
      'flashcards', (tester) async {
    stored('japanese', 'Japanese');
    await card('japanese', '日本');
    final paths = LearningPathRepository(pathGateway);
    addTearDown(paths.dispose);
    final path = await paths.createPath(
      'japanese',
      LearningPathContent.titled('Particles'),
    );
    await paths.createStep(
      path,
      StepKind.info,
      StepContent.empty(StepKind.info),
    );
    await openFromLibrary(tester, 'Japanese');

    await tester.tap(find.byTooltip('Study mode'));
    await tester.pumpAndSettle();
    expect(find.text('Learn 1 flashcard'), findsNWidgets(2));
    await tester.tap(find.text('Start: Particles'));
    await tester.pumpAndSettle();

    expect(find.byType(PathRunnerScreen), findsOneWidget);
  });

  testWidgets('on a phone, Study with a path not finished asks how to study '
      'in a sheet', (tester) async {
    stored('japanese', 'Japanese');
    await card('japanese', '日本');
    final paths = LearningPathRepository(pathGateway);
    addTearDown(paths.dispose);
    final path = await paths.createPath(
      'japanese',
      LearningPathContent.titled('Particles'),
    );
    await paths.createStep(
      path,
      StepKind.info,
      StepContent.empty(StepKind.info),
    );
    await showApp(
      tester,
      location: RoutePaths.studyset('japanese'),
      width: 400,
    );

    await tester.tap(find.byTooltip('Study mode'));
    await tester.pumpAndSettle();
    expect(find.text('Spaced repetition'), findsOneWidget);
    expect(find.text('Begin the first step of this path.'), findsOneWidget);
  });

  testWidgets('Add material offers a path, flashcards, a note and a PDF, in '
      'that order; imports are under Options', (tester) async {
    stored('japanese', 'Japanese');
    await openFromLibrary(tester, 'Japanese');

    await tester.tap(find.text('Add material'));
    await tester.pumpAndSettle();
    final tops = [
      for (final item in [
        'Create a path',
        'Create flashcards',
        'Create a note',
        'Upload a file',
      ])
        tester.getRect(find.text(item)).top,
    ];
    expect(tops, [...tops]..sort());
    expect(find.text('Import from Anki'), findsNothing);
    await tester.tapAt(const Offset(10, 990));
    await tester.pumpAndSettle();

    await choose(tester, 'Import content');
    expect(find.text('Anki deck'), findsOneWidget);
    expect(find.text('Learning paths'), findsOneWidget);
  });

  testWidgets("a studyset's More info shows its id and its parent's, to "
      'copy', (tester) async {
    stored('japanese', 'Japanese');
    stored('kana', 'Kana', parent: 'japanese');
    await showApp(tester, location: RoutePaths.studyset('kana'));
    await tester.pumpAndSettle();

    await choose(tester, 'More info');

    expect(find.text('Item ID'), findsOneWidget);
    expect(find.text('kana'), findsOneWidget);
    expect(find.text('Parent ID'), findsOneWidget);
    expect(find.text('japanese'), findsOneWidget);
    expect(find.byTooltip('Copy'), findsNWidgets(2));
  });

  testWidgets('beside the material, a split of Topics, Introduction and '
      "Bibliography, as Tomorrow University's challenges (the developer's "
      'decisions of 10 Nov 2026): in the side column, and on a phone in the '
      "topics' sheet; not in the app bar", (tester) async {
    stored('japanese', 'Japanese', description: paragraph('Learn it all.'));
    await openFromLibrary(tester, 'Japanese');
    expect(
      find.descendant(
        of: find.byType(AppBar),
        matching: find.byTooltip('Bibliography'),
      ),
      findsNothing,
    );
    for (final name in ['Topics', 'Introduction', 'Bibliography']) {
      expect(sidePart(name), findsOneWidget);
    }
    expect(
      tester.getTopLeft(sidePart('Topics')).dx,
      lessThan(tester.getTopLeft(sidePart('Introduction')).dx),
    );
    expect(find.byType(StudysetRail), findsOneWidget, reason: 'on Topics');

    await showApp(
      tester,
      location: RoutePaths.studyset('japanese'),
      width: 400,
    );
    expect(find.byKey(StudysetSidePanel.switchKey), findsNothing);
    expect(
      find.textContaining('Learn it all.', findRichText: true),
      findsNothing,
      reason: 'no longer above the material',
    );
    await tester.tap(find.byTooltip('Show topics'));
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: find.byType(BottomSheet),
        matching: find.byKey(StudysetSidePanel.switchKey),
      ),
      findsOneWidget,
    );
    await chooseSide(tester, 'Introduction');
    expect(
      find.textContaining('Learn it all.', findRichText: true),
      findsOneWidget,
    );
  });

  testWidgets('without a description, the split leaves Introduction out', (
    tester,
  ) async {
    stored('japanese', 'Japanese');
    await showApp(tester, location: RoutePaths.studyset('japanese'));
    await tester.pumpAndSettle();

    expect(sidePart('Topics'), findsOneWidget);
    expect(sidePart('Introduction'), findsNothing);
    expect(sidePart('Bibliography'), findsOneWidget);
  });

  testWidgets('the split is underline tabs, not a pill: the one shown in the '
      'primary colour over a line as wide as its label, the others muted, '
      "from the panel's start, over a hairline (the developer's review, 17 "
      'Nov 2026); each a tab a screen reader reads as chosen or not, the '
      'keyboard reaching it', (tester) async {
    stored('japanese', 'Japanese', description: paragraph('Learn it all.'));
    await showApp(tester, location: RoutePaths.studyset('japanese'));
    await tester.pumpAndSettle();
    final split = find.byKey(StudysetSidePanel.switchKey);
    expect(
      find.descendant(of: split, matching: find.byType(PillSwitch)),
      findsNothing,
    );
    final scheme = Theme.of(tester.element(split)).colorScheme;
    Color? colourOf(String name) =>
        tester.widget<Text>(sidePart(name)).style?.color;
    expect(colourOf('Topics'), scheme.primary);
    expect(colourOf('Introduction'), scheme.onSurfaceVariant);
    expect(
      tester.getTopLeft(sidePart('Topics')).dx - tester.getTopLeft(split).dx,
      lessThan(24),
      reason: 'from the start, not centred',
    );
    final line = find.descendant(
      of: split,
      matching: find.byKey(const ValueKey('studyset-side-indicator')),
    );
    expect(line, findsOneWidget);
    expect(
      tester.getSize(line).width,
      closeTo(tester.getSize(sidePart('Topics')).width, 1),
    );
    expect(tester.getSize(line).height, inInclusiveRange(2, 3));
    expect(
      tester.getCenter(line).dx,
      closeTo(tester.getCenter(sidePart('Topics')).dx, 1),
    );

    final semantics = tester.ensureSemantics();
    expect(
      tester.getSemantics(sidePart('Topics')),
      matchesSemantics(
        label: 'Topics',
        isSelected: true,
        hasSelectedState: true,
        isButton: true,
        isFocusable: true,
        hasTapAction: true,
        hasFocusAction: true,
        isInMutuallyExclusiveGroup: true,
      ),
    );
    semantics.dispose();

    // The line slides over to the one chosen, as the material's tabs' does
    // (the developer's feedback of 18 Dec 2026).
    final from = tester.getCenter(line).dx;
    await tester.tap(sidePart('Introduction'));
    await tester.pump();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    final midway = tester.getCenter(line).dx;
    expect(midway, greaterThan(from + 1));
    expect(
      midway,
      lessThan(tester.getCenter(sidePart('Introduction')).dx - 1),
    );
    await tester.pumpAndSettle();
    expect(colourOf('Introduction'), scheme.primary);
    expect(colourOf('Topics'), scheme.onSurfaceVariant);
    expect(
      tester.getCenter(line).dx,
      closeTo(tester.getCenter(sidePart('Introduction')).dx, 1),
    );
  });

  testWidgets('a topic shows the split too: its own introduction, and the '
      'bibliography it keeps', (tester) async {
    stored('japanese', 'Japanese');
    stored(
      'kana',
      'Kana',
      parent: 'japanese',
      description: paragraph('The two syllabaries.'),
    );
    await showApp(tester, location: RoutePaths.studyset('kana'));
    await tester.pumpAndSettle();

    for (final name in ['Topics', 'Introduction', 'Bibliography']) {
      expect(sidePart(name), findsOneWidget);
    }
  });

  testWidgets('in the side bar, New sub-studyset shows whole', (
    tester,
  ) async {
    stored('japanese', 'Japanese');
    await showApp(tester, location: RoutePaths.studyset('japanese'));
    await tester.pumpAndSettle();

    final label = tester.renderObject<RenderParagraph>(
      find.descendant(
        of: find.byType(StudysetRail),
        matching: find.text('New sub-studyset'),
      ),
    );
    expect(label.didExceedMaxLines, isFalse);
  });

  testWidgets('New sub-studyset has as much room below it as above in the '
      "side bar's foot (the developer's, 25 Dec 2026)", (tester) async {
    stored('japanese', 'Japanese');
    await showApp(tester, location: RoutePaths.studyset('japanese'));
    await tester.pumpAndSettle();

    final create = tester.getRect(
      find.ancestor(
        of: find.text('New sub-studyset'),
        matching: find.byWidgetPredicate((widget) => widget is FilledButton),
      ),
    );
    final foot = tester.getRect(find.byType(StudysetPanelFoot));
    final card = tester.getRect(
      find
          .ancestor(
            of: find.byType(StudysetRail),
            matching: find.byType(SectionCard),
          )
          .first,
    );
    expect(create.top - foot.top, 8);
    expect(card.bottom - create.bottom, 8);
  });

  testWidgets("the licence's line sits close below the material (the "
      "developer's, 25 Dec 2026)", (tester) async {
    stored(
      'japanese',
      'Japanese',
      license: 'CC-BY-NC-SA-4.0',
      licenseHolder: 'Tae Kim',
      licenseYear: 2006,
    );
    for (final width in [1200.0, 400.0]) {
      await showApp(
        tester,
        location: RoutePaths.studyset('japanese'),
        width: width,
      );
      await tester.pumpAndSettle();

      final line = tester.getRect(
        find
            .descendant(
              of: find.byType(LicenseFooter),
              matching: find.byType(RichText),
            )
            .first,
      );
      final material = tester.getRect(
        find
            .ancestor(
              of: find.byType(MaterialPart),
              matching: find.byType(SectionCard),
            )
            .first,
      );
      expect(line.top - material.bottom, 8, reason: 'at $width');
    }
  });

  testWidgets('without topics, New sub-studyset stands below the empty '
      'list, the bibliography no longer at the foot', (tester) async {
    stored('japanese', 'Japanese');
    await showApp(tester, location: RoutePaths.studyset('japanese'));
    await tester.pumpAndSettle();
    expect(find.text('No sub-studysets yet.'), findsOneWidget);

    expect(find.text('New sub-studyset'), findsOneWidget);
    final create = tester.getRect(
      find.ancestor(
        of: find.text('New sub-studyset'),
        matching: find.byWidgetPredicate((widget) => widget is FilledButton),
      ),
    );
    expect(find.byTooltip('Bibliography'), findsNothing);
    expect(
      create.top,
      greaterThan(tester.getRect(find.text('No sub-studysets yet.')).bottom),
    );
  });

  testWidgets('with two paths or more, Reorder beside the tabs lets them be '
      'dragged, until Done', (tester) async {
    stored('japanese', 'Japanese');
    final paths = LearningPathRepository(pathGateway);
    addTearDown(paths.dispose);
    for (final title in ['Particles', 'Verbs']) {
      final path = await paths.createPath(
        'japanese',
        LearningPathContent.titled(title),
      );
      await paths.createStep(
        path,
        StepKind.info,
        StepContent.empty(StepKind.info),
      );
    }
    // Wide enough for Reorder's word beside four tabs.
    await openFromLibrary(tester, 'Japanese', width: 1600);
    // The paths are material, on its first tab.
    await openPart(tester, 'Material');
    expect(find.byTooltip('Drag to reorder'), findsNothing);

    await tester.tap(find.text('Reorder'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Drag to reorder'), findsNWidgets(2));
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Drag to reorder'), findsNothing);
  });

  testWidgets('every empty section shows its icon, that there is nothing '
      'yet, and how to add some', (tester) async {
    stored('japanese', 'Japanese');
    await openFromLibrary(tester, 'Japanese');

    for (final (part, tab, icon, title, how) in [
      (
        'Material',
        'Paths',
        LucideIcons.route,
        'No paths yet',
        '"Add material → Create a path"',
      ),
      (
        'Material',
        'Flashcards',
        LucideIcons.layers,
        'No flashcards yet',
        '"Add material → Create flashcards"',
      ),
      (
        'Material',
        'Notes',
        LucideIcons.notebookPen,
        'No notes yet',
        '"Add material → Create a note"',
      ),
      (
        'Material',
        'Files',
        LucideIcons.folder,
        'No files yet',
        '"Add material → Upload a file"',
      ),
    ]) {
      await openPart(tester, part);
      await tester.tap(find.widgetWithText(Tab, tab));
      await tester.pumpAndSettle();
      // The box that says so, around its icon, title and hint.
      final box = find.ancestor(
        of: find.text(title),
        matching: find.byWidgetPredicate(
          (widget) =>
              widget is EmptyListMessage ||
              (widget is DecoratedBox &&
                  widget.decoration is BoxDecoration &&
                  (widget.decoration as BoxDecoration).border != null),
        ),
      );
      expect(box, findsOneWidget, reason: title);
      expect(
        find.descendant(of: box, matching: find.byIcon(icon)),
        findsOneWidget,
        reason: title,
      );
      expect(
        find.descendant(of: box, matching: find.textContaining(how)),
        findsOneWidget,
        reason: title,
      );
    }
  });

  testWidgets("a studyset's languages set its text: Chinese, Japanese and "
      'Korean in their own shapes, in what is inside it too', (tester) async {
    stored('chinese', 'Chinese', frontLanguage: 'zh-Hant', backLanguage: 'en');
    stored('lesson', 'Lesson 1', parent: 'chinese');

    await showApp(tester, location: RoutePaths.studyset('lesson'));
    await tester.pumpAndSettle();

    expect(firstCjkFont(tester), 'Noto Sans TC');
  });

  testWidgets('Japanese learnt in Chinese or Korean keeps Japanese shapes: '
      'the front comes first', (tester) async {
    stored('japanese', 'Japanese', frontLanguage: 'ja', backLanguage: 'ko');

    await showApp(tester, location: RoutePaths.studyset('japanese'));
    await tester.pumpAndSettle();

    expect(firstCjkFont(tester), 'Noto Sans JP');
  });

  testWidgets('a studyset in no CJK language sets Japanese shapes first', (
    tester,
  ) async {
    stored('german', 'German', frontLanguage: 'de', backLanguage: 'en');

    await showApp(tester, location: RoutePaths.studyset('german'));
    await tester.pumpAndSettle();

    expect(firstCjkFont(tester), 'Noto Sans JP');
  });

  testWidgets('languages stay off until set; set in a sub-studyset, they '
      'start from those it took, and save', (tester) async {
    stored('japanese', 'Japanese', frontLanguage: 'ja', backLanguage: 'en');
    stored('kana', 'Kana', parent: 'japanese');
    await showApp(tester, location: RoutePaths.studyset('kana'));
    await tester.pumpAndSettle();
    await choose(tester, 'Edit');
    final setLanguages = find.widgetWithText(SwitchListTile, 'Set languages');
    await tester.ensureVisible(setLanguages);
    expect(tester.widget<SwitchListTile>(setLanguages).value, isFalse);
    expect(find.text('Front language'), findsNothing);

    await tester.tap(setLanguages);
    await tester.pumpAndSettle();
    Finder chosen(String language) => find.descendant(
      of: find.byType(DropdownButtonFormField<String?>),
      matching: find.text(language),
    );
    expect(chosen('Japanese'), findsOneWidget);
    await tester.ensureVisible(chosen('English'));
    await tester.tap(chosen('English'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('German').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    var (id, payload) = gateway.writes.last;
    expect(id, 'kana');
    var content = decodeStudysetPayload(payload);
    expect((content.frontLanguage, content.backLanguage), ('ja', 'de'));

    await choose(tester, 'Edit');
    await tester.ensureVisible(setLanguages);
    await tester.tap(setLanguages);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    (id, payload) = gateway.writes.last;
    content = decodeStudysetPayload(payload);
    expect((content.frontLanguage, content.backLanguage), (null, null));
  });

  group('the licence', () {
    /// Opens the studyset `japanese`'s sheet, scrolled to its licence. The
    /// tests speak American English, as the device does.
    Future<void> editLicense(WidgetTester tester) async {
      await choose(tester, 'Edit');
      await tester.ensureVisible(find.text('Help me choose'));
      await tester.pumpAndSettle();
    }

    StudysetContent saved() => decodeStudysetPayload(gateway.writes.last.$2);

    testWidgets('Help me choose asks three questions and fills in the '
        'licence they come to', (tester) async {
      stored('japanese', 'Japanese');
      await showApp(tester, location: RoutePaths.studyset('japanese'));
      await tester.pumpAndSettle();
      await editLicense(tester);

      await tester.tap(find.text('Help me choose'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Yes, share it under a license'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('No'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Yes, if they share alike'));
      await tester.pumpAndSettle();
      expect(find.text('CC-BY-NC-SA-4.0'), findsOneWidget);
      expect(
        find.textContaining('the same license on adaptations'),
        findsOneWidget,
      );
      await tester.tap(find.text('Use this license'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      expect(saved().license, 'CC-BY-NC-SA-4.0');
    });

    testWidgets('a typed licence is kept in its standard spelling, with its '
        'year and holder; an older Creative Commons one gets a note', (
      tester,
    ) async {
      stored('japanese', 'Japanese');
      await showApp(tester, location: RoutePaths.studyset('japanese'));
      await tester.pumpAndSettle();
      await editLicense(tester);

      await tester.enterText(
        find.widgetWithText(TextField, 'License'),
        'cc by-nc-sa 3.0 us',
      );
      await tester.enterText(find.widgetWithText(TextField, 'Year'), '999');
      await tester.pump();
      // Said once the person moves on from the year.
      await tester.tap(find.widgetWithText(TextField, 'License'));
      await tester.pump();
      expect(
        find.text('Enter a year between 1000 and ${DateTime.now().year + 1}.'),
        findsOneWidget,
      );
      expect(
        tester
            .widget<FilledButton>(find.widgetWithText(FilledButton, 'Save'))
            .onPressed,
        isNull,
      );
      await tester.enterText(find.widgetWithText(TextField, 'Year'), '2006');
      await tester.enterText(
        find.widgetWithText(TextField, 'License holder'),
        'Tae Kim',
      );
      await tester.pump();
      expect(
        find.textContaining(
          'CC-BY-NC-SA-3.0-US is an older Creative Commons license',
        ),
        findsOneWidget,
      );
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      final content = saved();
      expect(
        (content.license, content.licenseHolder, content.licenseYear),
        ('CC-BY-NC-SA-3.0-US', 'Tae Kim', 2006),
      );
    });

    testWidgets('a new sub-studyset starts with the licence of the one it is '
        'in, but not its holder or year: what is written in it is the '
        "person's own", (tester) async {
      stored(
        'japanese',
        'Japanese',
        license: 'CC-BY-NC-SA-3.0-US',
        licenseHolder: 'Tae Kim',
        licenseYear: 2006,
      );
      await showApp(tester, location: RoutePaths.studyset('japanese'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('New sub-studyset'));
      await tester.pumpAndSettle();
      await tester.enterText(find.widgetWithText(TextField, 'Title'), 'Kana');
      await tester.pump();
      await tester.tap(find.text('Create'));
      await tester.pumpAndSettle();

      final content = saved();
      expect(
        (content.license, content.licenseHolder, content.licenseYear),
        ('CC-BY-NC-SA-3.0-US', null, null),
      );
    });

    testWidgets('a year typed in part waits until the person moves on to '
        'say so; full-width digits are taken as digits', (tester) async {
      stored('japanese', 'Japanese');
      await showApp(tester, location: RoutePaths.studyset('japanese'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('New sub-studyset'));
      await tester.pumpAndSettle();
      await tester.enterText(find.widgetWithText(TextField, 'Title'), 'Kana');
      final year = find.widgetWithText(TextField, 'Year');
      await tester.ensureVisible(year);

      await tester.tap(year);
      await tester.enterText(year, '202');
      await tester.pump();
      expect(find.textContaining('Enter a year between'), findsNothing);
      // The person moves on.
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pump();
      expect(find.textContaining('Enter a year between'), findsOneWidget);

      await tester.enterText(year, '２０２６');
      await tester.pump();
      expect(find.widgetWithText(TextField, '2026'), findsOneWidget);
      expect(find.textContaining('Enter a year between'), findsNothing);
    });
  });

  testWidgets('a long press lifts any of its items with its options, as '
      "the Library's cards: a topic, a path, a flashcard, a note (the "
      "developer's feedback of 18 Dec 2026)", (tester) async {
    stored('japanese', 'Japanese');
    stored('kana', 'Kana', parent: 'japanese');
    await card('japanese', 'Sakura');
    final notes = NoteRepository(noteGateway);
    addTearDown(notes.dispose);
    await notes.create(
      'japanese',
      NoteContent(title: 'Particles', body: RichContent.empty()),
    );
    final paths = LearningPathRepository(pathGateway);
    addTearDown(paths.dispose);
    await paths.createPath('japanese', LearningPathContent.titled('Grammar'));
    await openFromLibrary(tester, 'Japanese', width: 1600);

    Future<void> lifts(Finder item, String option) async {
      await tester.longPress(item);
      await tester.pumpAndSettle();
      expect(find.byKey(LiftedMenu.menuKey), findsOneWidget, reason: option);
      expect(
        find.descendant(
          of: find.byKey(LiftedMenu.menuKey),
          matching: find.text(option),
        ),
        findsOneWidget,
      );
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(find.byKey(LiftedMenu.menuKey), findsNothing);
    }

    await lifts(find.text('Kana'), 'Study options');
    await openPart(tester, 'Material');
    await tester.tap(find.widgetWithText(Tab, 'Paths'));
    await tester.pumpAndSettle();
    await lifts(find.text('Grammar'), 'Reset progress');
    await tester.tap(find.widgetWithText(Tab, 'Flashcards'));
    await tester.pumpAndSettle();
    await lifts(find.textContaining('Sakura'), 'Bury until tomorrow');
    await tester.tap(find.widgetWithText(Tab, 'Notes'));
    await tester.pumpAndSettle();
    await lifts(find.text('Particles'), 'More info');
  });

  testWidgets('with two notes or more, Reorder beside them lets them be '
      'dragged into another order, until Done', (tester) async {
    stored('japanese', 'Japanese');
    final notes = NoteRepository(noteGateway);
    addTearDown(notes.dispose);
    for (final title in ['Particles', 'Verbs']) {
      await notes.create(
        'japanese',
        NoteContent(title: title, body: RichContent.empty()),
      );
    }
    // Wide enough for Reorder's word beside four tabs.
    await openFromLibrary(tester, 'Japanese', width: 1600);
    // It opens on the material, the notes among it.
    expect(find.byTooltip('Drag to reorder'), findsNothing);

    await tester.tap(find.text('Reorder'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Drag to reorder'), findsNWidgets(2));
    expect(find.byTooltip('Note options'), findsNothing);

    // The first note, dragged below the second.
    final row = tester.getSize(find.widgetWithText(ListTile, 'Particles'));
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
        for (final note in await notes.notesOf('japanese')) note.content.title,
      ],
      ['Verbs', 'Particles'],
    );

    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Drag to reorder'), findsNothing);
    expect(
      tester.getTopLeft(find.text('Verbs')).dy,
      lessThan(tester.getTopLeft(find.text('Particles')).dy),
    );
  });

  testWidgets('with cards of its own and in its sub-studysets, asks what to '
      'study: everything, or it alone', (tester) async {
    stored('japanese', 'Japanese');
    stored('kana', 'Kana', parent: 'japanese');
    await card('japanese', '日本');
    await card('kana', 'あ');
    await openFromLibrary(tester, 'Japanese');

    await tester.tap(find.text('Learn 2 flashcards'));
    await tester.pumpAndSettle();
    expect(find.text('Study scope'), findsOneWidget);
    await tester.tap(find.text('This studyset only'));
    await tester.pumpAndSettle();

    expect(
      tester.widget<PillProgress>(find.byType(PillProgress)).pills,
      hasLength(1),
    );
    expect(find.textContaining('日本', findRichText: true), findsOneWidget);
  });

  testWidgets('moves a studyset into another', (tester) async {
    stored('japanese', 'Japanese');
    stored('kana', 'Kana');
    await openFromLibrary(tester, 'Kana');

    await choose(tester, 'Move to…');
    expect(find.text('Move studyset to'), findsOneWidget);
    expect(find.text('Select a destination'), findsOneWidget);
    await tester.tap(find.text('Japanese'));
    await tester.pump();
    expect(find.text('Destination: Japanese'), findsOneWidget);
    await tester.tap(find.text('Move'));
    await tester.pumpAndSettle();

    expect(find.text('Moved "Kana" to Japanese.'), findsOneWidget);
    expect(gateway.moves.single.$2, 'japanese');
    expect(find.text('Japanese'), findsOneWidget, reason: 'a step of the way');
  });

  testWidgets('keeps the study options chosen on its own screen', (
    tester,
  ) async {
    stored('japanese', 'Japanese');
    await openFromLibrary(tester, 'Japanese');

    await choose(tester, 'Study options');
    await tester.tap(find.text('New first'));
    await tester.pump();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    final (id, payload) = gateway.writes.last;
    expect(id, 'japanese');
    expect(
      decodeStudysetPayload(payload).studyOptions,
      const StudysetStudyOptions(order: NewCardOrder.newFirst),
    );
  });

  testWidgets('Tab goes through the topics and the material one after the '
      'other, reaching no tool unseen', (tester) async {
    stored('japanese', 'Japanese');
    for (final i in [1, 2, 3]) {
      stored('topic$i', 'Topic $i', parent: 'japanese', position: 'a$i');
    }
    final cards = CardRepository(cardGateway);
    addTearDown(cards.dispose);
    for (final i in [1, 2, 3]) {
      await cards.create(
        'japanese',
        CardContent(
          front: RichContent.plain('front $i'),
          back: RichContent.plain('back $i'),
        ),
      );
    }
    await showApp(tester, location: RoutePaths.studyset('japanese'));
    await tester.pumpAndSettle();
    final side = tester.getRect(find.byType(StudysetSidePanel));

    final columns = <String>[];
    for (var i = 0; i < 45; i++) {
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump(const Duration(milliseconds: 300));
      final at = FocusManager.instance.primaryFocus!.rect;
      expect(at.height, greaterThan(0), reason: 'a tool unseen');
      final column = at.center.dy < side.top || at.right < side.left
          ? 'elsewhere'
          : at.center.dx < side.right
          ? 'side'
          : 'material';
      if (columns.lastOrNull != column) {
        columns.add(column);
      }
    }
    final first = columns.indexOf('side');
    expect(columns.sublist(first, first + 3), [
      'side',
      'material',
      'elsewhere',
    ]);
  });

  group('the bibliography', () {
    Future<void> open(WidgetTester tester) =>
        chooseSide(tester, 'Bibliography');

    testWidgets('starts empty, nothing to edit, its button where the '
        'topics have theirs, and keeps what is added, cited as the device '
        'cites', (tester) async {
      stored('japanese', 'Japanese');
      await openFromLibrary(tester, 'Japanese');
      final foot = tester.getRect(
        find.widgetWithText(FilledButton, 'New sub-studyset'),
      );

      await open(tester);
      expect(find.text('No sources cited yet.'), findsOneWidget);
      expect(find.byTooltip('Edit sources'), findsNothing);
      expect(find.byTooltip('Done editing'), findsNothing);
      final add = find.widgetWithText(FilledButton, 'Add a source');
      expect(tester.getRect(add).top, foot.top);
      expect(tester.getRect(add).left, foot.left);
      await tester.tap(add);
      await tester.pumpAndSettle();
      // Straight to the sheet, which asks what it is.
      expect(find.widgetWithText(TextField, 'Authors'), findsOneWidget);
      await tester.enterText(
        find.widgetWithText(TextField, 'Authors'),
        'Tae Kim',
      );
      await tester.enterText(find.widgetWithText(TextField, 'Year'), '2014');
      await tester.enterText(
        find.widgetWithText(TextField, 'Title'),
        'A Guide to Japanese Grammar',
      );
      await tester.tap(find.widgetWithText(FilledButton, 'Add'));
      await tester.pumpAndSettle();

      expect(
        find.text('Kim, T. (2014). A Guide to Japanese Grammar.'),
        findsOneWidget,
      );
      final (id, payload) = gateway.writes.last;
      expect(id, 'japanese');
      expect(decodeStudysetPayload(payload).bibliography, const [
        Source(
          authors: 'Tae Kim',
          year: '2014',
          title: 'A Guide to Japanese Grammar',
        ),
      ]);
    });

    testWidgets('a YouTube video is cited by its link, title and channel, '
        'as one, and plays', (tester) async {
      stored('japanese', 'Japanese');
      await openFromLibrary(tester, 'Japanese');

      await open(tester);
      await tester.tap(find.text('Add a source'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('YouTube video'));
      await tester.pumpAndSettle();
      expect(find.text('Required'), findsOneWidget);
      expect(find.widgetWithText(TextField, 'Publisher'), findsNothing);
      await tester.enterText(
        find.widgetWithText(TextField, 'Link to the video'),
        'https://example.org/kana',
      );
      await tester.pump();
      expect(find.text('Not a link to a YouTube video'), findsOneWidget);
      await tester.enterText(
        find.widgetWithText(TextField, 'Link to the video'),
        'https://youtu.be/dQw4w9WgXcQ',
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'Title').last,
        'Learn hiragana',
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'Channel'),
        'Tofugu',
      );
      await tester.enterText(find.widgetWithText(TextField, 'Year'), '2020');
      await tester.tap(find.widgetWithText(FilledButton, 'Add'));
      await tester.pumpAndSettle();

      expect(
        find.text(
          'Tofugu. (2020). Learn hiragana [Video]. YouTube. '
          'https://youtu.be/dQw4w9WgXcQ',
        ),
        findsOneWidget,
      );
      expect(find.text('Play video'), findsOneWidget);
      final (_, payload) = gateway.writes.last;
      expect(decodeStudysetPayload(payload).bibliography, const [
        Source(
          kind: SourceKind.video,
          authors: 'Tofugu',
          year: '2020',
          title: 'Learn hiragana',
          url: 'https://youtu.be/dQw4w9WgXcQ',
        ),
      ]);
    });

    testWidgets('opens to be read, in the order of a reference list, and '
        'changes behind its edit button', (tester) async {
      stored(
        'japanese',
        'Japanese',
        bibliography: const [
          Source(authors: 'Tae Kim', year: '2014', title: 'A Guide'),
          Source(authors: 'Eri Banno', year: '2020', title: 'Genki'),
        ],
      );
      await openFromLibrary(tester, 'Japanese');

      await open(tester);
      final genki = find.text('Banno, E. (2020). Genki.');
      final guide = find.text('Kim, T. (2014). A Guide.');
      expect(
        tester.getTopLeft(genki).dy,
        lessThan(tester.getTopLeft(guide).dy),
      );
      expect(find.byTooltip('Remove source'), findsNothing);
      expect(find.text('Add a source'), findsOneWidget);

      await tester.tap(find.byTooltip('Edit sources'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Remove source').first);
      await tester.pumpAndSettle();

      expect(genki, findsNothing);
      expect(
        decodeStudysetPayload(gateway.writes.last.$2).bibliography,
        const [Source(authors: 'Tae Kim', year: '2014', title: 'A Guide')],
      );

      await tester.tap(find.text('Undo'));
      await tester.pumpAndSettle();

      expect(genki, findsOneWidget);
      expect(
        decodeStudysetPayload(gateway.writes.last.$2).bibliography,
        hasLength(2),
      );
    });
  });

  testWidgets('a Viewer reads the bibliography, adding and changing nothing', (
    tester,
  ) async {
    stored(
      'japanese',
      'Japanese',
      bibliography: const [
        Source(authors: 'Eri Banno', year: '2020', title: 'Genki'),
      ],
    );
    gateway.shared['japanese'] = (space: 'space-1', viewOnly: true);
    await openFromLibrary(tester, 'Japanese');

    await chooseSide(tester, 'Bibliography');
    expect(find.text('Banno, E. (2020). Genki.'), findsOneWidget);
    expect(find.text('Add a source'), findsNothing);
    expect(find.byTooltip('Edit sources'), findsNothing);
  });

  testWidgets("can't move a studyset into itself or anything inside it", (
    tester,
  ) async {
    stored('japanese', 'Japanese');
    stored('kana', 'Kana', parent: 'japanese');
    stored('german', 'German');
    await openFromLibrary(tester, 'Japanese');
    await choose(tester, 'Move to…');
    // It is at the top level already.
    expect(find.text('Top level (no parent)'), findsNothing);
    expect(find.text('(current)'), findsOneWidget);

    await tester.tap(find.byTooltip('Show sub-studysets'));
    await tester.pumpAndSettle();
    Finder inSheet(String text) => find.descendant(
      of: find.byType(SheetScaffold),
      matching: find.text(text),
    );
    for (final title in ['Japanese', 'Kana']) {
      await tester.tap(inSheet(title));
      await tester.pump();
      expect(find.text('Select a destination'), findsOneWidget);
    }
    await tester.tap(inSheet('German'));
    await tester.pump();
    expect(find.text('Destination: German'), findsOneWidget);
  });

  testWidgets('a studyset to move into can be made in the move sheet; it is '
      'made only once the move is', (tester) async {
    stored('japanese', 'Japanese');
    await openFromLibrary(tester, 'Japanese');
    await choose(tester, 'Move to…');
    final written = gateway.writes.length;
    // At the foot's left, Move at its right (the developer's, 19 Dec 2026).
    final newOne = tester.getCenter(find.text('New studyset'));
    final move = tester.getCenter(find.text('Move'));
    expect(newOne.dy, move.dy);
    expect(newOne.dx, lessThan(move.dx));
    expect(
      newOne.dy,
      greaterThan(tester.getCenter(find.text('Select a destination')).dy),
    );

    await tester.tap(find.text('New studyset'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextField, 'Title'),
      'Languages',
    );
    await tester.pump();
    await tester.tap(find.text('Create'));
    await tester.pumpAndSettle();
    expect(find.text('Destination: Languages'), findsOneWidget);
    expect(gateway.writes, hasLength(written), reason: 'nothing made yet');

    await tester.tap(find.text('Move'));
    await tester.pumpAndSettle();

    final (languages, payload) = gateway.writes.last;
    expect(decodeStudysetPayload(payload).title, 'Languages');
    expect(gateway.moves.single.$1, 'japanese');
    expect(gateway.moves.single.$2, languages);
    expect(find.text('Moved "Japanese" to Languages.'), findsOneWidget);
  });

  testWidgets('deleting from its own screen closes it, offers to undo, and '
      'puts it in Recently deleted with everything inside it', (tester) async {
    stored('japanese', 'Japanese');
    stored('kana', 'Kana', parent: 'japanese');
    await card('kana', 'あ');
    await openFromLibrary(tester, 'Japanese');

    await choose(tester, 'Delete');
    expect(find.byType(AlertDialog), findsNothing);
    expect(find.byType(StudysetScreen), findsNothing);
    expect(find.text('Moved to Recently deleted'), findsOneWidget);
    expect(find.text('Recently deleted'), findsOneWidget);
    expect(find.text('Kana'), findsNothing);

    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    expect(gateway.deleted, isEmpty);
    expect(cardGateway.deletions, isEmpty);
  });

  testWidgets('Undo after deleting from its own screen keeps it', (
    tester,
  ) async {
    stored('japanese', 'Japanese');
    await openFromLibrary(tester, 'Japanese');
    await choose(tester, 'Delete');

    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();

    expect(find.text('Japanese'), findsOneWidget);
    expect(gateway.deleted, isEmpty);
  });

  testWidgets('edits the studyset in the sheet, the description in the '
      'whole window', (tester) async {
    stored('japanese', 'Japanese');
    await openFromLibrary(tester, 'Japanese');

    await choose(tester, 'Edit');
    expect(find.text('Edit studyset'), findsOneWidget);
    await tester.tap(find.text('Tap to add a description'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Edit description'), findsOneWidget);
    await tester.tap(find.text('Save').last);
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextField, 'Japanese'), '日本語');
    await tester.pump();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(
      find.descendant(of: find.byType(AppBar), matching: find.text('日本語')),
      findsOneWidget,
    );
  });

  testWidgets('below expanded windows the topics open in a sheet from the '
      "end of the path's line, which says how many there are; the back "
      'button stays', (tester) async {
    stored('japanese', 'Japanese');
    stored('kana', 'Kana', parent: 'japanese');
    stored('kanji', 'Kanji', parent: 'japanese', position: 'a1');
    tester.view.physicalSize = const Size(600, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await pumpApp(
      tester,
      testDependencies(studysetGateway: gateway, cardGateway: cardGateway),
      location: RoutePaths.library,
    );
    await tester.tap(find.text('Japanese'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Back'), findsOneWidget);
    expect(find.byType(Drawer), findsNothing);
    expect(find.text('Kana'), findsNothing);
    expect(
      tester.getCenter(find.text('2 topics')).dy,
      moreOrLessEquals(
        tester
            .getCenter(
              find.descendant(
                of: find.byType(StudysetBreadcrumb),
                matching: find.byIcon(LucideIcons.book),
              ),
            )
            .dy,
      ),
    );

    await tester.tap(find.byTooltip('Show topics'));
    await tester.pumpAndSettle();

    expect(find.byType(BottomSheet), findsOneWidget);
    expect(find.text('Kana'), findsOneWidget);
    expect(find.text('Kanji'), findsOneWidget);
  });

  testWidgets('on a phone, Add material and Study float side by side at the '
      'bottom, centred', (tester) async {
    stored('japanese', 'Japanese');
    await card('japanese', '日本');
    await showApp(
      tester,
      location: RoutePaths.studyset('japanese'),
      width: 400,
    );

    final add = tester.getCenter(find.byTooltip('Add material'));
    final study = tester.getCenter(find.text('Learn 1'));
    expect(add.dy, greaterThan(1000 * 0.85));
    expect(study.dy, moreOrLessEquals(add.dy, epsilon: 1));
    expect((add.dx + study.dx) / 2, moreOrLessEquals(200, epsilon: 40));
  });

  testWidgets('without topics, the button says Topics, and its sheet makes '
      'the first', (tester) async {
    stored('japanese', 'Japanese');
    await showApp(
      tester,
      location: RoutePaths.studyset('japanese'),
      width: 400,
    );

    await tester.tap(find.byTooltip('Show topics'));
    await tester.pumpAndSettle();

    expect(find.text('No sub-studysets yet.'), findsOneWidget);
    expect(find.text('New sub-studyset'), findsOneWidget);
  });

  group('the screens behind a studyset are its path', () {
    /// Japanese › Grammar › Tae Kim's Grammar Guide, beside Kana.
    void tree() {
      stored('japanese', 'Japanese');
      stored('kana', 'Kana', parent: 'japanese');
      stored('grammar', 'Grammar', parent: 'japanese', position: 'a1');
      stored('tae-kim', "Tae Kim's Grammar Guide", parent: 'grammar');
    }

    /// Opens Japanese from the library on a phone.
    Future<void> openJapanese(WidgetTester tester) async {
      await showApp(tester, width: 400);
      await tester.tap(find.text('Japanese'));
      await tester.pumpAndSettle();
    }

    /// Opens [title] from the topics' sheet, unfolding [unfold] first.
    Future<void> openTopic(
      WidgetTester tester,
      String title, {
      List<String> unfold = const [],
    }) async {
      await tester.tap(find.byTooltip('Show topics'));
      await tester.pumpAndSettle();
      for (final _ in unfold) {
        await tester.tap(find.byTooltip('Show the topics inside').first);
        await tester.pumpAndSettle();
      }
      await tester.tap(find.text(title));
      await tester.pumpAndSettle();
    }

    /// The title in the app bar.
    Finder titled(String title) =>
        find.descendant(of: find.byType(AppBar), matching: find.text(title));

    testWidgets('unfolded, the topics inside come in one after another, and '
        'stay', (tester) async {
      tree();
      stored(
        'genki',
        'Genki',
        parent: 'grammar',
        position: 'a1',
      );
      await openJapanese(tester);
      await tester.tap(find.byTooltip('Show topics'));
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Show the topics inside').first);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      double opacityOf(String title) => tester
          .widget<FadeTransition>(
            find
                .ancestor(
                  of: find.text(title),
                  matching: find.byType(FadeTransition),
                )
                .first,
          )
          .opacity
          .value;
      expect(
        opacityOf("Tae Kim's Grammar Guide"),
        greaterThan(opacityOf('Genki')),
      );

      await tester.pumpAndSettle();
      expect(opacityOf("Tae Kim's Grammar Guide"), 1);
      expect(opacityOf('Genki'), 1);
    });

    testWidgets('a topic opens over the studyset, and back leads one level '
        'up, then to the library', (tester) async {
      tree();
      await openJapanese(tester);

      await openTopic(tester, 'Grammar');
      expect(titled('Grammar'), findsOneWidget);
      expect(find.byType(BottomSheet), findsNothing);

      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(titled('Japanese'), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.byType(LibraryScreen), findsOneWidget);
    });

    testWidgets('a topic deep inside opens from the sheet with the levels '
        'between beneath it', (tester) async {
      tree();
      await openJapanese(tester);

      await openTopic(
        tester,
        "Tae Kim's Grammar Guide",
        unfold: const ['Grammar'],
      );
      expect(titled("Tae Kim's Grammar Guide"), findsOneWidget);

      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(titled('Grammar'), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(titled('Japanese'), findsOneWidget);
    });

    testWidgets('a step of the path goes back up to it, and back from there '
        'goes on up; on a phone, through the "…" the steps fold into', (
      tester,
    ) async {
      tree();
      await openJapanese(tester);
      await openTopic(
        tester,
        "Tae Kim's Grammar Guide",
        unfold: const ['Grammar'],
      );

      await tester.tap(find.text('…'));
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(
          of: find.byType(MenuItemButton),
          matching: find.text('Japanese'),
        ),
      );
      await tester.pumpAndSettle();
      expect(titled('Japanese'), findsOneWidget);

      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.byType(LibraryScreen), findsOneWidget);
    });

    testWidgets("the path's steps and its fold are targets 48 high", (
      tester,
    ) async {
      tree();
      await openJapanese(tester);
      await openTopic(
        tester,
        "Tae Kim's Grammar Guide",
        unfold: const ['Grammar'],
      );
      Size targetOf(String text) => tester.getSize(
        find
            .ancestor(
              of: find.descendant(
                of: find.byType(StudysetBreadcrumb),
                matching: text == 'Library'
                    ? find.byIcon(LucideIcons.book)
                    : find.text(text),
              ),
              matching: find.byType(GestureDetector),
            )
            .first,
      );

      expect(targetOf('…'), const Size.square(StudysetBreadcrumb.minTarget));

      // Wide enough for the whole path beside the parts' switch.
      await openFromLibrary(tester, 'Japanese', width: 1600);
      expect(targetOf('Library').height, StudysetBreadcrumb.minTarget);
    });

    testWidgets('holding back lists the levels above, the nearest first and '
        'the library last; choosing one goes up there', (tester) async {
      tree();
      await openJapanese(tester);
      await openTopic(
        tester,
        "Tae Kim's Grammar Guide",
        unfold: const ['Grammar'],
      );

      await tester.longPress(find.byTooltip('Back'));
      await tester.pumpAndSettle();
      final items = [
        for (final title in ['Grammar', 'Japanese', 'Library'])
          tester
              .getRect(
                find.descendant(
                  of: find.byType(MenuItemButton),
                  matching: find.text(title),
                ),
              )
              .top,
      ];
      expect(items, orderedEquals([...items]..sort()));

      await tester.tap(
        find.descendant(
          of: find.byType(MenuItemButton),
          matching: find.text('Japanese'),
        ),
      );
      await tester.pumpAndSettle();
      expect(titled('Japanese'), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.byType(LibraryScreen), findsOneWidget);
    });

    testWidgets('a studyset opened while its levels are not beneath gets '
        'them', (tester) async {
      tree();
      await openJapanese(tester);
      await openTopic(
        tester,
        "Tae Kim's Grammar Guide",
        unfold: const ['Grammar'],
      );
      final context = tester.element(find.byType(StudysetScreen).last);
      final all = await PersonDependencies.of(context).studysets.all();

      // From the library tab's first screen, as from elsewhere.
      openStudyset(context, 'tae-kim', all);
      await tester.pumpAndSettle();
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(titled('Grammar'), findsOneWidget);
    });

    testWidgets('deleting the studyset shown goes up to the one it sat in', (
      tester,
    ) async {
      tree();
      await openJapanese(tester);
      await openTopic(
        tester,
        "Tae Kim's Grammar Guide",
        unfold: const ['Grammar'],
      );

      await choose(tester, 'Delete');

      expect(titled('Grammar'), findsOneWidget);
    });
  });

  testWidgets('a long description shows whole in Introduction, scrolling '
      'there', (tester) async {
    stored(
      'grammar',
      'Grammar',
      description: paragraph(
        [for (var i = 1; i <= 40; i++) 'Line $i of the grammar.'].join(' '),
      ),
    );
    await showApp(tester, location: RoutePaths.studyset('grammar'));
    await tester.pumpAndSettle();
    await chooseSide(tester, 'Introduction');

    expect(find.text('Read more'), findsNothing);
    final text = find.textContaining('Line 40 of', findRichText: true);
    await tester.scrollUntilVisible(
      text,
      200,
      scrollable: find
          .descendant(
            of: find.byType(StudysetSidePanel),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    expect(text, findsOneWidget);
  });

  testWidgets("the material's tabs say how many each holds, nothing on an "
      'empty one, and each holds its whole list', (tester) async {
    stored('japanese', 'Japanese');
    for (final front in ['猫', '犬', '鳥', '魚', '馬']) {
      await card('japanese', front);
    }
    final notes = NoteRepository(noteGateway);
    addTearDown(notes.dispose);
    await notes.create(
      'japanese',
      NoteContent(title: 'Particles', body: RichContent.empty()),
    );
    await openFromLibrary(tester, 'Japanese');
    await openPart(tester, 'Material');

    String? countOn(String tab) => tester
        .widgetList<Text>(
          find.descendant(
            of: find.widgetWithText(Tab, tab),
            matching: find.byType(Text),
          ),
        )
        .map((text) => text.data)
        .where((data) => data != tab)
        .singleOrNull;
    expect(countOn('Flashcards'), '5');
    expect(countOn('Notes'), '1');
    expect(countOn('Files'), isNull);
    expect(countOn('Paths'), isNull);
    // All five, no Show all.
    expect(find.text('馬'), findsOneWidget);
    expect(find.text('Show all'), findsNothing);
  });

  testWidgets("the material's tools fold into the menu one by one rather "
      'than cutting the tabs off: Browse loses its words first', (
    tester,
  ) async {
    stored('japanese', 'Japanese');
    await card('japanese', '猫');
    final seen = <String>{};
    for (final width in <double>[360, 420, 600, 760, 860, 1000, 1200, 1600]) {
      await showApp(
        tester,
        location: RoutePaths.studyset('japanese'),
        width: width,
      );
      await tester.pumpAndSettle();
      await openPart(tester, 'Material');
      final tabs = tester.getRect(find.byType(TabBar));
      final files = tester.getRect(find.widgetWithText(Tab, 'Files'));
      // What shows: the levels folded away are there, but unseen.
      bool shows(Finder finder) => finder.hitTestable().evaluate().isNotEmpty;
      final level = [
        if (shows(find.text('Browse'))) 'words',
        if (shows(find.byTooltip('Browse flashcards'))) 'icon',
      ].join('+');
      seen.add(level);
      // The tabs are cut only once everything is folded away (the test's
      // font is wider than the app's, so narrower windows get there).
      if (files.right > tabs.right) {
        expect(level, isEmpty, reason: '$width');
      }
      if (level.isEmpty) {
        // Browse in the menu.
        await tester.tap(find.byTooltip('More').hitTestable());
        await tester.pumpAndSettle();
        expect(find.text('Browse').hitTestable(), findsOneWidget);
        await tester.sendKeyEvent(LogicalKeyboardKey.escape);
        await tester.pumpAndSettle();
      }
    }
    // The widest windows show the words, the narrowest folds them away.
    expect(seen, contains('words'));
    expect(seen, contains(''));
  });

  testWidgets('on Android, pulled past its end, the box around a part '
      'stretches as a whole, not the list within its frame', (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    stored('japanese', 'Japanese');
    await card('japanese', '猫');
    await showApp(
      tester,
      location: RoutePaths.studyset('japanese'),
      width: 400,
    );
    await tester.pumpAndSettle();

    // The frame: the card the part's box draws.
    final frame = find
        .descendant(
          of: find.ancestor(
            of: find.byType(MaterialPart),
            matching: find.byType(SectionCard),
          ),
          matching: find.byType(Card),
        )
        .first;
    expect(
      find.ancestor(
        of: frame,
        matching: find.byType(StretchingOverscrollIndicator),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: frame,
        matching: find.byType(StretchingOverscrollIndicator),
      ),
      findsNothing,
    );
    // Debug overrides must be undone before the test ends.
    debugDefaultTargetPlatformOverride = null;
  });

  testWidgets('tapping the open part again goes back to its top', (
    tester,
  ) async {
    stored('japanese', 'Japanese');
    final notes = NoteRepository(noteGateway);
    addTearDown(notes.dispose);
    for (var i = 1; i <= 30; i++) {
      await notes.create(
        'japanese',
        NoteContent(title: 'Note $i', body: RichContent.empty()),
      );
    }
    await openFromLibrary(tester, 'Japanese');
    // On screen, not merely built; on the notes' tab, the only one with
    // anything in it.
    final first = find.text('Note 1').hitTestable();
    expect(first, findsOneWidget);
    expect(find.text('Note 4'), findsOneWidget);

    await tester.drag(find.text('Note 3'), const Offset(0, -600));
    await tester.pumpAndSettle();
    expect(first, findsNothing);
    await openPart(tester, 'Material');

    expect(first, findsOneWidget);
  });

  testWidgets('shows its licence', (tester) async {
    stored(
      'grammar',
      'Grammar',
      license: 'CC-BY-SA-4.0',
      licenseHolder: 'Tae Kim',
      licenseYear: 2006,
    );

    await showApp(tester, location: RoutePaths.studyset('grammar'));

    expect(find.textContaining('© 2006 Tae Kim'), findsOneWidget);
    expect(find.text('CC-BY-SA-4.0 ↗'), findsOneWidget);
  });

  testWidgets('an open studyset closes when the person changes, and the next '
      'person sees none of it', (tester) async {
    final auth = FakeAuthGateway();
    await showApp(tester, auth: auth);
    // a studyset or a course, where courses are kept
    await tester.tap(find.text('Create'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Studyset'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextField, 'Title'),
      'Japanese',
    );
    await tester.pump();
    await tester.tap(find.text('Create').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Japanese'));
    await tester.pumpAndSettle();
    expect(find.byType(StudysetScreen), findsOneWidget);

    auth.revokeSession();
    await tester.pumpAndSettle();

    expect(find.byType(StudysetScreen), findsNothing);
    expect(find.text('Japanese'), findsNothing);
    expect(find.text('Start on learn.example.org:'), findsOneWidget);

    // Another person signs in, as a sign-in's session put in place does it.
    auth.signIn('person-2');
    await tester.pumpAndSettle();

    expect(find.text('Japanese'), findsNothing);
    expect(find.text('No studysets yet'), findsOneWidget);
  });

  testWidgets('an open studyset deleted on another device says so', (
    tester,
  ) async {
    stored('japanese', 'Japanese');
    await openFromLibrary(tester, 'Japanese');

    gateway.receiveRemoteDeletion('japanese');
    await tester.pumpAndSettle();

    expect(find.byType(StudysetScreen), findsNothing);
    expect(find.textContaining('no longer exists'), findsOneWidget);
  });

  testWidgets('a studyset that does not exist says so, and leads back to '
      'the library', (tester) async {
    stored('japanese', 'Japanese');
    await showApp(tester, location: RoutePaths.studyset('studyset-9'));

    expect(find.textContaining('no longer exists'), findsOneWidget);
    await tester.tap(find.text('Back to library'));
    await tester.pumpAndSettle();
    expect(find.text('Japanese'), findsOneWidget);
  });

  /// The parts the studyset screen offers, by their names.
  List<String> parts(WidgetTester tester) => [
    for (final part
        in tester
            .widget<StudysetPartSwitch>(find.byType(StudysetPartSwitch))
            .parts)
      studysetPartName(
        AppLocalizations.of(tester.element(find.byType(StudysetScreen))),
        part,
      ),
  ];

  testWidgets('the parts are switched in the header: on a phone under the '
      "title, above the path; on a desktop in the path's line, centred above "
      'the material, where it fits', (tester) async {
    stored('japanese', 'Japanese');
    await showApp(
      tester,
      location: RoutePaths.studyset('japanese'),
      width: 400,
    );
    await tester.pumpAndSettle();
    Rect switchRect() => tester.getRect(find.byType(StudysetPartSwitch));
    Rect pathRect() => tester.getRect(find.byType(StudysetBreadcrumb));
    expect(switchRect().bottom, lessThanOrEqualTo(pathRect().top));
    expect(switchRect().width, greaterThan(300));

    await showApp(tester, location: RoutePaths.studyset('japanese'));
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: find.byType(StudysetBreadcrumb),
        matching: find.byType(StudysetPartSwitch),
      ),
      findsOneWidget,
    );
    // The path's line stays as high as its steps.
    expect(pathRect().height, StudysetBreadcrumb.minTarget);
    Rect materialRect() => tester.getRect(
      find
          .ancestor(
            of: find.byType(MaterialPart),
            matching: find.byType(SectionCard),
          )
          .first,
    );
    expect(
      switchRect().center.dx,
      moreOrLessEquals(materialRect().center.dx, epsilon: 1),
    );

    // Where the material is narrower than the switch, all three parts
    // once a card was studied, it ends the line.
    final id = await card('japanese', '猫');
    await PersonDependencies.of(
      tester.element(find.byType(StudysetScreen)),
    ).reviews.record(
      cardId: id,
      rating: Rating.good,
      reviewedAt: clock.now(),
      duration: const Duration(minutes: 2),
    );
    await showApp(
      tester,
      location: RoutePaths.studyset('japanese'),
      width: 860,
    );
    await tester.pumpAndSettle();
    expect(parts(tester), hasLength(3));
    expect(materialRect().width, lessThan(switchRect().width));
    expect(switchRect().right, greaterThan(pathRect().right - 16));
    expect(switchRect().right, lessThanOrEqualTo(pathRect().right));
  });

  testWidgets("a section's buttons end at the material's edge, however "
      'short its title', (tester) async {
    stored('japanese', 'Japanese');
    await card('japanese', '猫');
    await showApp(tester, location: RoutePaths.studyset('japanese'));
    await tester.pumpAndSettle();

    final material = tester.getRect(
      find
          .ancestor(
            of: find.byType(MaterialPart),
            matching: find.byType(SectionCard),
          )
          .first,
    );
    // Browse, then the filter and the menu, the last at the edge: the
    // tools as they show, the folded ways of showing them unseen.
    final shown = [
      for (final toolbar in find.byType(CardListToolbar).evaluate())
        tester.getRect(find.byElementPredicate((each) => each == toolbar)),
    ].where((rect) => rect.width > 0).single;
    expect(shown.right, greaterThan(material.right - 16));
  });

  testWidgets('Progress is always there, nothing yet before anything is '
      'studied; then how much is learnt, what is due, and the study time '
      'this week', (tester) async {
    stored('japanese', 'Japanese');
    final id = await card('japanese', '猫');
    await showApp(tester, location: RoutePaths.studyset('japanese'));
    await tester.pumpAndSettle();
    expect(parts(tester), ['Material', 'Progress', 'Study plan']);
    await openPart(tester, 'Progress');
    expect(find.text('0 of 1 card'), findsOneWidget);
    expect(find.text('0 min'), findsOneWidget);
    await openPart(tester, 'Material');

    await PersonDependencies.of(
      tester.element(find.byType(StudysetScreen)),
    ).reviews.record(
      cardId: id,
      rating: Rating.good,
      reviewedAt: clock.now(),
      duration: const Duration(minutes: 2),
    );
    await tester.pumpAndSettle();
    expect(parts(tester), ['Material', 'Progress', 'Study plan']);

    await openPart(tester, 'Progress');
    expect(find.text('Learned'), findsOneWidget);
    expect(find.text('0 of 1 card'), findsOneWidget);
    expect(find.text('To review'), findsOneWidget);
    // Two minutes on the card count as one.
    expect(find.text('1 min'), findsOneWidget);
  });

  testWidgets('Progress invites choosing the exam below its figures, as '
      'Vaia asks for its date; chosen, it shows how ready the person is', (
    tester,
  ) async {
    stored('japanese', 'Japanese');
    final neko = await card('japanese', '猫');
    await showApp(tester, location: RoutePaths.studyset('japanese'));
    final person = PersonDependencies.of(
      tester.element(find.byType(StudysetScreen)),
    );
    final n5 = await person.tags.create('JLPT-N5');
    await person.tags.setTagsOf(neko, {n5});
    await tester.pump(ExamCubit.settle);
    await tester.pumpAndSettle();

    await openPart(tester, 'Progress');
    expect(find.text('Preparing for an exam?'), findsOneWidget);
    await tester.tap(find.text('Choose the exam'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('JLPT N5'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(find.text('Preparing for an exam?'), findsNothing);
    expect(find.textContaining('In 84 days'), findsOneWidget);
    expect(find.text('0 of 1 flashcard started'), findsOneWidget);
  });

  testWidgets('Progress also counts the steps of the learning paths done, '
      'and lists the PDFs not read to their end, begun first, across the '
      'topics; one opens where it is read', (tester) async {
    stored('japanese', 'Japanese');
    stored('grammar', 'Grammar', parent: 'japanese');
    final paths = LearningPathRepository(pathGateway);
    final path = await paths.createPath(
      'grammar',
      LearningPathContent.titled('Particles'),
    );
    final step = await paths.createStep(
      path,
      StepKind.info,
      StepContent.empty(StepKind.info),
    );
    await paths.createStep(
      path,
      StepKind.info,
      StepContent.empty(StepKind.info),
    );
    void pdf(String id, String studysetId, String title, int pages) =>
        pdfGateway.receiveRemote(
          id: id,
          studysetId: studysetId,
          payload: encodePdfSourcePayload(
            PdfSourceContent(
              title: title,
              fileName: '$title.pdf',
              assetId: 'asset-$id',
              pageCount: pages,
            ),
          ),
        );
    pdf('genki', 'japanese', 'Genki I', 300);
    pdf('tobira', 'grammar', 'Tobira', 200);
    pdf('kana', 'grammar', 'Kana chart', 1);
    await showApp(tester, location: RoutePaths.studyset('japanese'));
    final person = PersonDependencies.of(
      tester.element(find.byType(StudysetScreen)),
    );
    await person.pathProgress.record(step.stepId, AnswerOutcome.continued);
    await person.pdfSources.reached('tobira', 12);
    await person.pdfSources.reached('kana', 1);
    await tester.pumpAndSettle();

    await openPart(tester, 'Progress');

    expect(find.text('Learning paths'), findsOneWidget);
    expect(find.text('of 2 steps done'), findsOneWidget);
    expect(find.text('0 of 1 path finished'), findsOneWidget);
    expect(find.text('Reading'), findsOneWidget);
    expect(find.text('Page 12 of 200'), findsOneWidget);
    expect(find.text('Not begun yet'), findsOneWidget);
    // Read to its end, it is no longer listed.
    expect(find.text('Kana chart'), findsNothing);
    expect(
      tester.getTopLeft(find.text('Tobira')).dy,
      lessThan(tester.getTopLeft(find.text('Genki I')).dy),
    );

    await tester.tap(find.text('Tobira'));
    await tester.pumpAndSettle();

    expect(find.byType(PdfReaderScreen), findsOneWidget);
  });

  group('Preparing for an exam', () {
    testWidgets('a plan offered from level tags is chosen with a date, and '
        'the study plan shows how far the exam is, what it covers and the '
        'pace to it', (tester) async {
      stored('japanese', 'Japanese');
      final neko = await card('japanese', '猫');
      final inu = await card('japanese', '犬');
      await card('japanese', '本');
      await showApp(tester, location: RoutePaths.studyset('japanese'));
      final person = PersonDependencies.of(
        tester.element(find.byType(StudysetScreen)),
      );
      final n5 = await person.tags.create('JLPT-N5');
      await person.tags.setTagsOf(neko, {n5});
      await person.tags.setTagsOf(inu, {n5});
      // The plans are read again once the changes have settled.
      await tester.pump(ExamCubit.settle);
      await tester.pumpAndSettle();

      await openPart(tester, 'Study plan');
      await tester.tap(find.text('Prepare for an exam'));
      await tester.pumpAndSettle();
      expect(find.text('From the level tags'), findsOneWidget);
      await tester.tap(find.text('JLPT N5'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      // Twelve weeks off by default: two cards over eleven weeks of
      // learning.
      expect(find.text('JLPT N5'), findsOneWidget);
      expect(find.textContaining('In 84 days'), findsOneWidget);
      expect(find.text('0 of 2 flashcards started'), findsOneWidget);
      expect(find.text('1 new flashcard a day'), findsOneWidget);
      expect(find.text('Study for the exam'), findsOneWidget);
      // Next up studies for the exam first: one new card at its pace.
      final forExam = find.text('Study 1 flashcard for JLPT N5');
      expect(forExam, findsOneWidget);
      expect(
        tester.getTopLeft(forExam).dy,
        lessThan(tester.getTopLeft(find.text('Study 3 flashcards')).dy),
      );
      final japanese = (await person.studysets.all()).singleWhere(
        (studyset) => studyset.id == 'japanese',
      );
      expect(japanese.content.exam?.plan, 'auto:jlpt:1');
    });

    testWidgets("the studyset's own plan takes whole topics, and can be "
        'deleted again', (tester) async {
      stored('japanese', 'Japanese');
      stored('kana', 'Kana', parent: 'japanese');
      stored('grammar', 'Grammar', parent: 'japanese', position: 'a1');
      await card('kana', 'あ');
      await card('grammar', 'は');
      await showApp(tester, location: RoutePaths.studyset('japanese'));
      await tester.pumpAndSettle();

      await openPart(tester, 'Study plan');
      await tester.tap(find.text('Prepare for an exam'));
      await tester.pumpAndSettle();
      expect(
        find.text(
          'No exam plans yet. Make one from this studyset’s topics and tags.',
        ),
        findsOneWidget,
      );
      await tester.tap(find.text('New exam plan'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'Kana quiz');
      await tester.tap(find.widgetWithText(CheckboxListTile, 'Kana'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save').last);
      await tester.pumpAndSettle();
      expect(find.text('Kana quiz'), findsOneWidget);
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      expect(find.text('Kana quiz'), findsOneWidget);
      expect(find.text('0 of 1 flashcard started'), findsOneWidget);

      await tester.tap(find.byTooltip('Change the exam'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Edit exam plan'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete plan'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Close'));
      await tester.pumpAndSettle();

      expect(find.text('Prepare for an exam'), findsOneWidget);
    });

    testWidgets('an exam whose plan is gone still says how far off it '
        'is', (tester) async {
      final today = clock.now();
      stored(
        'japanese',
        'Japanese',
        exam: ExamChoice(
          plan: 'gone',
          date: DateTime(today.year, today.month, today.day + 60),
        ),
      );
      await showApp(tester, location: RoutePaths.studyset('japanese'));

      await openPart(tester, 'Study plan');

      expect(find.text('This exam plan is gone'), findsOneWidget);
      expect(find.textContaining('In 60 days'), findsOneWidget);
    });

    testWidgets("once the exam's day is over, it shows how far the person "
        'came, without a pace or studying for it', (tester) async {
      final today = clock.now();
      stored(
        'japanese',
        'Japanese',
        examPlans: const [
          ExamPlan(id: 'kana-quiz', name: 'Kana quiz', topics: ['kana']),
        ],
        exam: ExamChoice(
          plan: 'kana-quiz',
          date: DateTime(today.year, today.month, today.day - 3),
        ),
      );
      stored('kana', 'Kana', parent: 'japanese');
      await card('kana', 'あ');
      await showApp(tester, location: RoutePaths.studyset('japanese'));

      await openPart(tester, 'Study plan');

      expect(find.textContaining('It was on'), findsOneWidget);
      expect(find.text('0 of 1 flashcard started'), findsOneWidget);
      expect(find.text('Your pace'), findsNothing);
      expect(find.text('Study for the exam'), findsNothing);
    });

    testWidgets('editing a plan keeps only the topics and tags it shows, '
        'each tag as the flashcards spell it', (tester) async {
      stored(
        'japanese',
        'Japanese',
        examPlans: const [
          ExamPlan(
            id: 'final',
            name: 'Final',
            topics: ['kana', 'gone'],
            tags: ['VERB'],
          ),
        ],
      );
      stored('kana', 'Kana', parent: 'japanese');
      final taberu = await card('kana', '食べる');
      await showApp(tester, location: RoutePaths.studyset('japanese'));
      final person = PersonDependencies.of(
        tester.element(find.byType(StudysetScreen)),
      );
      await person.tags.setTagsOf(taberu, {await person.tags.create('Verb')});

      await openPart(tester, 'Study plan');
      await tester.tap(find.text('Prepare for an exam'));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Edit exam plan'));
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<CheckboxListTile>(
              find.widgetWithText(CheckboxListTile, 'Kana'),
            )
            .value,
        isTrue,
      );
      expect(
        tester
            .widget<FilterChip>(find.widgetWithText(FilterChip, 'Verb'))
            .selected,
        isTrue,
      );
      await tester.tap(find.text('Save').last);
      await tester.pumpAndSettle();

      final japanese = (await person.studysets.all()).singleWhere(
        (studyset) => studyset.id == 'japanese',
      );
      expect(japanese.content.examPlans, const [
        ExamPlan(id: 'final', name: 'Final', topics: ['kana'], tags: ['Verb']),
      ]);
    });
  });

  testWidgets('choosing another part ticks, as the navigation bar does; '
      'the one shown again does not', (tester) async {
    stored('japanese', 'Japanese');
    final haptics = <Object?>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'HapticFeedback.vibrate') {
          haptics.add(call.arguments);
        }
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
    await showApp(tester, location: RoutePaths.studyset('japanese'));
    await tester.pumpAndSettle();

    await openPart(tester, 'Study plan');
    await openPart(tester, 'Material');
    await openPart(tester, 'Material');

    expect(haptics, [
      'HapticFeedbackType.selectionClick',
      'HapticFeedbackType.selectionClick',
    ]);
  });

  testWidgets('pulled down, a part syncs', (tester) async {
    stored('japanese', 'Japanese');
    await card('japanese', 'あ');
    await showApp(tester, location: RoutePaths.studyset('japanese'));
    await tester.pumpAndSettle();

    expect(find.byType(AppRefreshIndicator), findsWidgets);
  });

  group("books on the person's Jellyfin a new studyset's title fits (the "
      "developer's list, 27 Nov 2026)", () {
    JellyfinItem book(String id, String name) => JellyfinItem(
      id: id,
      name: name,
      kind: JellyfinItemKind.book,
      format: 'pdf',
    );
    FakeJellyfinGateway serving() => FakeJellyfinGateway(
      tree: {
        'books': [
          const JellyfinItem(
            id: 'lib-books',
            name: 'Books',
            kind: JellyfinItemKind.library,
            collectionType: 'books',
          ),
        ],
        'lib-books': [
          book('b1', 'Bioinformatics with Python Cookbook'),
          book('b2', 'Genki I'),
        ],
      },
    );

    testWidgets('an empty studyset offers those it fits below its empty '
        'flashcards and files, each opening its sheet', (tester) async {
      stored('bio', 'Bioinformatics');
      await showApp(
        tester,
        location: RoutePaths.studyset('bio'),
        jellyfin: serving(),
      );
      await tester.pumpAndSettle();

      expect(find.text('Suggested from your Jellyfin'), findsOneWidget);
      // Its title on the drawn cover and below it.
      expect(find.text('Bioinformatics with Python Cookbook'), findsWidgets);
      expect(find.text('Genki I'), findsNothing);

      await tester.tap(find.text('Bioinformatics with Python Cookbook').last);
      await tester.pumpAndSettle();
      expect(find.byType(SheetScaffold), findsOneWidget);
    });

    testWidgets('in a tinted box, each a small cover with Add, which the '
        "box's × sends away for the studyset (the developer's list of 17 "
        'Dec 2026)', (tester) async {
      stored('bio', 'Bioinformatics');
      await showApp(
        tester,
        location: RoutePaths.studyset('bio'),
        jellyfin: serving(),
      );
      await tester.pumpAndSettle();

      expect(find.widgetWithText(TextButton, 'Add'), findsWidgets);
      final cover = find.byType(ItemCover).first;
      expect(tester.getSize(cover).width, lessThanOrEqualTo(48));

      await tester.tap(find.byTooltip('Dismiss').first);
      await tester.pumpAndSettle();
      expect(find.text('Suggested from your Jellyfin'), findsNothing);
    });

    // The developer's feedback of 18 Dec 2026.
    testWidgets('on a phone one below the other, and Browse in Jellyfin '
        'opens every book for the studyset', (tester) async {
      stored('bio', 'Bioinformatics');
      await showApp(
        tester,
        location: RoutePaths.studyset('bio'),
        width: 400,
        jellyfin: FakeJellyfinGateway(
          tree: {
            'books': [
              const JellyfinItem(
                id: 'lib-books',
                name: 'Books',
                kind: JellyfinItemKind.library,
                collectionType: 'books',
              ),
            ],
            'lib-books': [
              book('b1', 'Bioinformatics with Python Cookbook'),
              book('b3', 'Bioinformatics Algorithms'),
            ],
          },
        ),
      );
      await tester.pumpAndSettle();

      final covers = [
        for (final element in find.byType(ItemCover).evaluate())
          tester.getRect(find.byWidget(element.widget)),
      ];
      expect(covers, hasLength(2));
      expect(covers[0].left, covers[1].left);
      expect((covers[0].top - covers[1].top).abs(), greaterThan(40));

      await tester.tap(find.text('Browse in Jellyfin'));
      await tester.pumpAndSettle();
      expect(find.text('Books from Jellyfin'), findsWidgets);
    });

    testWidgets('one holding material offers none', (
      tester,
    ) async {
      stored('bio', 'Bioinformatics');
      await card('bio', 'DNA');
      await showApp(
        tester,
        location: RoutePaths.studyset('bio'),
        jellyfin: serving(),
      );
      await tester.pumpAndSettle();
      expect(find.text('Suggested from your Jellyfin'), findsNothing);
    });

    testWidgets('without Jellyfin, none', (tester) async {
      stored('bio', 'Bioinformatics');
      await showApp(tester, location: RoutePaths.studyset('bio'));
      await tester.pumpAndSettle();
      expect(find.text('Suggested from your Jellyfin'), findsNothing);
    });
  });
}
