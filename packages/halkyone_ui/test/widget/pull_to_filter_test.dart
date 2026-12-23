import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:material_ui/material_ui.dart';

import '../support/test_app.dart';

/// A list pulled down from its top narrowing itself, as Molly's chats do
/// (the developer's list of 17 Dec 2026).
void main() {
  Future<List<String>> show(WidgetTester tester, {bool enabled = true}) async {
    final pulls = <String>[];
    await tester.pumpWidget(
      testApp(
        Scaffold(
          body: PullToFilter(
            enabled: enabled,
            onPulled: () => pulls.add('pulled'),
            label: ({required armed}) =>
                armed ? 'Release to show what is due' : 'Pull for what is due',
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              children: [
                for (var i = 0; i < 40; i++)
                  SizedBox(height: 60, child: Text('Row $i')),
              ],
            ),
          ),
        ),
      ),
    );
    return pulls;
  }

  // Android's list moves with the finger, iOS's stretches by itself.
  const platforms = TargetPlatformVariant({
    TargetPlatform.android,
    TargetPlatform.iOS,
  });

  testWidgets('pulled past the threshold and let go, it acts; the strip '
      'says when letting go will', (tester) async {
    final pulls = await show(tester);

    final gesture = await tester.startGesture(
      tester.getCenter(find.text('Row 1')),
    );
    for (var i = 0; i < 4; i++) {
      await gesture.moveBy(const Offset(0, 10));
      await tester.pump();
    }
    expect(find.text('Pull for what is due'), findsOneWidget);
    for (var i = 0; i < 20; i++) {
      await gesture.moveBy(const Offset(0, 20));
      await tester.pump();
    }
    expect(find.text('Release to show what is due'), findsOneWidget);
    await gesture.up();
    await tester.pumpAndSettle();
    expect(pulls, ['pulled']);
    expect(find.text('Release to show what is due'), findsNothing);
    expect(tester.getTopLeft(find.text('Row 0')).dy, 0, reason: 'back');
  }, variant: platforms);

  testWidgets('let go short of it, nothing happens', (
    tester,
  ) async {
    final pulls = await show(tester);

    final gesture = await tester.startGesture(
      tester.getCenter(find.text('Row 1')),
    );
    for (var i = 0; i < 4; i++) {
      await gesture.moveBy(const Offset(0, 10));
      await tester.pump();
    }
    await gesture.up();
    await tester.pumpAndSettle();
    expect(pulls, isEmpty);
  }, variant: platforms);

  testWidgets('scrolled down, a pull back up to the top does nothing, nor '
      'does any pull while it is off', (tester) async {
    var pulls = await show(tester);
    await tester.drag(find.byType(ListView), const Offset(0, -600));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView), const Offset(0, 300));
    await tester.pumpAndSettle();
    expect(pulls, isEmpty);

    pulls = await show(tester, enabled: false);
    await tester.drag(find.byType(ListView), const Offset(0, 600));
    await tester.pumpAndSettle();
    expect(pulls, isEmpty);
  });
}
