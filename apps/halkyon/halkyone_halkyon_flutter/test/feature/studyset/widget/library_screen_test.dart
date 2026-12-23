import 'dart:async';
import 'dart:io';

import 'package:clock/clock.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_app/halkyone_app.dart';
import 'package:halkyone_app/testing.dart';
import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:halkyone_halkyon_core/core/content/published_ref.dart';
import 'package:halkyone_halkyon_core/feature/card/data/card_repository.dart';
import 'package:halkyone_halkyon_core/feature/card/model/card_content.dart';
import 'package:halkyone_halkyon_core/feature/practice/data/practice_repository.dart';
import 'package:halkyone_halkyon_core/feature/practice/model/environment_content.dart';
import 'package:halkyone_halkyon_core/feature/practice/model/scenario_content.dart';
import 'package:halkyone_halkyon_core/feature/study/model/studyset_study_options.dart';
import 'package:halkyone_halkyon_core/feature/studyset/data/studyset_payload.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset_content.dart';
import 'package:halkyone_halkyon_core/testing.dart';
import 'package:halkyone_halkyon_flutter/src/core/device_settings/model/device_settings.dart';
import 'package:halkyone_halkyon_flutter/src/core/router/route_paths.dart';
import 'package:halkyone_halkyon_flutter/src/feature/publish/model/publication.dart';
import 'package:halkyone_halkyon_flutter/src/feature/studyset/widget/deleted_studyset_card.dart';
import 'package:halkyone_halkyon_flutter/src/feature/studyset/widget/studyset_card.dart';
import 'package:halkyone_halkyon_flutter/src/feature/studyset/widget/subject_picker.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../support/fake_publish_gateway.dart';
import '../../../support/memory_device_settings_store.dart';
import '../../../support/memory_published_store.dart';
import '../../../support/pump_app.dart';
import '../../../support/test_dependencies.dart';

void main() {
  late FakeStudysetGateway gateway;
  late FakeCardGateway cardGateway;
  late FakeFilePicker files;

  setUp(() {
    gateway = FakeStudysetGateway();
    cardGateway = FakeCardGateway();
    files = FakeFilePicker();
  });

  /// How many syncs ran.
  var syncs = 0;

  /// Shows the library in a window [width] wide, whose studysets
  /// [publishing] publishes and [publishedStore] remembers as published.
  Future<void> showLibrary(
    WidgetTester tester, {
    double width = 1200,
    FakePublishGateway? publishing,
    MemoryPublishedStore? publishedStore,
    FakePracticeGateway? practiceGateway,
  }) async {
    tester.view.physicalSize = Size(width, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    syncs = 0;
    await pumpApp(
      tester,
      testDependencies(
        studysetGateway: gateway,
        cardGateway: cardGateway,
        files: files,
        publishGateway: publishing,
        publishedStore: publishedStore,
        practiceGateway: practiceGateway,
        syncOnce: ({required onMerge}) async => syncs++,
      ),
      location: RoutePaths.library,
    );
  }

  /// Asks for a new studyset from [button], the app bar's Create unless
  /// told otherwise, choosing Studyset over Course.
  Future<void> createStudyset(WidgetTester tester, [Finder? button]) async {
    await tester.tap(button ?? find.widgetWithText(FilledButton, 'Create'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(SheetTile, 'Studyset'));
    await tester.pumpAndSettle();
  }

  /// A studyset on this device before the app starts; a copy of the one
  /// published at [publishedAt].
  void stored(
    String id,
    String title, {
    String? secondaryTitle,
    DateTime? archivedAt,
    DateTime? starredAt,
    String? publishedAt,
    String? subject,
    DateTime? updatedAt,
    bool private = false,
  }) => gateway.receiveRemoteChange(
    id,
    encodeStudysetPayload(
      StudysetContent(
        title: title,
        description: RichContent.empty(),
        secondaryTitle: secondaryTitle,
        published: publishedAt == null
            ? null
            : const PublishedRef(publication: 'p', item: 'i', version: 1),
        publishedAt: publishedAt,
        subject: subject,
      ),
    ),
    archivedAt: archivedAt,
    starredAt: starredAt,
    updatedAt: updatedAt,
    isPrivate: private,
  );

  /// [finder] within the card of the studyset titled [title].
  Finder onCard(String title, Finder finder) => find.descendant(
    of: find.widgetWithText(StudysetCard, title),
    matching: finder,
  );

  /// Chooses [option] in the options of the studyset titled [title].
  Future<void> choose(WidgetTester tester, String title, String option) async {
    await tester.tap(onCard(title, find.byTooltip('Options')));
    await tester.pumpAndSettle();
    await tester.tap(find.text(option));
    await tester.pumpAndSettle();
  }

  testWidgets('on a phone, Create stays where it is while the library '
      "scrolls, which ends with room for it (the developer's, 19 Dec "
      '2026)', (tester) async {
    for (var i = 0; i < 30; i++) {
      stored('set-$i', 'Set ${i.toString().padLeft(2, '0')}');
    }
    await showLibrary(tester, width: 400);
    final button = find.byType(FloatingActionButton);
    expect(button.hitTestable(), findsOneWidget);

    await tester.drag(
      find.byType(CustomScrollView).first,
      const Offset(0, -400),
    );
    await tester.pumpAndSettle();
    expect(button.hitTestable(), findsOneWidget);

    // To the end: the last card clear of the button.
    for (var i = 0; i < 20; i++) {
      await tester.drag(
        find.byType(CustomScrollView).first,
        const Offset(0, -800),
      );
      await tester.pumpAndSettle();
    }
    // the lowest card in view
    final lowest = [
      for (final card in find.byType(StudysetCard).evaluate())
        tester.getBottomLeft(find.byWidget(card.widget)).dy,
    ].reduce((a, b) => a > b ? a : b);
    expect(lowest, lessThanOrEqualTo(tester.getTopLeft(button).dy));
  });

  testWidgets("until this device's first sync went through, an empty "
      'library says it is on its way; then that there are no studysets '
      'yet', (tester) async {
    tester.view.physicalSize = const Size(1200, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final first = Completer<void>();
    await pumpApp(
      tester,
      testDependencies(
        studysetGateway: gateway,
        syncedBefore: false,
        syncOnce: ({required onMerge}) => first.future,
      ),
    );

    // Its spinner turns without end: frames, not settling.
    await tester.tap(tab('Library'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.textContaining('Your library is on its way from'), findsOne);
    expect(find.text('No studysets yet'), findsNothing);

    first.complete();
    await tester.pumpAndSettle();
    expect(find.textContaining('on its way'), findsNothing);
    expect(find.text('No studysets yet'), findsOneWidget);
  });

  testWidgets('while the studysets are read, the grid shows shimmering '
      'skeletons of cards rather than a spinner', (tester) async {
    tester.view.physicalSize = const Size(1200, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    stored('japanese', 'Japanese');
    final hold = Completer<void>();
    gateway.holdReads = hold;
    await pumpApp(
      tester,
      testDependencies(studysetGateway: gateway, cardGateway: cardGateway),
      location: RoutePaths.library,
      settle: false,
    );

    expect(find.byType(Shimmer), findsOneWidget);
    expect(find.byType(SkeletonBox), findsWidgets);
    expect(find.byType(AppLoadingIndicator), findsNothing);

    gateway.holdReads = null;
    hold.complete();
    await tester.pumpAndSettle();
    expect(find.byType(Shimmer), findsNothing);
    expect(find.text('Japanese'), findsOneWidget);
  });

  testWidgets('says when there are no studysets yet', (tester) async {
    await showLibrary(tester);

    expect(find.text('No studysets yet'), findsOneWidget);
  });

  testWidgets('says so when the studysets cannot be read, and reads them '
      'again on Retry', (tester) async {
    gateway.failReads = Exception('Disk unavailable');
    stored('japanese', 'Japanese');

    await showLibrary(tester);

    expect(find.text("Couldn't read your studysets."), findsOneWidget);
    gateway.failReads = null;
    await tester.tap(find.widgetWithText(FilledButton, 'Retry'));
    await tester.pumpAndSettle();
    expect(find.text('Japanese'), findsOneWidget);
  });

  testWidgets('Refresh syncs, from the menu; pulling the list down does not '
      "(the developer's, 17 Dec 2026)", (tester) async {
    stored('japanese', 'Japanese');
    await showLibrary(tester);
    final before = syncs;

    await tester.tap(find.byTooltip('Library options'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Refresh'));
    await tester.pumpAndSettle();
    expect(syncs, before + 1);

    // Below the cards: a card itself can be dragged elsewhere.
    await tester.flingFrom(const Offset(600, 1200), const Offset(0, 400), 1000);
    await tester.pumpAndSettle();
    expect(syncs, before + 1);
  });

  testWidgets("the library's menu ends with About the library, a sheet "
      "explaining it (the developer's, 19 Dec 2026)", (tester) async {
    await showLibrary(tester);

    await tester.tap(find.byTooltip('Library options'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('About the library'));
    await tester.pumpAndSettle();

    expect(find.byType(SheetScaffold), findsOneWidget);
    for (final heading in ['Studysets', 'Shelves', 'Private']) {
      expect(
        find.descendant(
          of: find.byType(SheetScaffold),
          matching: find.text(heading),
        ),
        findsOneWidget,
        reason: heading,
      );
    }
  });

  testWidgets('an empty library is pulled down to sync too', (tester) async {
    await showLibrary(tester);
    expect(find.text('No studysets yet'), findsOneWidget);
    final before = syncs;

    await tester.flingFrom(const Offset(600, 600), const Offset(0, 400), 1000);
    await tester.pumpAndSettle();

    expect(syncs, before + 1);
  });

  testWidgets('creates a studyset with a secondary title and a colour', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await showLibrary(tester);

    await createStudyset(tester);
    expect(find.byType(SheetScaffold), findsOneWidget);
    await tester.enterText(
      find.widgetWithText(TextField, 'Title'),
      'Vocabulary',
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'Secondary title'),
      'japanese',
    );
    await tester.tap(find.bySemanticsLabel('Color: Cobalt'));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Fern'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Create').last);
    await tester.pumpAndSettle();

    expect(find.text('JAPANESE'), findsOneWidget);
    expect(find.text('Vocabulary'), findsOneWidget);
    expect(
      decodeStudysetPayload(gateway.writes.single.$2),
      StudysetContent(
        title: 'Vocabulary',
        description: RichContent.empty(),
        secondaryTitle: 'JAPANESE',
        colorName: 'fern',
      ),
    );
    semantics.dispose();
  });

  testWidgets("a secondary title takes up to a title's 120 characters, so "
      "a book's subtitle fits (the developer's, 19 Dec 2026: 60 cut one)", (
    tester,
  ) async {
    await showLibrary(tester);
    await createStudyset(tester);
    await tester.enterText(find.widgetWithText(TextField, 'Title'), 'Book');
    const subtitle =
        'Building Accurate Digital Environments with 3D Point Cloud '
        'Workflows';
    await tester.enterText(
      find.widgetWithText(TextField, 'Secondary title'),
      subtitle,
    );
    await tester.pump();
    await tester.tap(find.text('Create').last);
    await tester.pumpAndSettle();

    expect(
      decodeStudysetPayload(gateway.writes.single.$2).secondaryTitle,
      subtitle.toUpperCase(),
    );
  });

  testWidgets('a new studyset is cobalt unless another colour is chosen', (
    tester,
  ) async {
    await showLibrary(tester);

    await createStudyset(tester);
    await tester.enterText(find.widgetWithText(TextField, 'Title'), 'Kanji');
    await tester.pump();
    await tester.tap(find.text('Create').last);
    await tester.pumpAndSettle();

    expect(
      decodeStudysetPayload(gateway.writes.single.$2).colorName,
      'cobalt',
    );
  });

  group("a studyset's subject (the developer's decisions of 9 and 10 Nov "
      '2026)', () {
    Future<void> pickSubject(WidgetTester tester, String name) async {
      await tester.tap(find.text('Choose a subject'));
      await tester.pumpAndSettle();
      final row = find.widgetWithText(ListTile, name);
      await tester.scrollUntilVisible(
        row,
        200,
        scrollable: find
            .descendant(
              of: find.byType(SheetScaffold).last,
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await tester.pumpAndSettle();
      await tester.tap(row);
      await tester.pumpAndSettle();
    }

    /// The subject the sheet's field shows.
    Finder subjectShown(String name) => find.descendant(
      of: find.ancestor(
        of: find.byType(SubjectBadge),
        matching: find.byType(ListTile),
      ),
      matching: find.text(name),
    );

    testWidgets('is picked from the subjects in their groups, and gives the '
        'studyset its colour', (tester) async {
      final semantics = tester.ensureSemantics();
      await showLibrary(tester);
      await createStudyset(tester);
      await tester.enterText(find.widgetWithText(TextField, 'Title'), 'Kanji');

      await tester.tap(find.text('Choose a subject'));
      await tester.pumpAndSettle();
      expect(find.text('Sciences and health'), findsOneWidget);
      await tester.tap(find.byTooltip('Close').last);
      await tester.pumpAndSettle();
      await pickSubject(tester, 'Languages');

      expect(subjectShown('Languages'), findsOneWidget);
      expect(find.bySemanticsLabel('Color: Cerise'), findsOneWidget);
      await tester.tap(find.text('Create').last);
      await tester.pumpAndSettle();
      final content = decodeStudysetPayload(gateway.writes.single.$2);
      expect(content.subject, 'languages');
      expect(content.colorName, 'cerise');
      semantics.dispose();
    });

    testWidgets("its colour stays the studyset's to change", (tester) async {
      final semantics = tester.ensureSemantics();
      await showLibrary(tester);
      await createStudyset(tester);
      await tester.enterText(find.widgetWithText(TextField, 'Title'), 'Rust');
      await pickSubject(tester, 'Software engineering');

      await tester.tap(find.bySemanticsLabel('Color: Enzian'));
      await tester.pumpAndSettle();
      await tester.tap(find.bySemanticsLabel('Fern'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Create').last);
      await tester.pumpAndSettle();

      final content = decodeStudysetPayload(gateway.writes.single.$2);
      expect(content.subject, 'software-engineering');
      expect(content.colorName, 'fern');
      semantics.dispose();
    });

    testWidgets('editing shows the one chosen, and keeps one this app '
        'version does not know', (tester) async {
      stored('origami', 'Origami', subject: 'paper-folding');
      stored('japanese', 'Japanese', subject: 'languages');
      await showLibrary(tester);

      await choose(tester, 'Japanese', 'Edit');
      expect(subjectShown('Languages'), findsOneWidget);
      await tester.tap(find.byTooltip('Close'));
      await tester.pumpAndSettle();

      await choose(tester, 'Origami', 'Edit');
      expect(find.text('Choose a subject'), findsOneWidget);
      await tester.enterText(
        find.widgetWithText(TextField, 'Origami'),
        'Paper',
      );
      await tester.pump();
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(
        decodeStudysetPayload(gateway.writes.last.$2).subject,
        'paper-folding',
      );
    });
  });

  group("shelved and narrowed as Vaia's library (ADR 0041, D8, the "
      "developer's decisions of 10 Nov 2026)", () {
    final now = DateTime.now().toUtc();
    DateTime daysAgo(int days) => now.subtract(Duration(days: days));

    testWidgets('the favourites first, then the last 7 days, the last '
        "month and before, each under its heading (the favourites' shelf "
        "back on 21 Nov 2026, the developer's); the archive last", (
      tester,
    ) async {
      stored('old', 'Old', updatedAt: daysAgo(90));
      stored('recent', 'Recent', updatedAt: daysAgo(1));
      stored('weeks', 'Weeks', updatedAt: daysAgo(14));
      stored('star', 'Star', updatedAt: daysAgo(200), starredAt: daysAgo(1));
      stored('rest', 'Rest', updatedAt: daysAgo(2), archivedAt: daysAgo(2));
      await showLibrary(tester);
      double topOf(Finder finder) => tester.getTopLeft(finder).dy;

      final order = [
        'Favorites',
        'Star',
        'Last 7 days',
        'Recent',
        'Last month',
        'Weeks',
        'Older',
        'Old',
        'Archived',
      ];
      for (final (before, after) in [
        for (var i = 1; i < order.length; i++) (order[i - 1], order[i]),
      ]) {
        expect(
          topOf(find.text(before).first),
          lessThan(topOf(find.text(after).first)),
          reason: '$before above $after',
        );
      }
    });

    testWidgets('a shelf folds and opens as the archive does, counting its '
        'studysets, and the device keeps it folded (decided 17 Nov 2026)', (
      tester,
    ) async {
      final settings = MemoryDeviceSettingsStore();
      stored('recent', 'Recent', updatedAt: daysAgo(1));
      stored('fresh', 'Fresh', updatedAt: daysAgo(2));
      stored('weeks', 'Weeks', updatedAt: daysAgo(14));
      tester.view.physicalSize = const Size(1200, 1600);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await pumpApp(
        tester,
        testDependencies(
          studysetGateway: gateway,
          cardGateway: cardGateway,
          deviceSettingsStore: settings,
        ),
        location: RoutePaths.library,
      );
      Finder count(String shelf, String count) => find.descendant(
        of: find.ancestor(of: find.text(shelf), matching: find.byType(InkWell)),
        matching: find.text(count),
      );
      expect(count('Last 7 days', '2'), findsOneWidget);
      expect(count('Last month', '1'), findsOneWidget);

      await tester.tap(find.text('Last 7 days'));
      await tester.pumpAndSettle();
      expect(find.widgetWithText(StudysetCard, 'Recent'), findsNothing);
      expect(find.widgetWithText(StudysetCard, 'Fresh'), findsNothing);
      expect(find.widgetWithText(StudysetCard, 'Weeks'), findsOneWidget);
      expect(
        count('Last 7 days', '2'),
        findsOneWidget,
        reason: 'still counted',
      );
      expect(settings.writes.last.foldedShelves, {'lastWeek'});

      await tester.tap(find.text('Last 7 days'));
      await tester.pumpAndSettle();
      expect(find.widgetWithText(StudysetCard, 'Recent'), findsOneWidget);
      expect(settings.writes.last.foldedShelves, isEmpty);
    });

    testWidgets('opens with the shelves the device keeps folded, and a search '
        'finds what rests in them', (tester) async {
      stored('recent', 'Recent', updatedAt: daysAgo(1));
      stored('weeks', 'Weeks', updatedAt: daysAgo(14));
      tester.view.physicalSize = const Size(1200, 1600);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await pumpApp(
        tester,
        testDependencies(
          studysetGateway: gateway,
          cardGateway: cardGateway,
          deviceSettings: const DeviceSettings(foldedShelves: {'lastWeek'}),
        ),
        location: RoutePaths.library,
      );
      expect(find.text('Last 7 days'), findsOneWidget);
      expect(find.widgetWithText(StudysetCard, 'Recent'), findsNothing);
      expect(find.widgetWithText(StudysetCard, 'Weeks'), findsOneWidget);

      await tester.tap(find.byTooltip('Search'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'rec');
      await tester.pumpAndSettle();
      expect(find.widgetWithText(StudysetCard, 'Recent'), findsOneWidget);

      await tester.tap(find.byTooltip('Close search'));
      await tester.pumpAndSettle();
      expect(
        find.widgetWithText(StudysetCard, 'Recent'),
        findsNothing,
        reason: 'folded again once the search ends',
      );
    });

    testWidgets('the dropdown offers the subjects in use, narrows the '
        'library to one, and the device keeps it', (tester) async {
      final settings = MemoryDeviceSettingsStore();
      stored('rust', 'Rust', subject: 'software-engineering');
      stored('japanese', 'Japanese', subject: 'languages');
      stored('notes', 'Notes');
      tester.view.physicalSize = const Size(1200, 1600);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await pumpApp(
        tester,
        testDependencies(
          studysetGateway: gateway,
          cardGateway: cardGateway,
          deviceSettingsStore: settings,
        ),
        location: RoutePaths.library,
      );

      double turns() => tester
          .widget<AnimatedRotation>(
            find.descendant(
              of: find.byTooltip('Show one subject'),
              matching: find.byType(AnimatedRotation),
            ),
          )
          .turns;
      expect(turns(), 0);
      await tester.tap(find.text('All subjects'));
      await tester.pumpAndSettle();
      expect(turns(), 0.5, reason: 'its arrow points up while open');
      expect(
        find.widgetWithText(MenuItemButton, 'Software engineering'),
        findsOneWidget,
      );
      expect(
        find.widgetWithText(MenuItemButton, 'Other / not sure'),
        findsOneWidget,
      );
      expect(find.text('Biology'), findsNothing, reason: 'not in use');
      await tester.tap(find.widgetWithText(MenuItemButton, 'Languages'));
      await tester.pumpAndSettle();

      expect(find.widgetWithText(StudysetCard, 'Japanese'), findsOneWidget);
      expect(find.widgetWithText(StudysetCard, 'Rust'), findsNothing);
      expect(find.widgetWithText(StudysetCard, 'Notes'), findsNothing);
      expect(settings.writes.last.librarySubject, 'languages');

      await tester.tap(find.byTooltip('Show one subject'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(MenuItemButton, 'Other / not sure'));
      await tester.pumpAndSettle();
      expect(find.widgetWithText(StudysetCard, 'Notes'), findsOneWidget);
      expect(find.widgetWithText(StudysetCard, 'Japanese'), findsNothing);
    });

    testWidgets('opens on the subject kept', (
      tester,
    ) async {
      stored('rust', 'Rust', subject: 'software-engineering');
      stored('japanese', 'Japanese', subject: 'languages');
      tester.view.physicalSize = const Size(1200, 1600);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await pumpApp(
        tester,
        testDependencies(
          studysetGateway: gateway,
          cardGateway: cardGateway,
          deviceSettings: const DeviceSettings(librarySubject: 'languages'),
        ),
        location: RoutePaths.library,
      );
      expect(find.widgetWithText(StudysetCard, 'Rust'), findsNothing);
      expect(find.widgetWithText(StudysetCard, 'Japanese'), findsOneWidget);
    });

    testWidgets('a subject kept but no longer in use shows all', (
      tester,
    ) async {
      stored('rust', 'Rust', subject: 'software-engineering');
      tester.view.physicalSize = const Size(1200, 1600);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await pumpApp(
        tester,
        testDependencies(
          studysetGateway: gateway,
          cardGateway: cardGateway,
          deviceSettings: const DeviceSettings(librarySubject: 'biology'),
        ),
        location: RoutePaths.library,
      );
      expect(find.widgetWithText(StudysetCard, 'Rust'), findsOneWidget);
      expect(find.text('All subjects'), findsOneWidget);
    });
  });

  group("Your sets and Saved sets (the developer's, 16 Nov 2026; one list "
      'with a dropdown since 17 Nov)', () {
    /// Mine, made here; Shared, mine shared with others; Copy, from
    /// Explore; Alice's, which Alice shared with the person.
    void four() {
      stored('mine', 'Mine');
      stored('shared', 'Shared');
      stored('copy', 'Copy', publishedAt: 'https://halkyon.li/s/copy');
      stored('alices', "Alice's");
      gateway.shared
        ..['shared'] = (space: 'space-own', viewOnly: false)
        ..['alices'] = (space: 'space-alice', viewOnly: false);
    }

    /// The person's spaces as the instance lists them: theirs, and an
    /// Editor in Alice's.
    final spaces = _Spaces([
      (
        id: 'space-own',
        kind: 'studyset',
        role: SpaceRole.owner,
        isNew: false,
        sharedBy: null,
      ),
      (
        id: 'space-alice',
        kind: 'studyset',
        role: SpaceRole.editor,
        isNew: false,
        sharedBy: null,
      ),
    ]);

    Future<void> show(
      WidgetTester tester, {
      SharedSpaceGateway? shared,
      MemoryDeviceSettingsStore? settings,
      DeviceSettings device = const DeviceSettings(),
      MemorySpaceOwnerStore? owners,
    }) async {
      tester.view.physicalSize = const Size(1200, 1600);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await pumpApp(
        tester,
        testDependencies(
          studysetGateway: gateway,
          cardGateway: cardGateway,
          sharedSpaces: shared ?? spaces,
          deviceSettingsStore: settings,
          deviceSettings: device,
          spaceOwnerStore: owners,
        ),
        location: RoutePaths.library,
      );
    }

    Finder card(String title) => find.widgetWithText(StudysetCard, title);

    /// Chooses [label] in the sets' dropdown beside the subjects'.
    Future<void> sets(WidgetTester tester, String label) async {
      await tester.tap(find.byTooltip('Whose studysets show'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(MenuItemButton, label));
      await tester.pumpAndSettle();
    }

    testWidgets('one list of them all, no tabs; beside the subjects, By you '
        'narrows it to what the person made, shared or not, Saved to the '
        'copies from Explore and what others shared; the device keeps it '
        "(the developer's, 17 Nov 2026)", (tester) async {
      four();
      final settings = MemoryDeviceSettingsStore();
      await show(tester, settings: settings);

      expect(find.byType(Tab), findsNothing);
      expect(find.byType(TabBar), findsNothing);
      for (final title in ['Mine', 'Shared', 'Copy', "Alice's"]) {
        expect(card(title), findsOneWidget, reason: title);
      }
      final subjects = tester.getRect(find.text('All subjects'));
      final owners = tester.getRect(find.text('All sets'));
      expect(owners.center.dy, moreOrLessEquals(subjects.center.dy));
      expect(owners.left, greaterThan(subjects.right), reason: 'one row');

      await sets(tester, 'By you');
      expect(card('Mine'), findsOneWidget);
      expect(card('Shared'), findsOneWidget);
      expect(card('Copy'), findsNothing);
      expect(card("Alice's"), findsNothing);
      expect(settings.writes.last.librarySets, 'yours');

      await sets(tester, 'Saved');
      expect(card('Copy'), findsOneWidget);
      expect(card("Alice's"), findsOneWidget);
      expect(card('Mine'), findsNothing);
      expect(card('Shared'), findsNothing);
      expect(settings.writes.last.librarySets, 'saved');

      await sets(tester, 'All sets');
      expect(card('Mine'), findsOneWidget);
      expect(card('Copy'), findsOneWidget);
      expect(settings.writes.last.librarySets, 'all');
    });

    testWidgets('opens on the sets kept', (tester) async {
      four();
      await show(tester, device: const DeviceSettings(librarySets: 'saved'));
      expect(find.text('Saved'), findsOneWidget);
      expect(card('Copy'), findsOneWidget);
      expect(card('Mine'), findsNothing);
    });

    // The developer's, 18 Dec 2026: as the subject stays, so do they.
    testWidgets('a search looks within them, which stay in view to be '
        'changed', (tester) async {
      four();
      await show(tester, device: const DeviceSettings(librarySets: 'yours'));
      await tester.tap(find.byTooltip('Search'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'i');
      await tester.pumpAndSettle();
      expect(card('Mine'), findsOneWidget);
      expect(card("Alice's"), findsNothing);

      await sets(tester, 'All sets');
      expect(card('Mine'), findsOneWidget);
      expect(card("Alice's"), findsOneWidget);
    });

    testWidgets('whose spaces are whose is kept on the device, so Saved '
        'stays put without the instance', (tester) async {
      four();
      final owners = MemorySpaceOwnerStore();
      await show(tester, owners: owners);
      expect(owners.kept, {'space-alice'});

      // Another start, the instance out of reach.
      await tester.pumpWidget(const SizedBox());
      await show(tester, shared: _Spaces(null), owners: owners);
      await sets(tester, 'Saved');
      expect(card("Alice's"), findsOneWidget);
      expect(card('Mine'), findsNothing);
    });

    testWidgets('narrowed to none, it says what goes there', (tester) async {
      stored('mine', 'Mine');
      await show(tester);
      await sets(tester, 'Saved');
      expect(
        find.text(
          'Studysets copied from Explore and those others share with you '
          'show here.',
        ),
        findsOneWidget,
      );
      expect(
        find.text('Saved'),
        findsOneWidget,
        reason: 'the dropdown stays, to go back',
      );
    });
  });

  testWidgets('creating waits for a title', (tester) async {
    await showLibrary(tester);
    await createStudyset(tester);
    FilledButton create() => tester.widget<FilledButton>(
      find.widgetWithText(FilledButton, 'Create').last,
    );
    expect(create().onPressed, isNull);
    // The title is required: said below it, its outline stronger, while
    // it is empty.
    expect(find.text('Required'), findsOneWidget);

    await tester.enterText(find.widgetWithText(TextField, 'Title'), '  ');
    await tester.pump();
    expect(create().onPressed, isNull);
    expect(find.text('Required'), findsOneWidget);

    await tester.enterText(find.widgetWithText(TextField, 'Title'), 'Kanji');
    await tester.pump();
    expect(create().onPressed, isNotNull);
    expect(find.text('Required'), findsNothing);
  });

  testWidgets('closing the sheet with changes asks first; staying keeps '
      'them, discarding closes it', (tester) async {
    await showLibrary(tester);
    await createStudyset(tester);
    await tester.enterText(find.widgetWithText(TextField, 'Title'), 'Kanji');
    await tester.pump();

    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();
    expect(find.text('Discard changes?'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.byType(SheetScaffold), findsOneWidget);
    expect(find.text('Kanji'), findsOneWidget);

    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Discard'));
    await tester.pumpAndSettle();

    expect(find.byType(SheetScaffold), findsNothing);
    expect(gateway.writes, isEmpty);
  });

  testWidgets("the bottom sheet doesn't swipe away, which would lose "
      'changes without asking; a tap beside it asks', (tester) async {
    await showLibrary(tester, width: 400);
    await createStudyset(tester, find.byTooltip('Create'));
    await tester.enterText(find.widgetWithText(TextField, 'Title'), 'Kanji');
    await tester.pump();

    await tester.fling(
      find.text('Create studyset'),
      const Offset(0, 600),
      2000,
    );
    await tester.pumpAndSettle();
    expect(find.byType(SheetScaffold), findsOneWidget);
    expect(find.text('Kanji'), findsOneWidget);

    await tester.tapAt(const Offset(200, 20));
    await tester.pumpAndSettle();
    expect(find.text('Discard changes?'), findsOneWidget);
  });

  testWidgets('closing an untouched sheet asks nothing', (tester) async {
    await showLibrary(tester);
    await createStudyset(tester);

    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();

    expect(find.text('Discard changes?'), findsNothing);
    expect(find.byType(SheetScaffold), findsNothing);
  });

  testWidgets('edits a studyset from its options', (tester) async {
    stored('japanese', 'Japanese');
    await showLibrary(tester);

    await choose(tester, 'Japanese', 'Edit');
    expect(find.text('Edit studyset'), findsOneWidget);
    await tester.enterText(
      find.widgetWithText(TextField, 'Japanese'),
      '日本語',
    );
    await tester.pump();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(find.text('日本語'), findsOneWidget);
    expect(find.text('Japanese'), findsNothing);
  });

  testWidgets('a favourite stands first, on its own shelf, however long '
      "ago it was used, and only there (the developer's, 21 Nov 2026)", (
    tester,
  ) async {
    final now = DateTime.now().toUtc();
    stored('japanese', 'Japanese', updatedAt: now);
    stored(
      'german',
      'German',
      starredAt: now,
      updatedAt: now.subtract(const Duration(days: 200)),
    );

    await showLibrary(tester);

    expect(find.text('German'), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('Favorites')).dy,
      lessThan(tester.getTopLeft(find.text('German')).dy),
    );
    expect(
      tester.getTopLeft(find.text('German')).dy,
      lessThan(tester.getTopLeft(find.text('Japanese')).dy),
    );
  });

  testWidgets("Ctrl+K opens the search, ready to type (the developer's, 27 "
      'Nov 2026)', (tester) async {
    stored('japanese', 'Japanese');
    await showLibrary(tester);
    expect(find.widgetWithText(TextField, 'Search studysets'), findsNothing);

    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyK);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await tester.pumpAndSettle();

    final field = find.widgetWithText(TextField, 'Search studysets');
    expect(field, findsOneWidget);
    expect(
      tester
          .widget<EditableText>(
            find.descendant(of: field, matching: find.byType(EditableText)),
          )
          .focusNode
          .hasFocus,
      isTrue,
    );
  });

  testWidgets("a studyset's options add it to the favourites and remove it, "
      "as its heart does (the developer's, 17 Nov 2026)", (tester) async {
    stored('japanese', 'Japanese');
    await showLibrary(tester);
    Future<DateTime?> starredAt() async =>
        (await gateway.all()).single.starredAt;

    await choose(tester, 'Japanese', 'Add to favorites');
    expect(await starredAt(), isNotNull);
    await choose(tester, 'Japanese', 'Remove from favorites');
    expect(await starredAt(), isNull);
  });

  testWidgets("a favourite's heart takes it away with Undo, which gives it "
      "back its star as it was (the developer's, 27 Nov 2026)", (tester) async {
    final since = DateTime.utc(2026, 11, 3, 9);
    stored('japanese', 'Japanese', starredAt: since);
    await showLibrary(tester);
    Future<DateTime?> starredAt() async =>
        (await gateway.all()).single.starredAt;

    await tester.tap(
      find.descendant(
        of: find.widgetWithText(StudysetCard, 'Japanese'),
        matching: find.byTooltip('Remove from favorites'),
      ),
    );
    await tester.pumpAndSettle();
    expect(await starredAt(), isNull);
    expect(find.text('Removed from favorites'), findsOneWidget);

    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(await starredAt(), since);
  });

  testWidgets('archiving tucks a studyset into the closed archive; Undo '
      'brings it back', (tester) async {
    stored('japanese', 'Japanese');
    stored('german', 'German');
    await showLibrary(tester);

    await choose(tester, 'Japanese', 'Archive');
    expect(find.text('Studyset archived'), findsOneWidget);
    expect(find.text('Japanese'), findsNothing);
    expect(find.text('Archived'), findsOneWidget);

    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();

    expect(find.text('Japanese'), findsOneWidget);
    expect(find.text('Archived'), findsNothing);
  });

  testWidgets('the archive opens to show what rests there, which can be '
      'unarchived', (tester) async {
    stored('japanese', 'Japanese');
    stored('kanji', 'Kanji', archivedAt: DateTime.utc(2026, 10));
    await showLibrary(tester);
    expect(find.text('Kanji'), findsNothing);

    await tester.tap(find.text('Archived'));
    await tester.pumpAndSettle();
    expect(find.text('Kanji'), findsOneWidget);
    await choose(tester, 'Kanji', 'Unarchive');

    expect(find.text('Studyset unarchived'), findsOneWidget);
    expect(find.text('Archived'), findsNothing);
    expect(find.text('Kanji'), findsOneWidget);
  });

  // The developer's list of 17 Dec 2026: a section opening scrolls to its
  // top, its cards coming in as a wave; closing takes them out again.
  // The developer's list of 17 Dec 2026: as the Profile's tab, the section
  // scrolled into shows small under the title, as Strava's, rather than
  // sticky headers; the subject and whose menus scroll away.
  testWidgets('the section scrolled into shows small under the title, which, '
      'tapped, scrolls back to the top', (tester) async {
    DateTime daysAgo(int days) =>
        DateTime.now().toUtc().subtract(Duration(days: days));
    for (var index = 0; index < 3; index++) {
      stored('f$index', 'Favourite $index', starredAt: DateTime.utc(2026, 11));
    }
    for (var index = 0; index < 10; index++) {
      stored('s$index', 'Studyset $index', updatedAt: daysAgo(1));
    }
    for (var index = 0; index < 10; index++) {
      stored('o$index', 'Old $index', updatedAt: daysAgo(90));
    }
    await showLibrary(tester);
    tester.view.physicalSize = const Size(400, 800);
    await tester.pumpAndSettle();
    Finder inBar(String text) =>
        find.descendant(of: find.byType(AppBar), matching: find.text(text));
    final list = _libraryList;
    expect(inBar('Library'), findsOneWidget);
    expect(inBar('Favorites'), findsNothing);
    final dropdown = tester.getTopLeft(find.text('All subjects')).dy;

    await tester.scrollUntilVisible(
      find.text('Favourite 1'),
      100,
      scrollable: list,
    );
    await tester.pumpAndSettle();
    expect(inBar('Favorites'), findsOneWidget);
    expect(find.text('All subjects').hitTestable(), findsNothing);

    await tester.scrollUntilVisible(
      find.text('Studyset 9'),
      100,
      scrollable: list,
    );
    await tester.pumpAndSettle();
    expect(inBar('Last 7 days'), findsOneWidget);
    expect(inBar('Favorites'), findsNothing);

    await tester.scrollUntilVisible(find.text('Old 9'), 200, scrollable: list);
    await tester.pumpAndSettle();
    expect(inBar('Older'), findsOneWidget);

    await tester.tap(inBar('Older'));
    await tester.pumpAndSettle();
    expect(inBar('Older'), findsNothing);
    expect(tester.getTopLeft(find.text('All subjects')).dy, dropdown);
  });

  testWidgets('a section opened scrolls its header to the top, its cards '
      'coming in one after another; closed, they go before it folds', (
    tester,
  ) async {
    for (var index = 0; index < 8; index++) {
      stored('s$index', 'Studyset $index');
    }
    for (var index = 0; index < 15; index++) {
      stored(
        'a$index',
        'Archived $index',
        archivedAt: DateTime.utc(2026, 10),
      );
    }
    await showLibrary(tester);
    tester.view.physicalSize = const Size(1200, 700);
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Archived'),
      200,
      scrollable: _libraryList,
    );
    // still, so that the tap opens rather than stops it
    await tester.pumpAndSettle();

    /// The opacities of the archive's cards built, as their wave has them.
    List<double> opacities() => [
      for (final card
          in find
              .byWidgetPredicate(
                (widget) =>
                    widget is StudysetCard &&
                    widget.studyset.content.title.startsWith('Archived '),
              )
              .evaluate())
        tester
            .widget<FadeTransition>(
              find
                  .ancestor(
                    of: find.byWidget(card.widget),
                    matching: find.byType(FadeTransition),
                  )
                  .first,
            )
            .opacity
            .value,
    ];

    await tester.tap(find.text('Archived'));
    await tester.pump();
    // frame by frame, as the wave and the scroll start from the first
    for (var frame = 0; frame < 8; frame++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(opacities(), contains(1.0), reason: 'the first come in');
    expect(
      opacities().where((opacity) => opacity < 1),
      isNotEmpty,
      reason: 'the later still coming',
    );
    await tester.pumpAndSettle();
    expect(opacities(), everyElement(1.0));
    final list = tester.getRect(find.byType(CustomScrollView).last);
    expect(
      tester.getTopLeft(find.text('Archived')).dy - list.top,
      lessThan(24),
      reason: 'its header at the top of the list',
    );

    await tester.tap(find.text('Archived'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(opacities(), isNotEmpty, reason: 'still there as they go');
    expect(opacities().where((opacity) => opacity < 1), isNotEmpty);
    await tester.pumpAndSettle();
    expect(find.widgetWithText(StudysetCard, 'Archived 0'), findsNothing);
  });

  testWidgets('searches titles and secondary titles, the archive too', (
    tester,
  ) async {
    stored('vocabulary', 'Vocabulary', secondaryTitle: 'Japanese');
    stored('grammar', 'Grammar');
    stored(
      'kanji',
      'Kanji',
      secondaryTitle: 'Japanese',
      archivedAt: DateTime.utc(2026, 10),
    );
    await showLibrary(tester);

    await tester.tap(find.byTooltip('Search'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'japan');
    await tester.pumpAndSettle();
    expect(find.text('Vocabulary'), findsOneWidget);
    expect(find.text('Kanji'), findsOneWidget);
    expect(find.text('Grammar'), findsNothing);

    await tester.tap(find.byTooltip('Close search'));
    await tester.pumpAndSettle();

    expect(find.text('Grammar'), findsOneWidget);
    expect(find.text('Kanji'), findsNothing, reason: 'the archive is closed');
  });

  testWidgets('on a phone the search grows over the title, and the arrow '
      "before it closes it (the developer's list of 17 Dec 2026)", (
    tester,
  ) async {
    stored('vocabulary', 'Vocabulary');
    stored('grammar', 'Grammar');
    await showLibrary(tester, width: 400);
    final title = find.descendant(
      of: find.byType(AppBar),
      matching: find.text('Library'),
    );
    expect(title, findsOneWidget);

    await tester.tap(find.byTooltip('Search'));
    await tester.pumpAndSettle();
    expect(title, findsNothing);
    await tester.enterText(find.byType(TextField), 'gram');
    await tester.pumpAndSettle();
    expect(find.text('Vocabulary'), findsNothing);

    await tester.tap(find.byTooltip('Close search'));
    await tester.pumpAndSettle();
    expect(title, findsOneWidget);
    expect(find.text('Vocabulary'), findsOneWidget);
  });

  /// Whether the To study chip shows: it keeps its room while hidden.
  bool toStudyShown(WidgetTester tester) =>
      tester
          .widget<AnimatedOpacity>(
            find.ancestor(
              of: find.widgetWithText(InputChip, 'To study'),
              matching: find.byType(AnimatedOpacity),
            ),
          )
          .opacity ==
      1;

  testWidgets('pulled down, it shows only what has something to study now, '
      'a chip saying so; its × or another pull shows everything (the '
      "developer's list of 17 Dec 2026)", (tester) async {
    stored('japanese', 'Japanese');
    stored('latin', 'Latin');
    stored('greek', 'Greek', archivedAt: DateTime.utc(2026, 10));
    final cards = CardRepository(cardGateway);
    addTearDown(cards.dispose);
    for (final studyset in ['japanese', 'greek']) {
      await tester.runAsync(
        () => cards.create(
          studyset,
          CardContent(
            front: RichContent.plain('猫'),
            back: RichContent.plain('cat'),
          ),
        ),
      );
    }
    await showLibrary(tester, width: 400);
    expect(find.widgetWithText(StudysetCard, 'Latin'), findsOneWidget);

    Future<void> pull() async {
      final gesture = await tester.startGesture(
        tester.getCenter(find.widgetWithText(StudysetCard, 'Japanese')),
      );
      for (var i = 0; i < 20; i++) {
        await gesture.moveBy(const Offset(0, 20));
        await tester.pump();
      }
      await gesture.up();
      await tester.pumpAndSettle();
    }

    await pull();
    expect(find.widgetWithText(StudysetCard, 'Japanese'), findsOneWidget);
    expect(find.widgetWithText(StudysetCard, 'Latin'), findsNothing);
    expect(find.text('Archived'), findsNothing, reason: 'nothing to study');
    final chip = find.widgetWithText(InputChip, 'To study');
    expect(chip, findsOneWidget);
    // Beside the dropdowns, grown in.
    expect(
      tester.getCenter(chip).dy,
      moreOrLessEquals(
        tester.getCenter(find.byTooltip('Whose studysets show')).dy,
        epsilon: 8,
      ),
    );
    expect(
      find.ancestor(of: chip, matching: find.byType(ScaleTransition)),
      findsWidgets,
    );
    // On a phone the row scrolls so that it shows.
    expect(tester.getRect(chip).right, lessThanOrEqualTo(400));

    await tester.tap(find.byTooltip('Show everything'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(StudysetCard, 'Latin'), findsOneWidget);
    expect(toStudyShown(tester), isFalse);

    await pull();
    await pull();
    expect(find.widgetWithText(StudysetCard, 'Latin'), findsOneWidget);
  });

  testWidgets('a pointer over the row of menus finds To study there, '
      'unselected, a click narrowing the list as a pull does and another '
      "widening it (the developer's, 18 Dec 2026: a mouse can't pull)", (
    tester,
  ) async {
    stored('japanese', 'Japanese');
    stored('latin', 'Latin');
    final cards = CardRepository(cardGateway);
    addTearDown(cards.dispose);
    await tester.runAsync(
      () => cards.create(
        'japanese',
        CardContent(
          front: RichContent.plain('猫'),
          back: RichContent.plain('cat'),
        ),
      ),
    );
    await showLibrary(tester);
    final chip = find.widgetWithText(InputChip, 'To study');
    expect(toStudyShown(tester), isFalse);
    // Its room kept, the row and what is below it stand still as it comes.
    final below = tester.getRect(find.widgetWithText(StudysetCard, 'Japanese'));

    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    addTearDown(mouse.removePointer);
    await mouse.addPointer(location: Offset.zero);
    await mouse.moveTo(
      tester.getCenter(find.byTooltip('Whose studysets show')),
    );
    await tester.pumpAndSettle();
    expect(toStudyShown(tester), isTrue);
    expect(tester.widget<InputChip>(chip).selected, isFalse);
    expect(
      tester.getRect(find.widgetWithText(StudysetCard, 'Japanese')),
      below,
    );

    await tester.tap(chip);
    await tester.pumpAndSettle();
    expect(find.widgetWithText(StudysetCard, 'Latin'), findsNothing);
    expect(tester.widget<InputChip>(chip).selected, isTrue);

    // Away from the row it stays while it narrows the list.
    await mouse.moveTo(
      tester.getCenter(find.widgetWithText(StudysetCard, 'Japanese')),
    );
    await tester.pumpAndSettle();
    expect(toStudyShown(tester), isTrue);

    await mouse.moveTo(tester.getCenter(chip));
    await tester.pumpAndSettle();
    await tester.tap(chip);
    await tester.pumpAndSettle();
    expect(find.widgetWithText(StudysetCard, 'Latin'), findsOneWidget);
    await mouse.moveTo(
      tester.getCenter(find.widgetWithText(StudysetCard, 'Japanese')),
    );
    await tester.pumpAndSettle();
    expect(toStudyShown(tester), isFalse);
  });

  testWidgets('a search opens the archive, which a tap folds for the rest '
      'of the search', (tester) async {
    stored(
      'kanji',
      'Kanji',
      secondaryTitle: 'Japanese',
      archivedAt: DateTime.utc(2026, 10),
    );
    await showLibrary(tester);

    await tester.tap(find.byTooltip('Search'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'kan');
    await tester.pumpAndSettle();
    expect(find.text('Kanji'), findsOneWidget);

    await tester.tap(find.text('Archived'));
    await tester.pumpAndSettle();
    expect(find.text('Kanji'), findsNothing);

    await tester.enterText(find.byType(TextField), 'kanj');
    await tester.pumpAndSettle();
    expect(find.text('Kanji'), findsNothing, reason: 'still folded');

    await tester.tap(find.text('Archived'));
    await tester.pumpAndSettle();
    expect(find.text('Kanji'), findsOneWidget);
  });

  testWidgets('a search lists titles starting with what is typed first, then '
      'those holding it as a word, then secondary titles, whatever was changed '
      'last', (tester) async {
    stored(
      'tooling',
      'Rust',
      secondaryTitle: 'Python tooling, from the docs',
      updatedAt: DateTime.utc(2026, 11, 9),
    );
    stored(
      'learning',
      'Learning Python',
      updatedAt: DateTime.utc(2026, 11, 8),
    );
    stored('python', 'Python', updatedAt: DateTime.utc(2026, 1, 2));
    await showLibrary(tester);

    await tester.tap(find.byTooltip('Search'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'python');
    await tester.pumpAndSettle();

    // In reading order: row by row, each from the start.
    final places = [
      for (final title in ['Python', 'Learning Python', 'Rust'])
        tester.getTopLeft(find.text(title)),
    ];
    for (final (before, after) in [
      (places[0], places[1]),
      (places[1], places[2]),
    ]) {
      expect(
        before.dy < after.dy || (before.dy == after.dy && before.dx < after.dx),
        isTrue,
      );
    }
  });

  testWidgets('says when no studyset matches the search', (tester) async {
    stored('japanese', 'Japanese');
    await showLibrary(tester);

    await tester.tap(find.byTooltip('Search'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'swahili');
    await tester.pumpAndSettle();

    expect(find.text('No studysets match your search'), findsOneWidget);
  });

  testWidgets("the options are every studyset's, as its screen has them, "
      'in this order', (tester) async {
    stored('japanese', 'Japanese');
    await showLibrary(tester);

    await tester.tap(onCard('Japanese', find.byTooltip('Options')));
    await tester.pumpAndSettle();

    final tops = [
      for (final label in [
        'Edit',
        'Move to…',
        'Study options',
        'Import content',
        'Export content',
        'Reset progress',
        'Archive',
        'Delete',
        'More info',
      ])
        tester.getTopLeft(find.text(label)).dy,
    ];
    expect(tops, [...tops]..sort());
  });

  testWidgets('Edit makes a top-level studyset private once agreed, as its '
      "options no longer do (the developer's review of 3 Nov 2026)", (
    tester,
  ) async {
    stored('japanese', 'Japanese');
    gateway.canMakePrivate = true;
    await showLibrary(tester);
    await tester.tap(onCard('Japanese', find.byTooltip('Options')));
    await tester.pumpAndSettle();
    expect(find.text('Make private'), findsNothing);
    await tester.tap(find.text('Edit'));
    await tester.pumpAndSettle();

    final private = find.widgetWithText(SwitchListTile, 'Private');
    await tester.scrollUntilVisible(
      private,
      200,
      scrollable: find.byType(Scrollable).last,
    );
    expect(tester.widget<SwitchListTile>(private).value, isFalse);
    await tester.tap(private);
    await tester.pumpAndSettle();
    expect(find.text('Make “Japanese” private?'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Make private'));
    await tester.pumpAndSettle();
    expect(gateway.privacyChanges, [('japanese', true)]);
    expect(tester.widget<SwitchListTile>(private).value, isTrue);

    // Made readable again while that takes a while: the switch follows at
    // once, says what goes on, and takes no other change meanwhile.
    final hold = gateway.holdPrivacy = Completer<void>();
    await tester.tap(private);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Make non-private'));
    await tester.pump();
    await tester.pump();
    expect(tester.widget<SwitchListTile>(private).value, isFalse);
    expect(tester.widget<SwitchListTile>(private).onChanged, isNull);
    expect(
      find.textContaining('Making everything in it readable'),
      findsOneWidget,
    );
    hold.complete();
    gateway.holdPrivacy = null;
    await tester.pumpAndSettle();
    expect(gateway.privacyChanges, [('japanese', true), ('japanese', false)]);
    expect(
      find.textContaining('Making everything in it readable'),
      findsNothing,
    );
    expect(tester.widget<SwitchListTile>(private).value, isFalse);

    await tester.tap(private);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Make private'));
    await tester.pumpAndSettle();
    expect(tester.widget<SwitchListTile>(private).value, isTrue);

    await tester.tap(private);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(gateway.privacyChanges, [
      ('japanese', true),
      ('japanese', false),
      ('japanese', true),
    ], reason: 'cancelled');
    expect(tester.widget<SwitchListTile>(private).value, isTrue);
  });

  testWidgets('moves a studyset into another from its options', (
    tester,
  ) async {
    stored('japanese', 'Japanese');
    stored('languages', 'Languages');
    await showLibrary(tester);

    await choose(tester, 'Japanese', 'Move to…');
    await tester.tap(
      find.descendant(
        of: find.byType(SheetScaffold),
        matching: find.text('Languages'),
      ),
    );
    await tester.pump();
    await tester.tap(find.text('Move'));
    await tester.pumpAndSettle();

    expect(gateway.moves.single.$1, 'japanese');
    expect(gateway.moves.single.$2, 'languages');
  });

  testWidgets('Import content opens the studyset, asking there what to '
      'import: from Anki, say', (tester) async {
    stored('japanese', 'Japanese');
    await showLibrary(tester);

    await choose(tester, 'Japanese', 'Import content');
    await tester.pumpAndSettle();
    expect(
      find.descendant(of: find.byType(AppBar), matching: find.text('Japanese')),
      findsOneWidget,
    );
    await tester.tap(find.text('Anki deck'));
    await tester.pump();
    await tester.pump();

    expect(files.asked, [
      ['apkg', 'colpkg'],
    ]);
  });

  group('study options', () {
    /// The study options the studyset [id] was last written with.
    StudysetStudyOptions? written(String id) => decodeStudysetPayload(
      gateway.writes.lastWhere((write) => write.$1 == id).$2,
    ).studyOptions;

    testWidgets('start as the defaults, and are kept with the studyset once '
        'saved', (tester) async {
      stored('japanese', 'Japanese');
      await showLibrary(tester);

      await choose(tester, 'Japanese', 'Study options');
      expect(
        find.text('20 / day', findRichText: true),
        findsOneWidget,
        reason: 'new cards a day',
      );
      expect(find.text('Unlimited'), findsOneWidget, reason: 'reviews a day');
      expect(find.text('Reset to defaults'), findsNothing);

      await tester.tap(find.byTooltip('Decrease').first);
      await tester.pump();
      await tester.tap(find.text('Limit reviews per day'));
      await tester.pump();
      await tester.tap(find.byTooltip('Increase').last);
      await tester.pump();
      await tester.tap(find.text('Mixed'));
      await tester.pump();
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      expect(
        written('japanese'),
        const StudysetStudyOptions(
          newPerDay: 15,
          reviewsPerDay: 225,
          order: NewCardOrder.mixed,
        ),
      );
    });

    testWidgets('a limit steps to the next multiple of its step, takes any '
        'number typed, and is switched off for none, coming back as it '
        'was', (tester) async {
      stored('japanese', 'Japanese');
      await showLibrary(tester);
      await choose(tester, 'Japanese', 'Study options');
      Finder newCards() => find.text('20 / day', findRichText: true);
      expect(newCards(), findsOneWidget);

      await tester.tap(find.byTooltip('Type a number').first);
      await tester.pump();
      await tester.enterText(find.byType(TextField), '12');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pump();
      expect(find.text('12 / day', findRichText: true), findsOneWidget);
      await tester.tap(find.byTooltip('Increase').first);
      await tester.pump();
      expect(find.text('15 / day', findRichText: true), findsOneWidget);

      await tester.tap(find.text('Limit new cards per day'));
      await tester.pump();
      expect(find.text('15 / day', findRichText: true), findsNothing);
      expect(find.text('Unlimited'), findsNWidgets(2));
      await tester.tap(find.text('Limit new cards per day'));
      await tester.pump();
      expect(find.text('15 / day', findRichText: true), findsOneWidget);

      await tester.tap(find.text('Limit new cards per day'));
      await tester.pump();
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(written('japanese')?.newPerDay, StudysetStudyOptions.unlimited);
    });

    testWidgets('with practice inside it, they hold its new scenarios a day '
        '(ADR 0082, D6); without, they say nothing of them', (tester) async {
      stored('japanese', 'Japanese');
      stored('git', 'Git');
      final practice = FakePracticeGateway();
      await tester.runAsync(() async {
        final repository = PracticeRepository(practice);
        final env = await repository.createEnvironment(
          'git',
          const EnvironmentContent(title: 'Git on Ubuntu'),
        );
        await repository.createScenario(
          'git',
          env.id,
          ScenarioContent(
            title: 'Merge',
            task: RichContent.plain('Merge it.'),
            check: 'true',
          ),
        );
        await repository.dispose();
      });
      await showLibrary(tester, practiceGateway: practice);

      await choose(tester, 'Japanese', 'Study options');
      expect(find.text('Limit new practice scenarios per day'), findsNothing);
      await tester.tap(find.byTooltip('Close'));
      await tester.pumpAndSettle();

      await choose(tester, 'Git', 'Study options');
      expect(find.text('Limit new practice scenarios per day'), findsOneWidget);
      expect(find.text('2 / day', findRichText: true), findsOneWidget);
      await tester.tap(find.byTooltip('Increase').last);
      await tester.pump();
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      expect(written('git')?.newScenariosPerDay, 3);
    });

    testWidgets('saved as they came, the defaults stay the defaults', (
      tester,
    ) async {
      stored('japanese', 'Japanese');
      await showLibrary(tester);

      await choose(tester, 'Japanese', 'Study options');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      expect(gateway.writes, isEmpty);
    });

    testWidgets('go back to the defaults with Reset', (tester) async {
      gateway.receiveRemoteChange(
        'japanese',
        encodeStudysetPayload(
          StudysetContent.titled(
            'Japanese',
          ).withStudyOptions(const StudysetStudyOptions(newPerDay: 5)),
        ),
      );
      await showLibrary(tester);

      await choose(tester, 'Japanese', 'Study options');
      expect(find.text('5 / day', findRichText: true), findsOneWidget);
      await tester.tap(find.text('Reset to defaults'));
      await tester.pumpAndSettle();

      expect(gateway.writes, isNotEmpty);
      expect(written('japanese'), isNull);
    });

    testWidgets('stay when the studyset is edited', (tester) async {
      gateway.receiveRemoteChange(
        'japanese',
        encodeStudysetPayload(
          StudysetContent.titled(
            'Japanese',
          ).withStudyOptions(const StudysetStudyOptions(newPerDay: 5)),
        ),
      );
      await showLibrary(tester);

      await choose(tester, 'Japanese', 'Edit');
      await tester.enterText(
        find.widgetWithText(TextField, 'Japanese'),
        'Nihongo',
      );
      await tester.pump();
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      expect(written('japanese'), const StudysetStudyOptions(newPerDay: 5));
    });
  });

  testWidgets('Delete stands out in red among the options', (tester) async {
    stored('japanese', 'Japanese');
    await showLibrary(tester);

    await tester.tap(onCard('Japanese', find.byTooltip('Options')));
    await tester.pumpAndSettle();

    final error = Theme.of(tester.element(find.text('Delete')))
        .colorScheme
        .error;
    expect(tester.widget<Text>(find.text('Delete')).style?.color, error);
    expect(tester.widget<Text>(find.text('Edit')).style?.color, isNot(error));
  });

  Finder onDeletedCard(String title, Finder finder) => find.descendant(
    of: find.widgetWithText(DeletedStudysetCard, title),
    matching: finder,
  );

  /// Opens Recently deleted, folded as the library opens.
  Future<void> openDeleted(WidgetTester tester) async {
    await tester.tap(find.text('Recently deleted'));
    await tester.pumpAndSettle();
  }

  testWidgets('Recently deleted is folded as the library opens, its count '
      "showing, and opens on a tap (the developer's, 2 Dec 2026)", (
    tester,
  ) async {
    gateway.receiveRemoteChange(
      'japanese',
      encodeStudysetPayload(StudysetContent.titled('Japanese')),
      deletedAt: clock.now().toUtc(),
    );
    await showLibrary(tester);
    expect(find.text('Recently deleted'), findsOneWidget);
    expect(find.byType(DeletedStudysetCard), findsNothing);

    await openDeleted(tester);
    expect(find.byType(DeletedStudysetCard), findsOneWidget);
  });

  testWidgets("deleting doesn't ask: the studyset waits in Recently deleted, "
      'saying for how long; Undo brings it back', (tester) async {
    stored('japanese', 'Japanese');
    await showLibrary(tester);

    await choose(tester, 'Japanese', 'Delete');
    expect(find.byType(AlertDialog), findsNothing);
    expect(find.text('Moved to Recently deleted'), findsOneWidget);
    expect(find.widgetWithText(StudysetCard, 'Japanese'), findsNothing);
    expect(find.text('Recently deleted'), findsOneWidget);
    await openDeleted(tester);
    expect(
      onDeletedCard('Japanese', find.text('14 days left')),
      findsOneWidget,
    );

    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(StudysetCard, 'Japanese'), findsOneWidget);
    expect(find.text('Recently deleted'), findsNothing);
    expect(gateway.deleted, isEmpty);
  });

  testWidgets('a deleted studyset is restored from Recently deleted, even '
      'when it was the only one', (tester) async {
    gateway.receiveRemoteChange(
      'japanese',
      encodeStudysetPayload(StudysetContent.titled('Japanese')),
      deletedAt: clock.now().toUtc().subtract(const Duration(days: 10)),
    );
    await showLibrary(tester);
    expect(find.text('No studysets yet'), findsNothing);
    await openDeleted(tester);
    expect(
      onDeletedCard('Japanese', find.text('4 days left')),
      findsOneWidget,
    );

    await tester.tap(onDeletedCard('Japanese', find.text('Restore')));
    await tester.pumpAndSettle();

    expect(find.text('Studyset restored'), findsOneWidget);
    expect(find.widgetWithText(StudysetCard, 'Japanese'), findsOneWidget);
    expect(find.text('Recently deleted'), findsNothing);
  });

  testWidgets('Delete now asks, then deletes the studyset for good with its '
      'cards', (tester) async {
    gateway.receiveRemoteChange(
      'japanese',
      encodeStudysetPayload(StudysetContent.titled('Japanese')),
      deletedAt: clock.now().toUtc(),
    );
    final cards = CardRepository(cardGateway);
    addTearDown(cards.dispose);
    final card = await cards.create(
      'japanese',
      CardContent(front: RichContent.empty(), back: RichContent.empty()),
    );
    await showLibrary(tester);
    await openDeleted(tester);

    Future<void> deleteNow() async {
      await tester.tap(onDeletedCard('Japanese', find.byTooltip('Options')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete now'));
      await tester.pumpAndSettle();
      expect(find.text('Delete for good?'), findsOneWidget);
    }

    await deleteNow();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(gateway.deleted, isEmpty);

    await deleteNow();
    await tester.tap(find.widgetWithText(FilledButton, 'Delete for good'));
    await tester.pumpAndSettle();
    expect(gateway.deleted, ['japanese']);
    expect(cardGateway.deletions, ['blank $card', 'delete $card']);
    expect(find.text('Recently deleted'), findsNothing);
    expect(find.text('No studysets yet'), findsOneWidget);
  });

  testWidgets('Delete now takes the studyset off Recently deleted at once; '
      'where deleting it fails, it comes back and a snack bar says so', (
    tester,
  ) async {
    gateway.receiveRemoteChange(
      'japanese',
      encodeStudysetPayload(StudysetContent.titled('Japanese')),
      deletedAt: clock.now().toUtc(),
    );
    final cards = CardRepository(cardGateway);
    addTearDown(cards.dispose);
    await cards.create(
      'japanese',
      CardContent(front: RichContent.empty(), back: RichContent.empty()),
    );
    await showLibrary(tester);
    await openDeleted(tester);
    final hold = cardGateway.holdDeletes = Completer<void>();
    cardGateway.failDeletes = Exception('The disk is full');

    await tester.tap(onDeletedCard('Japanese', find.byTooltip('Options')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete now'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Delete for good'));
    await tester.pumpAndSettle();
    expect(find.text('Recently deleted'), findsNothing, reason: 'at once');

    hold.complete();
    await tester.pumpAndSettle();
    expect(find.text('Recently deleted'), findsOneWidget);
    expect(
      find.text(
        "“Japanese” couldn't be deleted. It's back in Recently deleted.",
      ),
      findsOneWidget,
    );
    expect(gateway.deleted, isEmpty);
  });

  testWidgets('a card invites studying its due cards, and counts anew after '
      'studying', (tester) async {
    stored('japanese', 'Japanese');
    final cards = CardRepository(cardGateway);
    addTearDown(cards.dispose);
    await cards.create(
      'japanese',
      CardContent(front: RichContent.empty(), back: RichContent.empty()),
    );
    await showLibrary(tester);
    expect(find.text('1 flashcard'), findsOneWidget);
    expect(onCard('Japanese', find.text('1')), findsOneWidget);

    await tester.tap(find.byTooltip('Study'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Show answer'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Perfect'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();

    expect(find.byTooltip('Add content'), findsOneWidget);
    expect(onCard('Japanese', find.text('1')), findsNothing);
  });

  testWidgets("a notch of the mouse's wheel glides through the library "
      "rather than jumping (the developer's decision of 17 Nov 2026)", (
    tester,
  ) async {
    for (var i = 0; i < 30; i++) {
      stored('s$i', 'Studyset $i');
    }
    await showLibrary(tester, width: 500);
    final grid = find.byWidgetPredicate(
      (widget) =>
          widget is CustomScrollView &&
          widget.controller is SmoothWheelScrollController,
    );
    expect(grid, findsOneWidget);
    final controller = tester.widget<CustomScrollView>(grid).controller!;

    final pointer = TestPointer(1, PointerDeviceKind.mouse);
    await tester.sendEventToBinding(pointer.hover(const Offset(250, 800)));
    await tester.sendEventToBinding(pointer.scroll(const Offset(0, 200)));
    await tester.pump();
    expect(controller.offset, lessThan(200));
    await tester.pumpAndSettle();
    expect(controller.offset, 200);
  });

  testWidgets('the create button floats in compact windows and sits in the '
      'app bar from medium on', (tester) async {
    await showLibrary(tester, width: 599);
    expect(find.byType(FloatingActionButton), findsOneWidget);
    expect(find.widgetWithText(FilledButton, 'Create'), findsNothing);

    await showLibrary(tester, width: 600);
    expect(find.byType(FloatingActionButton), findsNothing);
    expect(find.widgetWithText(FilledButton, 'Create'), findsOneWidget);
  });

  group('Who made a studyset, and whether it is public', () {
    Publication publication({bool withdrawn = false}) => Publication(
      publicId: 'p',
      slug: 'japanese',
      location: 'halkyon.eu/@ada/japanese',
      withdrawn: withdrawn,
    );

    testWidgets("the person's own says By you, a copy its author's handle", (
      tester,
    ) async {
      stored('japanese', 'Japanese');
      stored('kanji', 'Kanji', publishedAt: 'halkyon.eu/@alice/kanji');

      await showLibrary(tester);

      expect(onCard('Japanese', find.text('By you')), findsOneWidget);
      // A copy among them, in the one list (17 Nov 2026).
      expect(onCard('Kanji', find.text('By @alice')), findsOneWidget);
    });

    testWidgets('a lock while private, an open lock while the instance can '
        'read it and it is not published, a globe once out on Explore, as '
        'the instance says', (tester) async {
      stored('japanese', 'Japanese');
      stored('kanji', 'Kanji');
      stored('kana', 'Kana');
      stored('diary', 'Diary', private: true);
      final store = MemoryPublishedStore();

      await showLibrary(
        tester,
        publishing: FakePublishGateway(
          publications: {
            'japanese': publication(),
            'kana': publication(withdrawn: true),
          },
        ),
        publishedStore: store,
      );

      expect(
        onCard('Japanese', find.byIcon(LucideIcons.globe)),
        findsOneWidget,
      );
      expect(onCard('Japanese', find.byTooltip('Public')), findsOneWidget);
      expect(
        onCard('Kanji', find.byIcon(LucideIcons.lockOpen)),
        findsOneWidget,
      );
      expect(
        onCard('Kanji', find.byTooltip('Not private, not published')),
        findsOneWidget,
      );
      expect(
        onCard('Kana', find.byTooltip('Not private, not published')),
        findsOneWidget,
      );
      expect(onCard('Diary', find.byIcon(LucideIcons.lock)), findsOneWidget);
      expect(onCard('Diary', find.byTooltip('Private')), findsOneWidget);
      // Remembered for when the instance can't be reached.
      expect(store.kept, {'japanese'});
    });

    testWidgets('while the instance is out of reach, as the device last '
        'knew', (tester) async {
      stored('japanese', 'Japanese');
      stored('kanji', 'Kanji');

      await showLibrary(
        tester,
        publishing: FakePublishGateway()..fail = Exception('Offline'),
        publishedStore: MemoryPublishedStore({'japanese'}),
      );

      expect(onCard('Japanese', find.byTooltip('Public')), findsOneWidget);
      expect(
        onCard('Kanji', find.byTooltip('Not private, not published')),
        findsOneWidget,
      );
    });

    testWidgets('the open lock says the instance can read it, and leads to '
        'the Publish sheet or makes it private', (tester) async {
      stored('japanese', 'Japanese');
      gateway.canMakePrivate = true;
      await showLibrary(tester);

      await tester.tap(
        onCard('Japanese', find.byTooltip('Not private, not published')),
      );
      await tester.pumpAndSettle();
      await openCommunity(tester);
      expect(find.text("“Japanese” isn't private"), findsOneWidget);
      await tester.tap(find.text('Publish…'));
      await tester.pumpAndSettle();
      expect(
        find.text('Not published · only you see it in Halkyon'),
        findsOneWidget,
      );
      await tester.tapAt(Offset.zero);
      await tester.pumpAndSettle();

      await tester.tap(
        onCard('Japanese', find.byTooltip('Not private, not published')),
      );
      await tester.pumpAndSettle();
      await openCommunity(tester);
      // Made private in Edit alone (the developer's review of 3 Nov 2026).
      expect(find.text('Make private'), findsNothing);
      expect(gateway.privacyChanges, isEmpty);
    });

    testWidgets('the lock says it is private and offers neither publishing '
        'nor making it non-private, which Edit does', (tester) async {
      stored('diary', 'Diary', private: true);
      await showLibrary(tester);

      await tester.tap(onCard('Diary', find.byTooltip('Private')));
      await tester.pumpAndSettle();
      await openCommunity(tester);
      expect(find.text('“Diary” is private'), findsOneWidget);
      expect(find.text('Publish…'), findsNothing);
      expect(find.text('Make non-private'), findsNothing);
      expect(gateway.privacyChanges, isEmpty);
    });

    testWidgets('the globe opens the Publish sheet', (tester) async {
      stored('japanese', 'Japanese');
      await showLibrary(
        tester,
        publishing: FakePublishGateway(
          publications: {'japanese': publication()},
        ),
        publishedStore: MemoryPublishedStore({'japanese'}),
      );

      await tester.tap(onCard('Japanese', find.byTooltip('Public')));
      await tester.pumpAndSettle();
      await openCommunity(tester);

      expect(find.text('Publish'), findsOneWidget);
      expect(find.textContaining('halkyon.eu/@ada'), findsWidgets);
    });
  });
}

/// Taps the Share sheet's Community row (Halkyon's ADR 0044, D29), which
/// explains and changes what the instance sees of the studyset.
Future<void> openCommunity(WidgetTester tester) async {
  await tester.tap(find.widgetWithIcon(ListTile, LucideIcons.chevronRight));
  await tester.pumpAndSettle();
}

/// The Library's list, not the row of its menus scrolling sideways.
final _libraryList = find
    .byWidgetPredicate(
      (widget) =>
          widget is Scrollable &&
          axisDirectionToAxis(widget.axisDirection) == Axis.vertical,
    )
    .last;

/// The person's shared spaces as the instance lists them; none reached for
/// null.
class _Spaces(final List<SpaceInfo>? _spaces)
    extends Fake
    implements SharedSpaceGateway {
  @override
  Future<List<SpaceInfo>> mine() async =>
      _spaces ?? (throw const SocketException('out of reach'));
}
