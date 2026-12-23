import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:material_ui/material_ui.dart';

/// A long list's way back to its top (the developer's, 27 Nov 2026): a
/// small button at its lower end, there while the person scrolls up away
/// from the top, gone at the top and while reading onwards.
void main() {
  late ScrollController controller;

  Future<void> show(WidgetTester tester) async {
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    controller = ScrollController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: HalkyonUiLocalizations.localizationsDelegates,
        home: Scaffold(
          body: BackToTop(
            child: ListView(
              controller: controller,
              children: [
                for (var i = 0; i < 200; i++)
                  SizedBox(height: 48, child: Text('Line $i')),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Finder button() => find.byTooltip('Back to top').hitTestable();

  Future<void> drag(WidgetTester tester, double by) async {
    await tester.drag(find.byType(ListView), Offset(0, by));
    await tester.pumpAndSettle();
  }

  testWidgets('shows while scrolling up away from the top, and takes the '
      'list back to it', (tester) async {
    await show(tester);
    expect(button(), findsNothing);

    await drag(tester, -3000);
    expect(button(), findsNothing, reason: 'reading onwards');

    await drag(tester, 300);
    expect(button(), findsOneWidget);

    await tester.tap(button());
    await tester.pumpAndSettle();
    expect(controller.offset, 0);
    expect(button(), findsNothing, reason: 'at the top');
  });

  testWidgets('goes again while scrolling down, and near the top', (
    tester,
  ) async {
    await show(tester);
    await drag(tester, -3000);
    await drag(tester, 300);
    expect(button(), findsOneWidget);

    await drag(tester, -300);
    expect(button(), findsNothing);

    await drag(tester, 300);
    await drag(tester, 2600);
    expect(button(), findsNothing, reason: 'close to the top already');
  });
}
