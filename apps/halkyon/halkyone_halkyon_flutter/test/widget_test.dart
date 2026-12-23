import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_halkyon_flutter/src/feature/home/widget/home_screen.dart';

import 'support/pump_app.dart';
import 'support/test_dependencies.dart';

void main() {
  testWidgets('signs in and opens at home, the dashboard, beside the '
      'library', (tester) async {
    await pumpApp(tester, testDependencies());
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(find.text('Set a study goal'), findsOneWidget);

    await openTab(tester, 'Library');

    expect(find.text('No studysets yet'), findsOneWidget);
  });
}
