import 'package:flutter/gestures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:material_ui/material_ui.dart';

// The developer's feedback of 18 Dec 2026: text cut short shows the whole
// of it under the mouse or held down.
void main() {
  Future<void> show(
    WidgetTester tester,
    String text, {
    VoidCallback? onLongPress,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 120,
              child: GestureDetector(
                onLongPress: onLongPress,
                child: CutText(text, maxLines: 1),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
  }

  const long = 'A title far too long for the room it is given';

  testWidgets('cut short, it has a tooltip of the whole text', (tester) async {
    await show(tester, long);
    expect(find.byType(Tooltip), findsOneWidget);
    expect(tester.widget<Tooltip>(find.byType(Tooltip)).message, long);
  });

  testWidgets('fitting, it has none', (tester) async {
    await show(tester, 'Short');
    expect(find.byType(Tooltip), findsNothing);
  });

  testWidgets('shows under the mouse', (tester) async {
    await show(tester, long);
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    addTearDown(mouse.removePointer);
    await mouse.addPointer(location: Offset.zero);
    await mouse.moveTo(tester.getCenter(find.byType(CutText)));
    await tester.pumpAndSettle(const Duration(seconds: 1));
    expect(find.text(long), findsNWidgets(2));
  });

  testWidgets("held down, it shows without taking the press from what's "
      'around it', (tester) async {
    var pressed = false;
    await show(tester, long, onLongPress: () => pressed = true);
    final finger = await tester.startGesture(
      tester.getCenter(find.byType(CutText)),
    );
    await tester.pump(kLongPressTimeout + const Duration(milliseconds: 50));
    await tester.pumpAndSettle();
    expect(find.text(long), findsNWidgets(2));
    expect(pressed, isTrue);
    await finger.up();
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    expect(find.text(long), findsOneWidget);
  });
}
