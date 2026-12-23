import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/core/l10n/app_languages.dart';
import 'package:halkyone_halkyon_flutter/src/feature/studyset/widget/studyset_navigation.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  Future<void> show(WidgetTester tester, {required bool enabled}) =>
      tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: StudysetBackButton(
              ancestors: const [],
              all: const [],
              enabled: enabled,
            ),
          ),
        ),
      );

  IconButton button(WidgetTester tester) => tester.widget<IconButton>(
    find.descendant(
      of: find.byType(StudysetBackButton),
      matching: find.byType(IconButton),
    ),
  );

  testWidgets('while something runs here, back is greyed and its levels '
      'stay closed', (tester) async {
    await show(tester, enabled: false);

    expect(button(tester).onPressed, isNull);
    await tester.longPress(find.byType(StudysetBackButton));
    await tester.pumpAndSettle();
    expect(find.text('Library'), findsNothing);
  });

  testWidgets('otherwise back works and holding it lists the levels', (
    tester,
  ) async {
    await show(tester, enabled: true);

    expect(button(tester).onPressed, isNotNull);
    await tester.longPress(find.byType(StudysetBackButton));
    await tester.pumpAndSettle();
    expect(find.text('Library'), findsOneWidget);
  });
}
