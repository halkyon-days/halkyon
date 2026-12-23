import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:material_ui/material_ui.dart';

/// A screen's keyboard shortcut (the developer's, 27 Nov 2026: Ctrl+K for a
/// list's search, Ctrl+J for the assistant): heard wherever the focus is,
/// but only while the screen is the one in view, and never while a field
/// is written in.
void main() {
  const ctrlK = SingleActivator(LogicalKeyboardKey.keyK, control: true);

  Future<void> pressCtrlK(WidgetTester tester) async {
    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyK);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await tester.pump();
  }

  testWidgets('acts on its keys whatever has the focus, and not on others', (
    tester,
  ) async {
    var pressed = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: AppShortcut(
          activator: ctrlK,
          onPressed: () => pressed++,
          child: const Scaffold(body: Text('Library')),
        ),
      ),
    );

    await pressCtrlK(tester);
    expect(pressed, 1);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyK);
    expect(pressed, 1, reason: 'K alone');
  });

  testWidgets('a field written in keeps its keys', (tester) async {
    var pressed = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: AppShortcut(
          activator: ctrlK,
          onPressed: () => pressed++,
          child: const Scaffold(body: TextField()),
        ),
      ),
    );
    await tester.tap(find.byType(TextField));
    await tester.pump();

    await pressCtrlK(tester);
    expect(pressed, 0);
  });

  testWidgets('one that opens and closes what holds the field acts while it '
      'is written in', (tester) async {
    var pressed = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: AppShortcut(
          activator: ctrlK,
          whileWriting: true,
          onPressed: () => pressed++,
          child: const Scaffold(body: TextField()),
        ),
      ),
    );
    await tester.tap(find.byType(TextField));
    await tester.pump();

    await pressCtrlK(tester);
    expect(pressed, 1);
  });

  testWidgets('a screen under another, or in a hidden tab, hears nothing', (
    tester,
  ) async {
    var under = 0;
    var hidden = 0;
    final navigator = GlobalKey<NavigatorState>();
    await tester.pumpWidget(
      MaterialApp(
        navigatorKey: navigator,
        home: Scaffold(
          body: Column(
            children: [
              AppShortcut(
                activator: ctrlK,
                onPressed: () => under++,
                child: const Text('Below'),
              ),
              TabVisibility(
                visible: false,
                child: AppShortcut(
                  activator: ctrlK,
                  onPressed: () => hidden++,
                  child: const Text('Hidden'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    await pressCtrlK(tester);
    expect((under, hidden), (1, 0));

    navigator.currentState!.push(
      MaterialPageRoute<void>(builder: (context) => const Text('Over')),
    );
    await tester.pumpAndSettle();
    await pressCtrlK(tester);
    expect(under, 1, reason: 'covered');
  });
}
