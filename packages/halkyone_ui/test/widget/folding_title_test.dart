import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:material_ui/material_ui.dart';

import '../support/test_app.dart';

void main() {
  Future<void> show(WidgetTester tester, String? section, List<String> taps) =>
      tester.pumpWidget(
        testApp(
          Scaffold(
            appBar: AppBar(
              title: FoldingTitle(
                title: 'Library',
                section: section,
                onTap: () => taps.add('tap'),
              ),
            ),
          ),
        ),
      );

  testWidgets('the name taken away fades out before it goes, and a new one '
      'takes its place', (tester) async {
    final taps = <String>[];
    await show(tester, 'Favourites', taps);
    expect(find.text('Favourites'), findsOneWidget);

    await show(tester, 'Last 7 days', taps);
    expect(find.text('Last 7 days'), findsOneWidget);
    expect(find.text('Favourites'), findsNothing);

    await show(tester, null, taps);
    await tester.pump(const Duration(milliseconds: 80));
    expect(find.text('Last 7 days'), findsOneWidget, reason: 'still going');
    await tester.pumpAndSettle();
    expect(find.text('Last 7 days'), findsNothing);
  });

  testWidgets('a tap calls back only while a name shows', (tester) async {
    final taps = <String>[];
    await show(tester, null, taps);
    await tester.tap(find.text('Library'));
    expect(taps, isEmpty);

    await show(tester, 'Archived', taps);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Library'));
    expect(taps, ['tap']);
  });
}
