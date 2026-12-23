import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_halkyon_flutter/src/core/l10n/app_languages.dart';
import 'package:halkyone_halkyon_flutter/src/feature/publish/widget/publish_sheet.dart';
import 'package:material_ui/material_ui.dart';

/// The Publish sheet shows the names of the tags a release sends before
/// Publish, as the instance learns each (ADR 0019, the short reading of 22
/// Oct).
void main() {
  Future<void> pump(
    WidgetTester tester,
    Future<Map<String, String>> names,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: appLocalizationsDelegates,
        home: Scaffold(body: PublishTagNames(names: names)),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 1));
  }

  testWidgets('lists every name sent, sorted', (tester) async {
    await pump(tester, Future.value({'t2': 'Verbs', 't1': 'JLPT-N3'}));

    expect(find.textContaining('JLPT-N3, Verbs'), findsOneWidget);
  });

  testWidgets('says when none go with it', (tester) async {
    await pump(tester, Future.value(const {}));

    expect(find.text('No tags go with it.'), findsOneWidget);
  });

  testWidgets('shows no name where they can not be had (something private)', (
    tester,
  ) async {
    await pump(tester, Future(() => throw StateError('private')));

    expect(find.textContaining('JLPT'), findsNothing);
  });
}
