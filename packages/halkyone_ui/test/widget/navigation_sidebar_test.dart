import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../support/open_outline.dart';
import '../support/test_app.dart';

/// The rail opening into a sidebar with labels (decided by the developer,
/// 9 and 10 Nov 2026): phones keep the bar, medium windows a rail alone,
/// and from expanded windows on the rail opens into a sidebar 256 wide,
/// kept open or closed as the app keeps it, its labels coming in one after
/// another, all at once without animations. As Mistral's (the developer's,
/// 16 Nov 2026): the app's icon atop the rail opens it, showing the toggle
/// under a mouse, a tap on touch; Ctrl+B toggles it; it closes from its
/// head; and the rail lists the app's favourites below its tabs.
void main() {
  /// A 1 × 1 PNG, the app's icon in these tests.
  final icon = MemoryImage(
    Uint8List.fromList(const [
      0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0x00, 0x00, 0x00, 0x0D, //
      0x49, 0x48, 0x44, 0x52, 0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01,
      0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4, 0x89, 0x00, 0x00, 0x00,
      0x0B, 0x49, 0x44, 0x41, 0x54, 0x78, 0x9C, 0x63, 0x60, 0x00, 0x02, 0x00,
      0x00, 0x05, 0x00, 0x01, 0x7A, 0x5E, 0xAB, 0x3F, 0x00, 0x00, 0x00, 0x00,
      0x49, 0x45, 0x4E, 0x44, 0xAE, 0x42, 0x60, 0x82,
    ]),
  );

  /// The frame in a window [width] wide, the sidebar [open], its toggles
  /// going into [toggled] (none offered where null), the tabs chosen into
  /// [chosen].
  Future<void> show(
    WidgetTester tester, {
    required double width,
    bool open = false,
    List<bool>? toggled,
    List<int>? chosen,
    Widget? sections,
    List<Widget>? railItems,
    bool still = false,
    bool settle = true,
    Widget child = const Scaffold(body: Text('The tab')),
    Widget? railFoot,
    Widget? sidebarFoot,
    Widget? sidePane,
    double paneWidth = NavigationFrame.sidePaneWidth,
    ValueChanged<double>? onPaneWidthChanged,
  }) async {
    tester.view.physicalSize = Size(width, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final frame = NavigationFrame(
      appName: 'Halkyon Test',
      icon: icon,
      accent: const Color(0xFFEC3E7C),
      selectedIndex: 0,
      onSelected: (index) => chosen?.add(index),
      sidebarOpen: open,
      onSidebarChanged: toggled?.add,
      sidebarSections: sections,
      railItems: railItems ?? const [],
      railFoot: railFoot,
      sidebarFoot: sidebarFoot,
      sidePane: sidePane,
      paneWidth: paneWidth,
      onPaneWidthChanged: onPaneWidthChanged,
      destinations: const [
        (label: 'Home', icon: Icon(Icons.home), selectedIcon: null),
        (label: 'Maps', icon: Icon(Icons.map), selectedIcon: null),
        (label: 'Profile', icon: Icon(Icons.person), selectedIcon: null),
      ],
      child: child,
    );
    await tester.pumpWidget(
      testApp(
        still
            ? Builder(
                builder: (context) => MediaQuery(
                  data: MediaQuery.of(
                    context,
                  ).copyWith(disableAnimations: true),
                  child: frame,
                ),
              )
            : frame,
      ),
    );
    if (settle) {
      await tester.pumpAndSettle();
    } else {
      await tester.pump();
    }
  }

  testWidgets('medium windows keep the rail alone: no toggle, open or not', (
    tester,
  ) async {
    await show(tester, width: 700, open: true, toggled: []);

    expect(find.byType(NavigationRail), findsOneWidget);
    expect(find.byKey(NavigationFrame.sidebarKey), findsNothing);
    expect(find.byTooltip('Open sidebar'), findsNothing);
    expect(find.byTooltip('Close sidebar'), findsNothing);
  });

  testWidgets("medium windows: the app's icon leads to the first tab", (
    tester,
  ) async {
    final chosen = <int>[];
    await show(tester, width: 700, toggled: [], chosen: chosen);

    await tester.tap(find.byTooltip('Home'));
    await tester.pump();
    expect(chosen, [0]);
  });

  testWidgets("from expanded windows on, the app's icon atop the rail opens "
      'the sidebar: tapped, as on touch, and under a mouse showing the '
      "toggle's icon in its place; no toggle at the foot", (tester) async {
    final toggled = <bool>[];
    final chosen = <int>[];
    await show(tester, width: 1000, toggled: toggled, chosen: chosen);

    final toggle = find.byTooltip('Open sidebar');
    expect(toggle, findsOneWidget);
    expect(
      tester.getTopLeft(toggle).dy,
      lessThan(tester.getTopLeft(find.byIcon(Icons.home)).dy),
      reason: 'atop the rail',
    );
    expect(find.byIcon(LucideIcons.panelLeftOpen), findsNothing);
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    addTearDown(mouse.removePointer);
    await mouse.addPointer(location: tester.getCenter(toggle));
    await tester.pumpAndSettle();
    expect(find.byIcon(LucideIcons.panelLeftOpen), findsOneWidget);

    await tester.tap(toggle);
    await tester.pump();
    expect(toggled, [true]);
    expect(chosen, isEmpty);
  });

  testWidgets('Ctrl+B opens and closes it, from expanded windows on', (
    tester,
  ) async {
    final toggled = <bool>[];
    await show(tester, width: 1000, toggled: toggled);
    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyB);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    expect(toggled, [true]);

    await show(tester, width: 1000, open: true, toggled: toggled);
    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyB);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    expect(toggled, [true, false]);

    await show(tester, width: 700, toggled: toggled);
    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyB);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    expect(toggled, [true, false], reason: 'a medium window has none');
  });

  testWidgets('a focused field answering Ctrl+B itself keeps it (a rich '
      "text's bold); one leaving it unanswered lets it toggle", (tester) async {
    final toggled = <bool>[];
    final bolded = <bool>[];
    await show(
      tester,
      width: 1000,
      toggled: toggled,
      child: Scaffold(
        body: Column(
          children: [
            Focus(
              autofocus: true,
              onKeyEvent: (_, event) {
                if (event is KeyDownEvent &&
                    event.logicalKey == LogicalKeyboardKey.keyB) {
                  bolded.add(true);
                  return KeyEventResult.handled;
                }
                return KeyEventResult.ignored;
              },
              child: const Text('Editor'),
            ),
            const TextField(key: Key('plain')),
          ],
        ),
      ),
    );
    Future<void> ctrlB() async {
      await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.keyB);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    }

    await ctrlB();
    expect(bolded, [true]);
    expect(toggled, isEmpty);

    await tester.tap(find.byKey(const Key('plain')));
    await tester.pump();
    await ctrlB();
    expect(toggled, [true]);
  });

  testWidgets("the rail lists the app's items (its favourites) below its "
      'tabs, about 24 apart, each 36 high, in medium windows too', (
    tester,
  ) async {
    final tapped = <String>[];
    final items = [
      for (final name in ['Japanese', 'Kanji'])
        RailItem(
          label: name,
          icon: const Icon(Icons.favorite),
          onTap: () => tapped.add(name),
        ),
    ];
    for (final width in [700.0, 1000.0]) {
      await show(tester, width: width, toggled: [], railItems: items);

      final first = tester.getRect(find.byType(RailItem).first);
      expect(first.height, 36);
      expect(
        first.top - tester.getBottomLeft(find.text('Profile')).dy,
        closeTo(24, 1),
      );
      await tester.tap(find.byTooltip('Kanji'));
      await tester.pump();
    }
    expect(tapped, ['Kanji', 'Kanji']);
  });

  testWidgets("a rail item's menu opens on a right click or a long press "
      "(the developer's, 19 Dec 2026)", (tester) async {
    var menus = 0;
    await show(
      tester,
      width: 700,
      toggled: [],
      railItems: [
        RailItem(
          label: 'Japanese',
          icon: const Icon(Icons.favorite),
          onTap: () {},
          onMenu: () => menus++,
        ),
      ],
    );

    await tester.tap(find.byTooltip('Japanese'), buttons: kSecondaryButton);
    await tester.longPress(find.byTooltip('Japanese'));
    await tester.pump();
    expect(menus, 2);
  });

  testWidgets("from expanded windows on, the app's button stands at the "
      "rail's foot, closed or open, and its pane 400 wide at the window's "
      "end, the screen narrowing beside it (the developer's, 16 Nov 2026)", (
    tester,
  ) async {
    const foot = Icon(Icons.auto_awesome, key: Key('foot'));
    const pane = Text('The pane', key: Key('pane'));
    for (final open in [false, true]) {
      await show(
        tester,
        width: 1200,
        open: open,
        toggled: [],
        railFoot: foot,
        sidePane: pane,
      );
      expect(
        tester.getBottomLeft(find.byKey(const Key('foot'))).dy,
        greaterThan(700),
        reason: 'at the foot',
      );
      expect(
        tester.getTopLeft(find.byKey(const Key('foot'))).dx,
        lessThan(open ? NavigationFrame.sidebarWidth : 80),
      );
    }
    final pane400 = find.ancestor(
      of: find.byKey(const Key('pane')),
      matching: find.byKey(NavigationFrame.sidePaneKey),
    );
    expect(tester.getSize(pane400).width, NavigationFrame.sidePaneWidth);
    expect(tester.getTopRight(pane400).dx, closeTo(1200 - 12, 1));
    expect(
      tester.getTopRight(find.text('The tab')).dx,
      lessThan(tester.getTopLeft(pane400).dx),
    );
  });

  testWidgets('medium windows show neither the pane nor the button at the '
      "rail's foot", (tester) async {
    await show(
      tester,
      width: 700,
      toggled: [],
      railFoot: const Icon(Icons.auto_awesome, key: Key('foot')),
      sidePane: const Text('The pane'),
    );

    expect(find.byKey(const Key('foot')), findsNothing);
    expect(find.text('The pane'), findsNothing);
  });

  testWidgets('an app that keeps no choice offers no toggle: its icon leads '
      'to the first tab', (tester) async {
    await show(tester, width: 1000);

    expect(find.byTooltip('Open sidebar'), findsNothing);
    expect(find.byTooltip('Home'), findsOneWidget);
  });

  testWidgets('open, a sidebar 256 wide: the app named beside its icon, '
      'each tab its label beside its icon, what the app lists below them, '
      'and a toggle closing it at the end of its head', (tester) async {
    final toggled = <bool>[];
    final chosen = <int>[];
    await show(
      tester,
      width: 1000,
      open: true,
      toggled: toggled,
      chosen: chosen,
      sections: const Text('Favourites'),
    );

    final sidebar = find.byKey(NavigationFrame.sidebarKey);
    expect(tester.getSize(sidebar).width, 256);
    expect(find.byType(NavigationRail), findsNothing);
    expect(find.text('Halkyon Test'), findsOneWidget);
    final mapsIcon = tester.getRect(find.byIcon(Icons.map));
    final mapsLabel = tester.getRect(find.text('Maps'));
    expect(mapsLabel.left, greaterThan(mapsIcon.right));
    expect(mapsLabel.center.dy, closeTo(mapsIcon.center.dy, 1));
    expect(
      find.descendant(of: sidebar, matching: find.text('Favourites')),
      findsOneWidget,
    );

    await tester.tap(find.text('Maps'));
    await tester.pump();
    expect(chosen, [1]);
    final close = find.byTooltip('Close sidebar');
    expect(
      tester.getCenter(close).dy,
      closeTo(tester.getCenter(find.text('Halkyon Test')).dy, 4),
    );
    expect(tester.getRect(close).right, greaterThan(200));
    await tester.tap(close);
    await tester.pump();
    expect(toggled, [false]);
  });

  testWidgets('its icons stand where the rail had them, so opening it moves '
      'nothing under the pointer', (tester) async {
    await show(tester, width: 1000, toggled: []);
    final closed = tester.getCenter(find.byIcon(Icons.map)).dx;

    await show(tester, width: 1000, open: true, toggled: []);

    expect(tester.getCenter(find.byIcon(Icons.map)).dx, closeTo(closed, 1));
  });

  testWidgets('kept open in a medium window, it is the rail there', (
    tester,
  ) async {
    await show(tester, width: 1000, open: true, toggled: []);
    tester.view.physicalSize = const Size(700, 800);
    await tester.pumpAndSettle();

    expect(find.byType(NavigationRail), findsOneWidget);
    expect(find.byKey(NavigationFrame.sidebarKey), findsNothing);
  });

  testWidgets('opening it, the labels come in one after another, top to '
      'bottom', (tester) async {
    await show(tester, width: 1000, toggled: []);
    await show(tester, width: 1000, open: true, toggled: [], settle: false);
    await tester.pump(const Duration(milliseconds: 100));

    double opacityOf(String label) => tester
        .widget<FadeTransition>(
          find
              .ancestor(
                of: find.text(label),
                matching: find.byType(FadeTransition),
              )
              .first,
        )
        .opacity
        .value;
    expect(opacityOf('Home'), greaterThan(opacityOf('Profile')));
    await tester.pumpAndSettle();
    expect(opacityOf('Profile'), 1);
  });

  testWidgets('without animations, it opens whole at once', (tester) async {
    await show(tester, width: 1000, toggled: [], still: true);
    await show(
      tester,
      width: 1000,
      open: true,
      toggled: [],
      still: true,
      settle: false,
    );

    expect(tester.getSize(find.byKey(NavigationFrame.sidebarKey)).width, 256);
    expect(
      tester
          .widget<FadeTransition>(
            find
                .ancestor(
                  of: find.text('Profile'),
                  matching: find.byType(FadeTransition),
                )
                .first,
          )
          .opacity
          .value,
      1,
    );
  });

  testWidgets('its toggle speaks German too', (tester) async {
    tester.view.physicalSize = const Size(1000, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      testApp(
        NavigationFrame(
          appName: 'Halkyon Test',
          icon: icon,
          accent: const Color(0xFFEC3E7C),
          selectedIndex: 0,
          onSelected: (_) {},
          onSidebarChanged: (_) {},
          destinations: const [
            (label: 'Start', icon: Icon(Icons.home), selectedIcon: null),
          ],
          child: const Scaffold(body: Text('The tab')),
        ),
        locale: const Locale('de'),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byTooltip('Seitenleiste öffnen'), findsOneWidget);
  });

  group("the developer's of 17 Nov 2026", () {
    /// Many favourites, more than the window holds.
    List<Widget> many(List<String> tapped) => [
      for (var i = 0; i < 30; i++)
        RailItem(
          label: 'Set $i',
          icon: const Icon(Icons.favorite),
          onTap: () => tapped.add('Set $i'),
        ),
    ];

    testWidgets('on the closed rail only the favourites scroll: the head, '
        'the tabs and the foot stay', (tester) async {
      await show(
        tester,
        width: 1000,
        toggled: [],
        railItems: many([]),
        railFoot: const Icon(Icons.auto_awesome, key: Key('foot')),
      );
      Offset at(Finder finder) => tester.getTopLeft(finder);
      final icon = at(find.byTooltip('Open sidebar'));
      final profile = at(find.text('Profile'));
      final foot = at(find.byKey(const Key('foot')));
      final first = at(find.byTooltip('Set 0'));

      await tester.drag(find.byTooltip('Set 3'), const Offset(0, -200));
      await tester.pumpAndSettle();

      expect(at(find.byTooltip('Open sidebar')), icon);
      expect(at(find.text('Profile')), profile);
      expect(at(find.byKey(const Key('foot'))), foot);
      expect(at(find.byTooltip('Set 0')).dy, lessThan(first.dy - 100));

      await tester.fling(
        find.byTooltip('Set 12'),
        const Offset(0, -3000),
        3000,
      );
      await tester.pumpAndSettle();
      expect(
        tester.getBottomLeft(find.byTooltip('Set 29')).dy,
        lessThanOrEqualTo(foot.dy),
        reason: 'the last one above the foot',
      );
    });

    testWidgets('in the open sidebar only what the app lists scrolls', (
      tester,
    ) async {
      await show(
        tester,
        width: 1000,
        open: true,
        toggled: [],
        sections: Column(
          children: [for (var i = 0; i < 40; i++) Text('Row $i')],
        ),
        railFoot: const Icon(Icons.auto_awesome, key: Key('foot')),
      );
      Offset at(Finder finder) => tester.getTopLeft(finder);
      final name = at(find.text('Halkyon Test'));
      final profile = at(find.text('Profile'));
      final foot = at(find.byKey(const Key('foot')));
      final first = at(find.text('Row 0'));

      await tester.drag(find.text('Row 3'), const Offset(0, -300));
      await tester.pumpAndSettle();

      expect(at(find.text('Halkyon Test')), name);
      expect(at(find.text('Profile')), profile);
      expect(at(find.byKey(const Key('foot'))), foot);
      expect(at(find.text('Row 0')).dy, lessThan(first.dy - 200));
    });

    testWidgets('a window too short for the tabs still scrolls them', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(700, 250);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        testApp(
          NavigationFrame(
            appName: 'Halkyon Test',
            icon: icon,
            accent: const Color(0xFFEC3E7C),
            selectedIndex: 0,
            onSelected: (_) {},
            railItems: many([]),
            destinations: const [
              (label: 'Home', icon: Icon(Icons.home), selectedIcon: null),
              (label: 'Maps', icon: Icon(Icons.map), selectedIcon: null),
              (label: 'Profile', icon: Icon(Icons.person), selectedIcon: null),
            ],
            child: const Scaffold(body: Text('The tab')),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      await tester.dragUntilVisible(
        find.text('Profile'),
        find.text('Maps'),
        const Offset(0, -50),
      );
    });

    testWidgets('the favourite open is highlighted on the rail by a subtle '
        'grey outline, no fill, read out as selected (the '
        "developer's, 17 Nov 2026)", (tester) async {
      await show(
        tester,
        width: 1000,
        toggled: [],
        railItems: [
          RailItem(
            label: 'Japanese',
            icon: const Icon(Icons.favorite),
            onTap: () {},
            selected: true,
          ),
          RailItem(label: 'Kanji', icon: const Icon(Icons.star), onTap: () {}),
        ],
      );
      final scheme = Theme.of(
        tester.element(find.byType(RailItem).first),
      ).colorScheme;
      final items = find.byType(RailItem);
      expect(outlineOf(tester, items.at(0)), scheme.outlineVariant);
      expect(outlineOf(tester, items.at(1)), isNull);
      for (final index in [0, 1]) {
        expect(
          fillsOf(tester, items.at(index)),
          everyElement(Colors.transparent),
        );
      }
      // The icon keeps its colour, open or not.
      expect(
        IconTheme.of(tester.element(find.byIcon(Icons.favorite))).color,
        IconTheme.of(tester.element(find.byIcon(Icons.star))).color,
      );
      expect(
        tester.getSemantics(
          find.descendant(of: items.first, matching: find.byType(InkWell)),
        ),
        isSemantics(isSelected: true, isButton: true),
      );
    });

    testWidgets("the open sidebar's item open shows the rail's outline", (
      tester,
    ) async {
      await show(
        tester,
        width: 1000,
        open: true,
        toggled: [],
        sections: Column(
          children: [
            SidebarItem(
              icon: const Icon(Icons.favorite),
              title: const Text('Japanese'),
              selected: true,
              onTap: () {},
            ),
            SidebarItem(
              icon: const Icon(Icons.star),
              title: const Text('Kanji'),
              onTap: () {},
            ),
          ],
        ),
      );
      final scheme = Theme.of(tester.element(find.text('Japanese')))
          .colorScheme;
      final items = find.byType(SidebarItem);
      expect(outlineOf(tester, items.at(0)), scheme.outlineVariant);
      expect(outlineOf(tester, items.at(1)), isNull);
    });

    testWidgets('the open sidebar has a foot of its own as wide as it, the '
        "closed rail's where it has none", (tester) async {
      const railFoot = Icon(Icons.auto_awesome, key: Key('railFoot'));
      const sidebarFoot = SizedBox(height: 48, key: Key('sidebarFoot'));
      await show(
        tester,
        width: 1200,
        open: true,
        toggled: [],
        railFoot: railFoot,
        sidebarFoot: sidebarFoot,
      );
      expect(find.byKey(const Key('railFoot')), findsNothing);
      final rect = tester.getRect(find.byKey(const Key('sidebarFoot')));
      expect(rect.left, 12);
      expect(rect.right, NavigationFrame.sidebarWidth - 12);
      expect(rect.bottom, greaterThan(700));

      await show(
        tester,
        width: 1200,
        toggled: [],
        railFoot: railFoot,
        sidebarFoot: sidebarFoot,
      );
      expect(find.byKey(const Key('railFoot')), findsOneWidget);
      expect(find.byKey(const Key('sidebarFoot')), findsNothing);
    });

    testWidgets('the side pane is as wide as the app keeps it', (
      tester,
    ) async {
      await show(
        tester,
        width: 1400,
        toggled: [],
        sidePane: const Text('The pane'),
        paneWidth: 500,
      );
      expect(
        tester.getSize(find.byKey(NavigationFrame.sidePaneKey)).width,
        500,
      );
    });
  });
}
