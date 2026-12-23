import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:material_ui/material_ui.dart';

/// What stands above a list and goes while the person reads onwards, such
/// as its filters (the developer's, 27 Nov 2026): back as soon as they
/// scroll up, and always at the top.
void main() {
  Future<void> show(WidgetTester tester) async {
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ScrollHidingHeader(
            header: const SizedBox(height: 56, child: Text('Filters')),
            child: ListView(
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

  Future<void> drag(WidgetTester tester, double by) async {
    await tester.drag(find.byType(ListView), Offset(0, by));
    await tester.pumpAndSettle();
  }

  Finder header() => find.text('Filters').hitTestable();

  testWidgets('goes while scrolling down, comes back scrolling up, the list '
      'taking its room', (tester) async {
    await show(tester);
    expect(header(), findsOneWidget);
    final listTop = tester.getTopLeft(find.byType(ListView)).dy;
    expect(listTop, 56);

    await drag(tester, -600);
    expect(header(), findsNothing);
    expect(tester.getTopLeft(find.byType(ListView)).dy, 0);

    await drag(tester, 200);
    expect(header(), findsOneWidget);
    expect(tester.getTopLeft(find.byType(ListView)).dy, 56);
  });

  testWidgets('a list too short to scroll keeps it', (tester) async {
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ScrollHidingHeader(
            header: const SizedBox(height: 56, child: Text('Filters')),
            child: ListView(children: const [Text('One line')]),
          ),
        ),
      ),
    );
    await tester.drag(find.byType(ListView), const Offset(0, -300));
    await tester.pumpAndSettle();
    expect(header(), findsOneWidget);
  });
}
