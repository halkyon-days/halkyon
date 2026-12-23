import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:material_ui/material_ui.dart';

import '../support/test_app.dart';

/// The lightest haptic on the buttons people press most and on every way
/// back (the developer's list, 27 Nov 2026), as the navigation frame ticks
/// for a tab.
void main() {
  late List<String> ticks;

  setUp(() {
    ticks = [];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (call) async {
          if (call.method == 'HapticFeedback.vibrate') {
            ticks.add(call.arguments as String);
          }
          return null;
        });
  });

  tearDown(
    () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, null),
  );

  testWidgets('a ticked button ticks, then acts; a disabled one stays '
      'disabled', (tester) async {
    var pressed = 0;
    await tester.pumpWidget(
      testApp(
        Column(
          children: [
            IconButton(
              icon: const Icon(Icons.add),
              onPressed: ticked(() => pressed++),
            ),
            IconButton(icon: const Icon(Icons.remove), onPressed: ticked(null)),
          ],
        ),
      ),
    );

    await tester.tap(find.byIcon(Icons.add));
    expect(pressed, 1);
    expect(ticks, ['HapticFeedbackType.selectionClick']);
    expect(
      tester.widget<IconButton>(find.byType(IconButton).last).onPressed,
      isNull,
    );
  });

  testWidgets("a screen left by the app bar's back ticks; a dialog closing "
      'does not', (tester) async {
    final navigator = GlobalKey<NavigatorState>();
    await tester.pumpWidget(
      MaterialApp(
        navigatorKey: navigator,
        navigatorObservers: [BackHaptics()],
        localizationsDelegates: const [
          HalkyonUiLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        home: const Scaffold(body: Text('First')),
      ),
    );
    navigator.currentState!.push(
      MaterialPageRoute<void>(
        builder: (context) =>
            Scaffold(appBar: AppBar(), body: const Text('Second')),
      ),
    );
    await tester.pumpAndSettle();
    expect(ticks, isEmpty, reason: 'going forward');

    showDialog<void>(
      context: tester.element(find.text('Second')),
      builder: (context) => const Text('Dialog'),
    );
    await tester.pumpAndSettle();
    navigator.currentState!.pop();
    await tester.pumpAndSettle();
    expect(ticks, isEmpty, reason: 'a dialog');

    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('First'), findsOneWidget);
    expect(ticks, ['HapticFeedbackType.selectionClick']);
  });

  testWidgets("a sheet's close button ticks", (tester) async {
    await tester.pumpWidget(
      testApp(
        Builder(
          builder: (context) => TextButton(
            onPressed: () => showAdaptiveSheet<void>(
              context,
              builder: (context) =>
                  const SheetScaffold(title: 'Sheet', body: Text('Body')),
            ),
            child: const Text('Open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();
    expect(find.text('Body'), findsNothing);
    expect(ticks, ['HapticFeedbackType.selectionClick']);
  });
}
