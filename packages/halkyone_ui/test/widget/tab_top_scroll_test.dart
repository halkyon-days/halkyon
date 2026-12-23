import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:material_ui/material_ui.dart';

import '../support/test_app.dart';

/// Choosing the tab already shown scrolls its screen to the top while it
/// shows its first screen (the developer's, 17 Nov 2026), as every app's
/// tabs in a [TabsStack] get from the [NavigationFrame]; the app is asked
/// only where a deeper screen shows.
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

  /// The frame around two tabs, each a long list, on a phone; the first
  /// tab's first screen showing where [first], the tabs chosen going into
  /// [chosen]; [tabs] in place of the lists where given.
  Future<void> show(
    WidgetTester tester, {
    required bool first,
    List<int>? chosen,
    List<Widget>? tabs,
    bool? asks = true,
  }) async {
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    Widget list(String name) => Scaffold(
      body: ListView(
        key: Key(name),
        children: [
          for (var i = 0; i < 100; i++)
            SizedBox(height: 60, child: Text('$name $i')),
        ],
      ),
    );
    await tester.pumpWidget(
      testApp(
        NavigationFrame(
          appName: 'Halkyon Test',
          icon: icon,
          accent: const Color(0xFFEC3E7C),
          selectedIndex: 0,
          onSelected: (index) => chosen?.add(index),
          showsFirstScreen: asks == null ? null : (index) => first,
          destinations: const [
            (label: 'Home', icon: Icon(Icons.home), selectedIcon: null),
            (label: 'Maps', icon: Icon(Icons.map), selectedIcon: null),
          ],
          child: TabsStack(
            index: 0,
            children: tabs ?? [list('home'), list('maps')],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  double offsetOf(WidgetTester tester, String key) => tester
      .state<ScrollableState>(
        find.descendant(
          of: find.byKey(Key(key)),
          matching: find.byType(Scrollable),
        ),
      )
      .position
      .pixels;

  Future<void> choose(WidgetTester tester, String label) async {
    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text(label),
      ),
    );
  }

  testWidgets('the tab shown chosen again on its first screen scrolls it '
      'to the top, smoothly, without asking the app', (tester) async {
    final chosen = <int>[];
    await show(tester, first: true, chosen: chosen);
    await tester.drag(find.byKey(const Key('home')), const Offset(0, -2000));
    await tester.pumpAndSettle();
    expect(offsetOf(tester, 'home'), greaterThan(1000));

    await choose(tester, 'Home');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 150));
    final midway = offsetOf(tester, 'home');
    expect(midway, greaterThan(0), reason: 'it glides');
    expect(midway, lessThan(1000));
    await tester.pumpAndSettle();

    expect(offsetOf(tester, 'home'), 0);
    expect(chosen, isEmpty);
  });

  testWidgets('a view under TabScrollKept keeps where it is, as a day '
      "scrolled to the time now (Myrmex's Today, 17 Nov 2026)", (
    tester,
  ) async {
    await show(
      tester,
      first: true,
      tabs: [
        Scaffold(
          body: TabScrollKept(
            child: ListView(
              key: const Key('home'),
              children: [
                for (var i = 0; i < 100; i++)
                  SizedBox(height: 60, child: Text('home $i')),
              ],
            ),
          ),
        ),
        const SizedBox(),
      ],
    );
    await tester.drag(find.byKey(const Key('home')), const Offset(0, -2000));
    await tester.pumpAndSettle();
    final before = offsetOf(tester, 'home');

    await choose(tester, 'Home');
    await tester.pumpAndSettle();
    expect(offsetOf(tester, 'home'), before);
  });

  testWidgets('already at the top, nothing moves', (tester) async {
    final chosen = <int>[];
    await show(tester, first: true, chosen: chosen);
    await choose(tester, 'Home');
    await tester.pumpAndSettle();
    expect(offsetOf(tester, 'home'), 0);
    expect(chosen, isEmpty);
  });

  testWidgets('on a deeper screen, the app is asked, to go back to the '
      'first, and nothing scrolls', (tester) async {
    final chosen = <int>[];
    await show(tester, first: false, chosen: chosen);
    await tester.drag(find.byKey(const Key('home')), const Offset(0, -2000));
    await tester.pumpAndSettle();
    final before = offsetOf(tester, 'home');

    await choose(tester, 'Home');
    await tester.pumpAndSettle();
    expect(chosen, [0]);
    expect(offsetOf(tester, 'home'), before);
  });

  testWidgets('an app that says nothing of its screens is asked, as before', (
    tester,
  ) async {
    final chosen = <int>[];
    await show(tester, first: true, chosen: chosen, asks: null);
    await tester.drag(find.byKey(const Key('home')), const Offset(0, -2000));
    await tester.pumpAndSettle();

    await choose(tester, 'Home');
    await tester.pumpAndSettle();
    expect(chosen, [0]);
    expect(offsetOf(tester, 'home'), greaterThan(1000));
  });

  testWidgets("another tab chosen is the app's, and scrolls nothing", (
    tester,
  ) async {
    final chosen = <int>[];
    await show(tester, first: true, chosen: chosen);
    await tester.drag(find.byKey(const Key('home')), const Offset(0, -2000));
    await tester.pumpAndSettle();

    await choose(tester, 'Maps');
    await tester.pumpAndSettle();
    expect(chosen, [1]);
    expect(offsetOf(tester, 'home'), greaterThan(1000));
  });

  testWidgets('a list in tabs of its own, inside a header folding away '
      '(a NestedScrollView): all of it back to the top', (tester) async {
    await show(
      tester,
      first: true,
      tabs: [
        Scaffold(
          body: NestedScrollView(
            key: const Key('outer'),
            headerSliverBuilder: (context, _) => const [
              SliverToBoxAdapter(child: SizedBox(height: 300)),
            ],
            body: ListView(
              key: const Key('inner'),
              children: [
                for (var i = 0; i < 100; i++)
                  SizedBox(height: 60, child: Text('Row $i')),
              ],
            ),
          ),
        ),
        const SizedBox(),
      ],
    );
    await tester.drag(find.byKey(const Key('inner')), const Offset(0, -2000));
    await tester.pumpAndSettle();
    expect(offsetOf(tester, 'inner'), greaterThan(0));

    await choose(tester, 'Home');
    await tester.pumpAndSettle();
    expect(offsetOf(tester, 'inner'), 0);
    expect(find.text('Row 0'), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('Row 0')).dy,
      300,
      reason: 'below its header',
    );
  });

  testWidgets('a screen under TabChosenAgain hears the tab chosen again on '
      'its first screen, scrolled or not, as Explore focuses its search '
      "(the developer's, 2 Dec 2026)", (tester) async {
    var heard = 0;
    await show(
      tester,
      first: true,
      tabs: [
        TabChosenAgain(
          onChosenAgain: () => heard++,
          child: const Scaffold(body: Text('home')),
        ),
        const SizedBox(),
      ],
    );

    await choose(tester, 'Home');
    await tester.pumpAndSettle();
    expect(heard, 1);

    await choose(tester, 'Maps');
    await tester.pumpAndSettle();
    expect(heard, 1, reason: 'another tab is no call');
  });

  testWidgets('on a deeper screen, TabChosenAgain hears nothing', (
    tester,
  ) async {
    var heard = 0;
    await show(
      tester,
      first: false,
      tabs: [
        TabChosenAgain(
          onChosenAgain: () => heard++,
          child: const Scaffold(body: Text('home')),
        ),
        const SizedBox(),
      ],
    );

    await choose(tester, 'Home');
    await tester.pumpAndSettle();
    expect(heard, 0);
  });
}
