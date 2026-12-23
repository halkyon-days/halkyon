import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:material_ui/material_ui.dart';

import '../support/test_app.dart';

/// A section's heading with one question mark at its end, explaining each
/// of its settings by name (the developer's, 27 Nov 2026: question marks
/// beside names of every length stood all over the place).
void main() {
  Future<void> show(WidgetTester tester, Widget title) async {
    tester.view.physicalSize = const Size(600, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      testApp(
        Scaffold(
          body: Align(alignment: Alignment.topCenter, child: title),
        ),
      ),
    );
  }

  testWidgets("its question mark stands at the heading's end and explains "
      'each setting under its name', (tester) async {
    await show(
      tester,
      const SectionTitle(
        'Study',
        help: [
          (name: 'Pomodoro while studying', text: 'Shows the timer.'),
          (name: 'Learning paths', text: 'Steps or one scroll.'),
        ],
      ),
    );
    final mark = find.byTooltip("What's this?");
    expect(tester.getTopRight(mark).dx, closeTo(600, 4));

    await tester.tap(mark);
    await tester.pumpAndSettle();
    expect(find.text('Study'), findsNWidgets(2), reason: 'its title too');
    expect(find.text('Pomodoro while studying'), findsOneWidget);
    expect(find.text('Shows the timer.'), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('Learning paths')).dy,
      greaterThan(tester.getTopLeft(find.text('Shows the timer.')).dy),
      reason: 'in their order',
    );
  });

  testWidgets('an explanation of the section alone goes without a name; '
      'without any, there is no question mark', (tester) async {
    await show(
      tester,
      const SectionTitle('Jellyfin', help: [(name: null, text: 'Your media.')]),
    );
    await tester.tap(find.byTooltip("What's this?"));
    await tester.pumpAndSettle();
    expect(find.text('Your media.'), findsOneWidget);

    await show(tester, const SectionTitle('Backup'));
    await tester.pumpAndSettle();
    expect(find.byTooltip("What's this?"), findsNothing);
    expect(find.text('Backup'), findsOneWidget);
  });
}
