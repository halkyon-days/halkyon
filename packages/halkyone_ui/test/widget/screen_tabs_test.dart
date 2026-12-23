import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:material_ui/material_ui.dart';

import '../support/test_app.dart';

/// A screen of tabs whose row folds into the title, as Strava's (the
/// developer's list of 17 Dec 2026, bringing back 31 Oct's): it scrolls
/// away with the content and comes back only at the top, so the content
/// never jumps, as it did while the row slid back in on every turn (9 to
/// 27 Nov 2026).
void main() {
  Widget list(String name) => ListView(
    children: [
      for (var i = 0; i < 40; i++)
        SizedBox(height: 60, child: Text('$name $i')),
    ],
  );

  Future<void> show(WidgetTester tester) async {
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      testApp(
        ScreenTabs(
          title: 'Profile',
          actions: const [Icon(Icons.settings)],
          tabs: [
            ScreenTab(label: 'Progress', body: list('Progress')),
            ScreenTab(label: 'Days', body: list('Day')),
          ],
        ),
      ),
    );
  }

  /// The texts in the app bar.
  Finder inBar(String text) =>
      find.descendant(of: find.byType(AppBar), matching: find.text(text));

  bool tabRowShows(WidgetTester tester) {
    final row = find.byType(TabBar);
    return row.evaluate().isNotEmpty &&
        tester.getRect(row).bottom >
            tester.getRect(find.byType(AppBar)).bottom + 1;
  }

  testWidgets('at the top, the tabs show under the title, which stands '
      'alone', (tester) async {
    await show(tester);

    expect(inBar('Profile'), findsOneWidget);
    expect(tabRowShows(tester), isTrue);
    expect(inBar('Progress'), findsNothing);
    expect(
      tester.getTopLeft(find.text('Progress 0')).dy,
      greaterThanOrEqualTo(tester.getRect(find.byType(TabBar)).bottom),
    );
  });

  testWidgets('scrolled down, the tabs go with the content and the chosen '
      "one's name glides in small under the title", (tester) async {
    await show(tester);
    final title = tester.getRect(inBar('Profile'));

    await tester.drag(find.text('Progress 3'), const Offset(0, -400));
    await tester.pump();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 80));
    final midway = tester.getRect(inBar('Profile')).top;
    expect(midway, lessThan(title.top));
    await tester.pumpAndSettle();

    expect(tabRowShows(tester), isFalse);
    expect(inBar('Progress'), findsOneWidget);
    expect(tester.getRect(inBar('Profile')).top, lessThan(midway));
    expect(
      tester.getRect(inBar('Progress')).top,
      greaterThanOrEqualTo(tester.getRect(inBar('Profile')).bottom),
    );
  });

  testWidgets('scrolled back up short of the top, the tabs stay away and the '
      'content follows the finger alone', (tester) async {
    await show(tester);
    final gesture = await tester.startGesture(const Offset(200, 600));
    for (var i = 0; i < 60; i++) {
      await gesture.moveBy(const Offset(0, -20));
      await tester.pump();
    }
    await tester.pumpAndSettle();
    expect(tabRowShows(tester), isFalse);
    final line = tester.getTopLeft(find.text('Progress 20')).dy;

    for (var i = 0; i < 10; i++) {
      await gesture.moveBy(const Offset(0, 10));
      await tester.pump();
    }
    await gesture.up();
    await tester.pumpAndSettle();

    expect(tabRowShows(tester), isFalse);
    expect(inBar('Progress'), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('Progress 20')).dy - line,
      moreOrLessEquals(100, epsilon: 1),
      reason: 'by as much as the finger went, the row not coming between',
    );
  });

  testWidgets('back at the top, the tabs are back and the title alone', (
    tester,
  ) async {
    await show(tester);
    await tester.drag(find.text('Progress 3'), const Offset(0, -400));
    await tester.pumpAndSettle();

    await tester.drag(find.text('Progress 8'), const Offset(0, 2000));
    await tester.pumpAndSettle();

    expect(tabRowShows(tester), isTrue);
    expect(inBar('Progress'), findsNothing);
  });

  testWidgets('the small name follows the tab swiped to', (tester) async {
    await show(tester);
    await tester.drag(find.text('Progress 3'), const Offset(0, -400));
    await tester.pumpAndSettle();

    await tester.fling(find.text('Progress 8'), const Offset(-300, 0), 1000);
    await tester.pumpAndSettle();

    expect(find.text('Day 0'), findsOneWidget);
    expect(inBar('Days'), findsOneWidget);
    expect(inBar('Progress'), findsNothing);
  });

  testWidgets('the small name tapped brings the tabs back', (tester) async {
    await show(tester);
    await tester.drag(find.text('Progress 3'), const Offset(0, -400));
    await tester.pumpAndSettle();

    await tester.tap(inBar('Progress'));
    await tester.pumpAndSettle();

    expect(tabRowShows(tester), isTrue);
    expect(inBar('Progress'), findsNothing);
    expect(find.text('Progress 0'), findsOneWidget);
  });

  testWidgets('a tab tapped shows its content', (tester) async {
    await show(tester);
    await tester.tap(find.widgetWithText(Tab, 'Days'));
    await tester.pumpAndSettle();
    expect(find.text('Day 0'), findsOneWidget);
    expect(find.text('Progress 0'), findsNothing);
  });

  testWidgets('swiping between two tabs whose lists scroll throws nothing', (
    tester,
  ) async {
    await show(tester);
    await tester.drag(find.text('Progress 3'), const Offset(-300, 0));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('Day 0'), findsOneWidget);
  });
}
