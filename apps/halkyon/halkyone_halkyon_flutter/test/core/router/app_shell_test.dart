import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:halkyone_halkyon_core/feature/card/data/card_repository.dart';
import 'package:halkyone_halkyon_core/feature/card/model/card_content.dart';
import 'package:halkyone_halkyon_core/feature/studyset/data/studyset_payload.dart';
import 'package:halkyone_halkyon_core/feature/studyset/model/studyset_content.dart';
import 'package:halkyone_halkyon_core/testing.dart';
import 'package:halkyone_halkyon_flutter/src/core/device_settings/model/device_settings.dart';
import 'package:halkyone_halkyon_flutter/src/core/router/route_paths.dart';
import 'package:halkyone_halkyon_flutter/src/feature/home/widget/activity_heatmap.dart';
import 'package:halkyone_halkyon_flutter/src/feature/home/widget/favourites_card.dart';
import 'package:halkyone_halkyon_flutter/src/feature/home/widget/home_screen.dart';
import 'package:halkyone_halkyon_flutter/src/feature/studyset/widget/library_screen.dart';
import 'package:halkyone_halkyon_flutter/src/feature/studyset/widget/studyset_screen.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/memory_device_settings_store.dart';
import '../../support/pump_app.dart';
import '../../support/test_dependencies.dart';

void main() {
  late FakeStudysetGateway studysets;
  late FakeCardGateway cardGateway;

  setUp(() {
    cardGateway = FakeCardGateway();
    studysets = FakeStudysetGateway()
      ..receiveRemoteChange(
        'japanese',
        encodeStudysetPayload(
          StudysetContent(
            title: 'Japanese',
            description: RichContent.empty(),
          ),
        ),
      );
  });

  /// Shows the app in a window [width] wide.
  Future<void> showApp(WidgetTester tester, {double width = 1200}) async {
    tester.view.physicalSize = Size(width, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await pumpApp(
      tester,
      testDependencies(studysetGateway: studysets, cardGateway: cardGateway),
    );
  }

  /// Opens the studyset Japanese from the library.
  Future<void> openJapanese(WidgetTester tester) async {
    await openTab(tester, 'Library');
    await tester.tap(find.text('Japanese'));
    await tester.pumpAndSettle();
  }

  // The developer's feedback of 18 Dec 2026, as Vaia's.
  for (final width in [400.0, 1200.0]) {
    testWidgets("the Library's book opens as it is chosen and shuts as "
        'another tab is (${width.toInt()} wide)', (tester) async {
      await showApp(tester, width: width);
      Iterable<bool> books() => find
          .byType(OpeningBookIcon)
          .hitTestable()
          .evaluate()
          .map((element) => (element.widget as OpeningBookIcon).open);
      expect(books(), [false]);

      await openTab(tester, 'Library');
      expect(books(), [true]);

      await openTab(tester, 'Home');
      expect(books(), [false]);
    });
  }

  testWidgets('shows a navigation rail from medium windows on', (
    tester,
  ) async {
    await showApp(tester, width: 600);

    expect(find.byType(NavigationRail), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
  });

  testWidgets("from medium windows on, the rail sits on the screen's "
      'colour, and the screen is a panel beside it', (tester) async {
    await showApp(tester);

    final rail = tester.widget<NavigationRail>(find.byType(NavigationRail));
    expect(rail.backgroundColor, Colors.transparent);
    expect(find.byType(VerticalDivider), findsNothing);
    // Right beside the rail, inside the panel's edge.
    expect(
      tester.getTopLeft(find.byType(TopGradient)).dx,
      closeTo(tester.getTopRight(find.byType(NavigationRail)).dx, 1),
    );
    expect(tester.getTopLeft(find.byType(TopGradient)).dy, greaterThan(0));
  });

  testWidgets("the frame takes a coloured studyset's colour, and cobalt "
      'again back on Home', (tester) async {
    studysets.receiveRemoteChange(
      'latin',
      encodeStudysetPayload(
        StudysetContent(
          title: 'Latin',
          description: RichContent.empty(),
          colorName: 'cerise',
        ),
      ),
    );
    await showApp(tester);
    Color tint() => tester
        .widget<ScreenTintScope>(find.byType(ScreenTintScope))
        .notifier!
        .color;
    expect(tint(), Brand.primary);

    await openTab(tester, 'Library');
    await tester.tap(find.text('Latin'));
    await tester.pumpAndSettle();
    expect(tint(), PaletteColor.cerise.background);

    await openTab(tester, 'Home');
    expect(tint(), Brand.primary);
    // The Library opens on the library itself (27 Nov 2026).
    await openTab(tester, 'Library');
    expect(tint(), Brand.primary);
  });

  testWidgets('shows a navigation bar below medium windows', (tester) async {
    await showApp(tester, width: 599);

    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.byType(NavigationRail), findsNothing);
  });

  testWidgets('the navigation bar is flush with the foot, as wide as the '
      'window; above it the screens fade into the background of the one in '
      'view', (tester) async {
    tester.view.padding = const FakeViewPadding(bottom: 24);
    tester.view.viewPadding = const FakeViewPadding(bottom: 24);
    addTearDown(tester.view.resetPadding);
    addTearDown(tester.view.resetViewPadding);
    await showApp(tester, width: 400);
    final bar = find.byType(NavigationBar);
    final fade = find.byKey(FlushNavigationBar.fadeKey);
    Color fadesInto() =>
        ((tester.widget<DecoratedBox>(fade).decoration as BoxDecoration)
                    .gradient!
                as LinearGradient)
            .colors
            .last;
    final scheme = Theme.of(tester.element(bar)).colorScheme;

    expect(
      tester.getRect(bar),
      const Rect.fromLTRB(0, 900 - 24 - 64, 400, 900),
    );
    expect(tester.getRect(fade).bottom, 900 - 24 - 64);
    expect(fadesInto(), scheme.surface);

    await openTab(tester, 'Library');
    expect(fadesInto(), scheme.surfaceContainerLow);
  });

  testWidgets("a snack bar floats above the screen's floating button, "
      'clear of the navigation bar and its fade, 16 in from the sides; from '
      'medium windows on 560 wide, centred', (
    tester,
  ) async {
    tester.view.padding = const FakeViewPadding(bottom: 24);
    tester.view.viewPadding = const FakeViewPadding(bottom: 24);
    addTearDown(tester.view.resetPadding);
    addTearDown(tester.view.resetViewPadding);
    Future<Rect> snackBar() async {
      await openTab(tester, 'Library');
      ScaffoldMessenger.of(
        tester.element(find.byType(LibraryScreen)),
      ).showSnackBar(const SnackBar(content: Text('Archived')));
      await tester.pumpAndSettle();
      return tester.getRect(
        find.descendant(
          of: find.byType(SnackBar),
          matching: find.byType(Material),
        ),
      );
    }

    await showApp(tester, width: 400);
    final narrow = await snackBar();
    final button = tester.getRect(find.byType(FloatingActionButton));
    expect(narrow.left, 16);
    expect(narrow.right, 400 - 16);
    // Above the Library's floating button, which would otherwise cover its
    // action (found 9 Nov 2026), and so above the fade's top, less 8.
    expect(narrow.bottom, lessThanOrEqualTo(button.top));
    expect(
      narrow.bottom,
      lessThan(900 - 24 - 64 - FlushNavigationBar.fadeHeight - 8),
    );

    await showApp(tester);
    final wide = await snackBar();
    expect(wide.width, 560);
    expect(wide.center.dx, 600);
  });

  testWidgets('on a phone, the navigation bar steps aside inside a '
      'studyset and its notes, and comes back in the library; inside, the '
      "screens keep clear of the system's bar", (tester) async {
    tester.view.padding = const FakeViewPadding(bottom: 24);
    tester.view.viewPadding = const FakeViewPadding(bottom: 24);
    addTearDown(tester.view.resetPadding);
    addTearDown(tester.view.resetViewPadding);
    await showApp(tester, width: 400);
    await openJapanese(tester);
    expect(find.byType(NavigationBar), findsNothing);
    expect(
      tester.getBottomLeft(find.byType(StudysetScreen)).dy,
      900 - 24,
    );

    await tester.tap(find.text('Notes'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Add material'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Create a note'));
    await tester.pumpAndSettle();
    expect(find.byType(NavigationBar), findsNothing);

    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byType(NavigationBar), findsOneWidget);
  });

  testWidgets("in medium windows, the rail's logo leads Home, as a "
      "website's does; from expanded on, it opens the sidebar", (
    tester,
  ) async {
    await showApp(tester, width: 700);
    await openJapanese(tester);

    await tester.tap(find.bySemanticsLabel('Halkyon'));
    await tester.pumpAndSettle();

    expect(find.byType(HomeScreen), findsOneWidget);
  });

  testWidgets('from expanded windows on, the rail opens into a sidebar '
      'kept open on this device (decided 10 Nov 2026)', (tester) async {
    final store = MemoryDeviceSettingsStore();
    tester.view.physicalSize = const Size(1200, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await pumpApp(
      tester,
      testDependencies(
        studysetGateway: studysets,
        cardGateway: cardGateway,
        deviceSettingsStore: store,
      ),
    );

    await tester.tap(find.byTooltip('Open sidebar'));
    await tester.pumpAndSettle();

    expect(find.byKey(NavigationFrame.sidebarKey), findsOneWidget);
    expect(store.writes.last.sidebarOpen, isTrue);
    await tester.tap(
      find.descendant(
        of: find.byKey(NavigationFrame.sidebarKey),
        matching: find.text('Library'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(LibraryScreen), findsOneWidget);
  });

  testWidgets('the favourites stand on the rail below the tabs, and in the '
      'open sidebar under their heading, each opening its studyset (the '
      "developer's, 16 Nov 2026)", (tester) async {
    await showApp(tester);
    await openTab(tester, 'Library');
    await tester.longPress(find.text('Japanese'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add to favorites').last);
    await tester.pumpAndSettle();
    await openTab(tester, 'Home');

    final rail = find.byKey(NavigationFrame.railKey);
    final item = find.descendant(of: rail, matching: find.byType(RailItem));
    expect(item, findsOneWidget);
    expect(
      find.descendant(of: rail, matching: find.byTooltip('Japanese')),
      findsOneWidget,
    );
    await tester.tap(item);
    await tester.pumpAndSettle();
    expect(find.byType(StudysetScreen), findsOneWidget);

    await tester.tap(find.byTooltip('Open sidebar'));
    await tester.pumpAndSettle();
    final sidebar = find.byKey(NavigationFrame.sidebarKey);
    // The tests' language is American English.
    expect(
      find.descendant(of: sidebar, matching: find.text('Favorites')),
      findsOneWidget,
    );
    await tester.tap(find.descendant(of: sidebar, matching: find.text('Home')));
    await tester.pumpAndSettle();
    expect(find.byType(StudysetScreen), findsNothing);
    await tester.tap(
      find.descendant(of: sidebar, matching: find.text('Japanese')),
    );
    await tester.pumpAndSettle();
    expect(find.byType(StudysetScreen), findsOneWidget);
  });

  group("the favourite open, and the favourites folding (the developer's, "
      '17 Nov 2026)', () {
    /// Japanese, with its topic Kana, and French, both favourites; the app
    /// shown at [location], the sidebar [open], its settings in [store].
    Future<void> showFavourites(
      WidgetTester tester, {
      required String location,
      bool open = false,
      MemoryDeviceSettingsStore? store,
    }) async {
      final starred = DateTime.utc(2026, 11, 17);
      StudysetContent named(String title) =>
          StudysetContent(title: title, description: RichContent.empty());
      studysets
        ..receiveRemoteChange(
          'japanese',
          encodeStudysetPayload(named('Japanese')),
          starredAt: starred,
        )
        ..receiveRemoteChange(
          'kana',
          encodeStudysetPayload(named('Kana')),
          parentId: 'japanese',
        )
        ..receiveRemoteChange(
          'french',
          encodeStudysetPayload(named('French')),
          starredAt: starred,
          position: 'a1',
        );
      tester.view.physicalSize = const Size(1200, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await pumpApp(
        tester,
        testDependencies(
          studysetGateway: studysets,
          cardGateway: cardGateway,
          deviceSettings: DeviceSettings(sidebarOpen: open),
          deviceSettingsStore: store,
        ),
        location: location,
      );
    }

    /// Whether the rail's item for [title] shows as the one open.
    bool onRail(WidgetTester tester, String title) => tester
        .widget<RailItem>(
          find.byWidgetPredicate(
            (widget) => widget is RailItem && widget.label == title,
          ),
        )
        .selected;

    /// Whether the open sidebar's row for [title] shows as the one open:
    /// halkyone_ui's row outlined, and read out as selected.
    bool inSidebar(WidgetTester tester, String title) {
      final row = find.ancestor(
        of: find.descendant(
          of: find.byKey(NavigationFrame.sidebarKey),
          matching: find.text(title),
        ),
        matching: find.byType(SidebarItem),
      );
      final selected = tester.widget<SidebarItem>(row).selected;
      expect(
        tester.getSemantics(
          find.descendant(of: row, matching: find.byType(InkWell)),
        ),
        isSemantics(isSelected: selected, isButton: true),
      );
      expect(
        tester
            .widget<OpenItemOutline>(
              find.descendant(of: row, matching: find.byType(OpenItemOutline)),
            )
            .open,
        selected,
      );
      return selected;
    }

    testWidgets("a favourite opened from Home's card opens in the Library "
        'tab: going up its path to the Library, Home is Home again (the '
        "developer's, 18 Nov 2026: it was pushed over Home, which then "
        'showed it)', (tester) async {
      await showFavourites(tester, location: RoutePaths.home);
      await tester.tap(
        find.descendant(
          of: find.byType(FavouritesCard),
          matching: find.text('Japanese'),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(StudysetScreen), findsOneWidget);
      expect(onRail(tester, 'Japanese'), isTrue);

      // As the path's step to the Library goes (goUpTo).
      GoRouter.of(
        tester.element(find.byType(StudysetScreen)),
      ).go(RoutePaths.library);
      await tester.pumpAndSettle();
      expect(find.byType(LibraryScreen), findsOneWidget);

      await openTab(tester, 'Home');
      expect(find.byType(HomeScreen), findsOneWidget);
      expect(find.byType(StudysetScreen), findsNothing);
    });

    testWidgets('a favourite shows as open on the rail while its screen '
        'shows, or one of its topics', (tester) async {
      await showFavourites(tester, location: RoutePaths.studyset('japanese'));
      expect(onRail(tester, 'Japanese'), isTrue);
      expect(onRail(tester, 'French'), isFalse);

      await showFavourites(tester, location: RoutePaths.studyset('kana'));
      expect(onRail(tester, 'Japanese'), isTrue, reason: 'Kana is inside');

      await openTab(tester, 'Home');
      expect(onRail(tester, 'Japanese'), isFalse);
      expect(onRail(tester, 'French'), isFalse);
    });

    testWidgets('and in the open sidebar', (tester) async {
      await showFavourites(
        tester,
        location: RoutePaths.studyset('french'),
        open: true,
      );
      expect(inSidebar(tester, 'French'), isTrue);
      expect(inSidebar(tester, 'Japanese'), isFalse);
    });

    testWidgets("and in the open sidebar while one of its topics' screen "
        'shows', (tester) async {
      await showFavourites(
        tester,
        location: RoutePaths.studyset('kana'),
        open: true,
      );
      expect(inSidebar(tester, 'Japanese'), isTrue, reason: 'Kana is inside');
      expect(inSidebar(tester, 'French'), isFalse);
    });

    testWidgets('Favorites folds from its heading, kept on the device; '
        'the closed rail lists them still, as before 19 Dec 2026, with no '
        "toggle of its own (the developer's, 19 Dec 2026)", (tester) async {
      final store = MemoryDeviceSettingsStore(
        const DeviceSettings(sidebarOpen: true),
      );
      await showFavourites(
        tester,
        location: RoutePaths.home,
        open: true,
        store: store,
      );
      final sidebar = find.byKey(NavigationFrame.sidebarKey);

      await tester.tap(
        find.descendant(of: sidebar, matching: find.text('Favorites')),
      );
      await tester.pumpAndSettle();
      expect(
        find.descendant(of: sidebar, matching: find.text('Japanese')),
        findsNothing,
      );
      expect(store.writes.last.foldedSidebarSections, {'favourites'});

      await tester.tap(find.byTooltip('Close sidebar'));
      await tester.pumpAndSettle();
      expect(find.byType(RailItem), findsNWidgets(2));
      expect(find.byTooltip('Hide favorites'), findsNothing);
      expect(find.byTooltip('Show favorites'), findsNothing);

      await tester.tap(find.byTooltip('Open sidebar'));
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(of: sidebar, matching: find.text('Favorites')),
      );
      await tester.pumpAndSettle();
      expect(
        find.descendant(of: sidebar, matching: find.text('Japanese')),
        findsOneWidget,
      );
      expect(store.writes.last.foldedSidebarSections, isEmpty);
    });

    testWidgets('with Favorites on the rail off in Settings, the closed rail '
        "lists none, and the open sidebar still does (the developer's, 19 "
        'Dec 2026)', (tester) async {
      final store = MemoryDeviceSettingsStore();
      await showFavourites(tester, location: RoutePaths.home, store: store);
      tester.view.physicalSize = const Size(700, 900);
      await tester.pumpAndSettle();
      expect(find.byType(RailItem), findsNWidgets(2));

      await tester.tap(find.byTooltip('Settings').first);
      await tester.pumpAndSettle();
      final setting = find.widgetWithText(
        SwitchListTile,
        'Favorites on the rail',
      );
      await tester.ensureVisible(setting);
      await tester.pumpAndSettle();
      await tester.tap(setting);
      await tester.pumpAndSettle();
      expect(store.writes.last.favouritesOnRail, isFalse);

      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.byType(RailItem), findsNothing);
    });
  });

  group("a favourite's row in the open sidebar has a menu, by a right "
      "click or a long press (the developer's, 17 Nov 2026)", () {
    /// Japanese, a favourite, in the open sidebar on Home.
    Future<void> showSidebar(WidgetTester tester) async {
      studysets.receiveRemoteChange(
        'japanese',
        encodeStudysetPayload(StudysetContent.titled('Japanese')),
        starredAt: DateTime.utc(2026, 11, 17),
      );
      tester.view.physicalSize = const Size(1200, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await pumpApp(
        tester,
        testDependencies(
          studysetGateway: studysets,
          cardGateway: cardGateway,
          deviceSettings: const DeviceSettings(sidebarOpen: true),
        ),
      );
    }

    Finder row() => find.descendant(
      of: find.byKey(NavigationFrame.sidebarKey),
      matching: find.text('Japanese'),
    );

    testWidgets('a right click: Remove from favorites takes it out', (
      tester,
    ) async {
      await showSidebar(tester);

      await tester.tap(row(), buttons: kSecondaryButton);
      await tester.pumpAndSettle();
      // Lifted over the dimmed screen, as a Library card's (19 Dec 2026).
      expect(find.byKey(LiftedMenu.menuKey), findsOneWidget);
      expect(find.text('Open'), findsOneWidget);
      await tester.tap(find.text('Remove from favorites'));
      await tester.pumpAndSettle();

      expect(row(), findsNothing);
      expect((await studysets.all()).single.starredAt, isNull);
    });

    testWidgets('a long press: Open opens it', (tester) async {
      await showSidebar(tester);

      await tester.longPress(row());
      await tester.pumpAndSettle();
      expect(find.text('Remove from favorites'), findsOneWidget);
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();

      expect(find.byType(StudysetScreen), findsOneWidget);
      expect((await studysets.all()).single.starredAt, isNotNull);
    });

    testWidgets("and on the closed rail too (the developer's, 19 Dec 2026)", (
      tester,
    ) async {
      await showSidebar(tester);
      await tester.tap(find.byTooltip('Close sidebar'));
      await tester.pumpAndSettle();

      final item = find.descendant(
        of: find.byKey(NavigationFrame.railKey),
        matching: find.byType(RailItem),
      );
      await tester.tap(item, buttons: kSecondaryButton);
      await tester.pumpAndSettle();
      expect(find.byKey(LiftedMenu.menuKey), findsOneWidget);
      await tester.tap(find.text('Remove from favorites'));
      await tester.pumpAndSettle();

      expect(item, findsNothing);
      expect((await studysets.all()).single.starredAt, isNull);
    });
  });

  testWidgets('in wider windows, the rail stays inside a studyset', (
    tester,
  ) async {
    await showApp(tester);
    await openJapanese(tester);

    expect(find.byType(NavigationRail), findsOneWidget);
  });

  testWidgets('on a phone, the tab screens run on beneath the bar and its '
      'fade, and their lists end with room to scroll out from under both', (
    tester,
  ) async {
    for (var i = 0; i < 12; i++) {
      studysets.receiveRemoteChange(
        'extra-$i',
        encodeStudysetPayload(StudysetContent.titled('Extra $i')),
        position: 'b$i',
      );
    }
    tester.view.padding = const FakeViewPadding(bottom: 24);
    tester.view.viewPadding = const FakeViewPadding(bottom: 24);
    addTearDown(tester.view.resetPadding);
    addTearDown(tester.view.resetViewPadding);
    await showApp(tester, width: 400);
    await openTab(tester, 'Library');

    // The fade's top: what ends above it is wholly in view.
    final pill = tester.getRect(find.byKey(FlushNavigationBar.fadeKey));
    expect(tester.getBottomLeft(find.byType(LibraryScreen)).dy, 900);
    // Before scrolling, which slides it away.
    // Over the fade, which the Library paints beneath it, 16 above the bar
    // (the developer's review, 9 Nov 2026).
    expect(
      tester.getRect(find.byTooltip('Create')).bottom,
      tester.getRect(find.byKey(FlushNavigationBar.barKey)).top - 16,
      reason: "the Library's button stands 16 above the bar",
    );
    await tester.fling(
      find.byType(CustomScrollView),
      const Offset(0, -5000),
      3000,
    );
    await tester.pumpAndSettle();
    // The last card: without a time, the studysets sort by id, newest first.
    final last = tester.getRect(find.text('Extra 0'));
    expect(last.bottom, lessThan(pill.top));

    await openTab(tester, 'Home');
    expect(tester.getBottomLeft(find.byType(HomeScreen)).dy, 900);
    await tester.fling(
      find.byType(ListView).first,
      const Offset(0, -5000),
      3000,
    );
    await tester.pumpAndSettle();
    expect(
      tester.getRect(find.byType(ActivityHeatmap)).bottom,
      lessThan(pill.top),
      reason: "Home's last section scrolls out from under the bar",
    );
  });

  testWidgets("the navigation bar is Material 3 Expressive's shorter one, "
      'the tab in view in the colour of the screen in view, legible on the '
      "bar: Home's cobalt", (
    tester,
  ) async {
    await showApp(tester, width: 400);

    expect(tester.getSize(find.byType(NavigationBar)).height, 64);
    final scheme = Theme.of(tester.element(find.byType(NavigationBar)))
        .colorScheme;
    Color? colorOf(String label) {
      final text = find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text(label),
      );
      return tester.widget<Text>(text).style?.color ??
          DefaultTextStyle.of(tester.element(text)).style.color;
    }

    final bar = scheme.surfaceContainer;
    expect(
      colorOf('Home'),
      readableTone(
        Brand.primary,
        brightness: Brightness.light,
        on: [bar, Color.alphaBlend(Brand.primary.withValues(alpha: 0.22), bar)],
      ),
    );
    expect(colorOf('Library'), scheme.onSurfaceVariant);
  });

  testWidgets("a studyset's note takes the whole window over the tabs, in "
      "a frame (the developer's, 19 Dec 2026)", (tester) async {
    tester.view.physicalSize = const Size(1200, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await pumpApp(
      tester,
      testDependencies(studysetGateway: studysets, cardGateway: cardGateway),
      location: RoutePaths.newNote('japanese'),
    );
    // Flushes the editor's timers.
    await tester.pump(const Duration(seconds: 1));

    expect(find.byType(NavigationRail), findsNothing);
    expect(find.byType(FramedScreen), findsOneWidget);
  });

  testWidgets('choosing a tab ticks, lightly', (tester) async {
    await showApp(tester, width: 400);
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

    await openTab(tester, 'Library');
    await openTab(tester, 'Library');

    expect(haptics, [
      'HapticFeedbackType.selectionClick',
      'HapticFeedbackType.selectionClick',
    ]);
  });

  testWidgets('the Library chosen from another tab opens on the library, '
      "not on the studyset left open in it (the developer's, 27 Nov 2026)", (
    tester,
  ) async {
    await showApp(tester);
    await openJapanese(tester);

    await openTab(tester, 'Home');
    expect(find.byType(StudysetScreen), findsNothing);
    await openTab(tester, 'Library');

    expect(find.byType(StudysetScreen), findsNothing);
    expect(find.text('Japanese'), findsOneWidget);
  });

  testWidgets('choosing the open tab again returns to its first screen', (
    tester,
  ) async {
    await showApp(tester);
    await openJapanese(tester);

    await openTab(tester, 'Library');

    expect(find.byType(StudysetScreen), findsNothing);
    expect(find.text('Japanese'), findsOneWidget);
  });

  testWidgets('studying covers the tabs; closing it returns to the studyset', (
    tester,
  ) async {
    final cards = CardRepository(cardGateway);
    addTearDown(cards.dispose);
    await cards.create(
      'japanese',
      CardContent(front: RichContent.empty(), back: RichContent.empty()),
    );
    await showApp(tester);
    await openJapanese(tester);

    await tester.tap(find.text('Learn 1 flashcard'));
    await tester.pumpAndSettle();
    expect(find.text('Show answer'), findsOneWidget);
    expect(find.byType(NavigationRail), findsNothing);

    await tester.tap(find.byTooltip('Close session'));
    await tester.pumpAndSettle();
    // Leaving a round under way asks first.
    await tester.tap(find.text('Leave'));
    await tester.pumpAndSettle();

    expect(find.byType(StudysetScreen), findsOneWidget);
    expect(find.byType(NavigationRail), findsOneWidget);
  });
}
