import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_myrmex_flutter/l10n/app_localizations.dart';
import 'package:halkyone_myrmex_flutter/src/feature/settings/model/myrmex_settings.dart';
import 'package:halkyone_myrmex_flutter/src/feature/task/model/task.dart';
import 'package:halkyone_myrmex_flutter/src/tabs/hour_grid.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  int at(int hour, int minute) => hour * 60 + minute;

  group("an hour's label beside the time now (the developer's review, 7 Nov "
      "2026, as Todoist's at 21:50, 21:51, 21:55, 22:05, 22:09, 22:10)", () {
    test('gives way within nine minutes of it, either side', () {
      for (final now in [at(21, 51), at(21, 55), at(22, 0), at(22, 5)]) {
        expect(hourLabelShown(22, now: now), isFalse, reason: '$now');
      }
      expect(hourLabelShown(22, now: at(22, 9)), isFalse);
    });

    test('shows from ten minutes away on', () {
      expect(hourLabelShown(22, now: at(21, 50)), isTrue);
      expect(hourLabelShown(22, now: at(22, 10)), isTrue);
      expect(hourLabelShown(21, now: at(22, 0)), isTrue);
      expect(hourLabelShown(23, now: at(22, 0)), isTrue);
    });

    test('always shows where no time now is drawn', () {
      expect(hourLabelShown(22), isTrue);
    });
  });

  /// [days] of hours, empty, at [now] today.
  Future<void> grid(WidgetTester tester, DateTime now, {int days = 1}) async {
    tester.view.physicalSize = const Size(412, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await withClock(Clock.fixed(now), () async {
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('en', 'GB'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: HourGrid(
              days: days,
              firstHour: now.hour - 1,
              coloring: TaskColoring.priority,
              calendarFor: (count) => (
                overdue: const [],
                days: [
                  for (var day = 0; day < count; day++)
                    (Day.of(now).plus(day), const []),
                ],
                busy: const {},
              ),
            ),
          ),
        ),
      );
    });
  }

  for (final days in [1, 3]) {
    testWidgets('$days day(s): at 22:05 only the time now stands at 22, the '
        'hours around it labelled', (tester) async {
      await grid(tester, DateTime(2026, 11, 7, 22, 5), days: days);

      expect(find.text('22:05'), findsOneWidget);
      expect(find.text('22:00'), findsNothing);
      expect(find.text('21:00'), findsOneWidget);
      expect(find.text('23:00'), findsOneWidget);
    });

    testWidgets('$days day(s): at 21:50 both stand', (tester) async {
      await grid(tester, DateTime(2026, 11, 7, 21, 50), days: days);

      expect(find.text('21:50'), findsOneWidget);
      expect(find.text('22:00'), findsOneWidget);
    });
  }
}
