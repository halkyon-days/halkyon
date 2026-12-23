import 'package:flutter/gestures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Each notch of a mouse's wheel glides rather than jumps (the developer's
/// decision of 17 Nov 2026).
void main() {
  late SmoothWheelScrollController controller;

  setUp(() => controller = SmoothWheelScrollController());
  tearDown(() => controller.dispose());

  /// A list 2,000 dp long in a window 600 dp high.
  Future<void> showList(WidgetTester tester) async {
    tester.view.physicalSize = const Size(400, 600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: ListView(
          controller: controller,
          children: [
            for (var i = 0; i < 40; i++)
              SizedBox(height: 50, child: Text('Row $i')),
          ],
        ),
      ),
    );
  }

  /// One notch of the wheel over the list, [dy] down.
  Future<void> notch(WidgetTester tester, double dy) async {
    final pointer = TestPointer(1, PointerDeviceKind.mouse);
    await tester.sendEventToBinding(pointer.hover(const Offset(200, 300)));
    await tester.sendEventToBinding(pointer.scroll(Offset(0, dy)));
  }

  testWidgets('a notch eases to where it leads in about 150 ms, rather than '
      'jumping there', (tester) async {
    await showList(tester);

    await notch(tester, 100);
    await tester.pump();
    expect(controller.offset, lessThan(100), reason: 'not there at once');
    await tester.pump(const Duration(milliseconds: 50));
    final early = controller.offset;
    expect(early, greaterThan(0));
    // Ease-out: most of the way in the first third.
    expect(early, greaterThan(100 / 3));
    expect(early, lessThan(100));
    await tester.pump(const Duration(milliseconds: 120));
    expect(controller.offset, 100);
    await tester.pumpAndSettle();
    expect(controller.offset, 100);
  });

  testWidgets('notches arriving while it glides add up', (tester) async {
    await showList(tester);

    await notch(tester, 100);
    await tester.pump(const Duration(milliseconds: 30));
    await notch(tester, 100);
    await tester.pump(const Duration(milliseconds: 30));
    await notch(tester, 100);
    await tester.pumpAndSettle();
    expect(controller.offset, 300);

    await notch(tester, -100);
    await tester.pump(const Duration(milliseconds: 20));
    await notch(tester, -100);
    await tester.pumpAndSettle();
    expect(controller.offset, 100);
  });

  testWidgets('stops at either end', (tester) async {
    await showList(tester);
    final end = controller.position.maxScrollExtent;

    for (var i = 0; i < 30; i++) {
      await notch(tester, 100);
      await tester.pump(const Duration(milliseconds: 10));
    }
    await tester.pumpAndSettle();
    expect(controller.offset, end);

    await notch(tester, -100000);
    await tester.pumpAndSettle();
    expect(controller.offset, 0);
  });

  testWidgets('dragging, jumping and animating stay as they are, and a drag '
      'during a glide starts the next notch from where it left', (
    tester,
  ) async {
    await showList(tester);

    await tester.drag(find.text('Row 5'), const Offset(0, -200));
    await tester.pumpAndSettle();
    expect(controller.offset, greaterThanOrEqualTo(200));

    controller.jumpTo(400);
    expect(controller.offset, 400, reason: 'a jump is a jump');

    await notch(tester, 100);
    await tester.pump(const Duration(milliseconds: 30));
    controller.jumpTo(800);
    await notch(tester, 100);
    await tester.pumpAndSettle();
    expect(controller.offset, 900, reason: 'not 400 + 200');
  });
}
