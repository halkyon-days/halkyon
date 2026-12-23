import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_halkyon_flutter/src/core/theme/halkyon_theme.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/model/rating.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/widget/card_stack.dart';
import 'package:material_ui/material_ui.dart';

// The developer's list of 17 Dec 2026: the card studied lies on a stack of
// those to come, and a card rated flies off it.
void main() {
  /// The card [front], 400 wide and 600 high, as the session shows it,
  /// [behind] cards to come; [leftWith] how the card before was rated.
  Future<void> show(
    WidgetTester tester,
    String front, {
    int behind = 0,
    Rating? leftWith,
    bool still = false,
  }) => tester.pumpWidget(
    MaterialApp(
      theme: halkyonTheme(Brightness.light),
      home: MediaQuery(
        data: MediaQueryData(disableAnimations: still),
        child: Center(
          child: SizedBox(
            width: 400,
            height: 600,
            child: CardStack(
              shown: front,
              behind: behind,
              leftWith: (_) => leftWith,
              child: ColoredBox(
                key: ValueKey(front),
                color: Colors.white,
                child: Text(front),
              ),
            ),
          ),
        ),
      ),
    ),
  );

  Finder peeks() => find.byKey(CardStack.peekKey);

  testWidgets('up to two cards to come peek out beneath the card, each a '
      'little narrower and lower', (tester) async {
    await show(tester, 'a', behind: 5);
    expect(peeks(), findsNWidgets(2));
    // Painted the farthest first.
    final [second, first] = [
      for (var i = 0; i < 2; i++) tester.getRect(peeks().at(i)),
    ];
    final card = tester.getRect(find.text('a').hitTestable());
    expect(first.width, lessThan(400));
    expect(second.width, lessThan(first.width));
    expect(first.bottom, greaterThan(card.bottom - 1));
    expect(second.bottom, greaterThan(first.bottom));

    await show(tester, 'a', behind: 1);
    expect(peeks(), findsOneWidget);
    await show(tester, 'a');
    expect(peeks(), findsNothing);
  });

  testWidgets('a card rated Good flies off to the right, tilting, as the '
      'next rises from the stack; one rated Bad to the left', (tester) async {
    await show(tester, 'a', behind: 2);
    await show(tester, 'b', behind: 1, leftWith: Rating.good);
    await tester.pump(const Duration(milliseconds: 120));
    expect(find.text('a'), findsOneWidget);
    expect(tester.getCenter(find.text('a')).dx, greaterThan(400));
    final turned = tester
        .widgetList<Transform>(
          find.ancestor(of: find.text('a'), matching: find.byType(Transform)),
        )
        .any((each) => each.transform.storage[1] != 0);
    expect(turned, isTrue, reason: 'tilted');
    await tester.pumpAndSettle();
    expect(find.text('a'), findsNothing);
    expect(find.text('b'), findsOneWidget);

    await show(tester, 'c', leftWith: Rating.again);
    await tester.pump(const Duration(milliseconds: 120));
    expect(tester.getCenter(find.text('b')).dx, lessThan(150));
    await tester.pumpAndSettle();
    expect(find.text('b'), findsNothing);
  });

  testWidgets('a card that left unrated (buried, taken back) fades', (
    tester,
  ) async {
    await show(tester, 'a', behind: 2);
    final before = tester.getCenter(find.text('a'));
    await show(tester, 'b', behind: 1);
    await tester.pump(const Duration(milliseconds: 120));
    expect(tester.getCenter(find.text('a')), before);
    await tester.pumpAndSettle();
    expect(find.text('a'), findsNothing);
  });

  testWidgets('with reduced motion, the next card shows at once', (
    tester,
  ) async {
    await show(tester, 'a', behind: 2, still: true);
    await show(tester, 'b', behind: 1, leftWith: Rating.good, still: true);
    expect(find.text('a'), findsNothing);
    expect(find.text('b'), findsOneWidget);
    expect(peeks(), findsOneWidget);
  });
}
