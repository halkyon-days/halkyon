import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:material_ui/material_ui.dart';

import '../support/test_app.dart';

void main() {
  const entries = <LiftedMenuEntry<String>>[
    (value: 'edit', icon: Icons.edit, label: 'Edit', destroys: false),
    (value: 'delete', icon: Icons.delete, label: 'Delete', destroys: true),
  ];

  /// A card [width] wide and 100 high at [left] and [top] of a window of
  /// [window], whose long press opens its menu of [entries] and [extra]
  /// more, the value chosen going into [chosen].
  Future<void> show(
    WidgetTester tester,
    double top,
    List<String?> chosen, {
    double left = 40,
    double width = 200,
    Size window = const Size(600, 800),
    int extra = 0,
  }) async {
    tester.view.physicalSize = window;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      testApp(
        Scaffold(
          body: Stack(
            children: [
              Positioned(
                left: left,
                top: top,
                width: width,
                height: 100,
                child: Builder(
                  builder: (context) => GestureDetector(
                    onLongPress: () async => chosen.add(
                      await showLiftedMenu<String>(
                        context: context,
                        lifted: (lifted) => const ColoredBox(
                          color: Colors.amber,
                          child: Text('Card'),
                        ),
                        entries: [
                          ...entries,
                          for (var i = 1; i <= extra; i++)
                            (
                              value: 'option $i',
                              icon: Icons.star,
                              label: 'Option $i',
                              destroys: false,
                            ),
                        ],
                      ),
                    ),
                    child: const ColoredBox(
                      color: Colors.amber,
                      child: Text('Card'),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> open(WidgetTester tester) async {
    await tester.longPress(find.text('Card'));
    await tester.pumpAndSettle();
  }

  testWidgets('opens below what it is for, at its left edge, which stays '
      'lifted over the dimmed screen', (tester) async {
    await show(tester, 40, []);
    await open(tester);

    final menu = tester.getRect(find.byKey(LiftedMenu.menuKey));
    expect(menu.left, 40);
    expect(menu.top, greaterThanOrEqualTo(140));
    expect(menu.top, lessThan(160));
    // the card shows twice: in place, and lifted above the dimming
    expect(find.text('Card'), findsNWidgets(2));
    final lifted = tester.getRect(find.text('Card').last);
    expect(lifted.center, tester.getRect(find.text('Card').first).center);
    expect(find.byType(ModalBarrier), findsWidgets);
  });

  testWidgets('opens above it near the foot of the screen', (tester) async {
    await show(tester, 640, []);
    await open(tester);

    final menu = tester.getRect(find.byKey(LiftedMenu.menuKey));
    expect(menu.left, 40);
    expect(menu.bottom, lessThanOrEqualTo(640));
    expect(menu.bottom, greaterThan(620));
  });

  testWidgets('opens beside it, at its right, where it fits neither below '
      'nor above', (tester) async {
    await show(
      tester,
      150,
      [],
      window: const Size(800, 400),
      extra: 4,
    );
    await open(tester);

    final menu = tester.getRect(find.byKey(LiftedMenu.menuKey));
    const card = Rect.fromLTWH(40, 150, 200, 100);
    expect(menu.left, card.right + LiftedMenu.gap);
    expect(menu.overlaps(card), isFalse);
    expect(menu.top, greaterThanOrEqualTo(LiftedMenu.gap));
    expect(menu.bottom, lessThanOrEqualTo(400 - LiftedMenu.gap));
  });

  testWidgets('opens at its left where the room at its right runs short', (
    tester,
  ) async {
    await show(
      tester,
      150,
      [],
      left: 520,
      window: const Size(800, 400),
      extra: 4,
    );
    await open(tester);

    final menu = tester.getRect(find.byKey(LiftedMenu.menuKey));
    const card = Rect.fromLTWH(520, 150, 200, 100);
    expect(menu.right, card.left - LiftedMenu.gap);
    expect(menu.overlaps(card), isFalse);
  });

  testWidgets('with no room beside it either, takes the larger room above or '
      'below, scrolling there, and never covers it', (tester) async {
    await show(
      tester,
      150,
      [],
      left: 16,
      width: 368,
      window: const Size(400, 500),
      extra: 4,
    );
    await open(tester);

    final menu = tester.getRect(find.byKey(LiftedMenu.menuKey));
    const card = Rect.fromLTWH(16, 150, 368, 100);
    expect(menu.top, card.bottom + LiftedMenu.gap);
    expect(menu.bottom, lessThanOrEqualTo(500 - LiftedMenu.gap));
    expect(menu.overlaps(card), isFalse);
    await tester.scrollUntilVisible(
      find.text('Option 4'),
      50,
      scrollable: find.descendant(
        of: find.byKey(LiftedMenu.menuKey),
        matching: find.byType(Scrollable),
      ),
    );
    await tester.tap(find.text('Option 4'));
    await tester.pumpAndSettle();
    expect(find.byKey(LiftedMenu.menuKey), findsNothing);
  });

  testWidgets('hands back what is chosen, and nothing when closed beside it '
      'or by Escape', (tester) async {
    final chosen = <String?>[];
    await show(tester, 40, chosen);

    await open(tester);
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    await open(tester);
    await tester.tapAt(const Offset(500, 500));
    await tester.pumpAndSettle();
    await open(tester);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();

    expect(chosen, ['delete', null, null]);
    expect(find.text('Edit'), findsNothing);
  });

  testWidgets('what destroys is in the error colour', (tester) async {
    await show(tester, 40, []);
    await open(tester);

    final context = tester.element(find.text('Delete'));
    expect(
      tester.widget<Text>(find.text('Delete')).style?.color,
      Theme.of(context).colorScheme.error,
    );
    expect(
      tester.widget<Text>(find.text('Edit')).style?.color,
      isNot(Theme.of(context).colorScheme.error),
    );
  });
}
