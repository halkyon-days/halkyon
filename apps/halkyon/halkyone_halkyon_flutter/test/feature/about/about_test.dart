import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/pump_app.dart';
import '../../support/test_dependencies.dart';

void main() {
  testWidgets('profile → settings → about shows the licences and the source', (
    tester,
  ) async {
    await pumpApp(tester, testDependencies());

    await openTab(tester, 'Profile');
    await tester.tap(find.byTooltip('Settings'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('About Halkyon'),
      200,
      // The citation preview is selectable, a scroll view of its own.
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('About Halkyon'));
    await tester.pumpAndSettle();

    expect(
      find.textContaining('GNU Affero General Public License'),
      findsOneWidget,
    );
    expect(find.text('https://example.org/halkyon-learn'), findsOneWidget);
    expect(find.text('View licenses'), findsOneWidget);
  });
}
