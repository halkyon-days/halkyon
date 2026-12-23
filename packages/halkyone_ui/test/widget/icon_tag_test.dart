import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:material_ui/material_ui.dart';

import '../support/test_app.dart';

void main() {
  testWidgets('an icon alone in a small pill; its name shows on a long press '
      'and is what a screen reader says', (tester) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(
      testApp(
        const Scaffold(
          body: Center(
            child: IconTag(icon: Icons.book, label: 'Words'),
          ),
        ),
      ),
    );
    expect(find.text('Words'), findsNothing);
    expect(find.bySemanticsLabel('Words'), findsOneWidget);

    await tester.longPress(find.byType(IconTag));
    await tester.pumpAndSettle();
    expect(find.text('Words'), findsOneWidget);
    semantics.dispose();
  });
}
