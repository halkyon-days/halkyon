import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_halkyon_flutter/src/core/l10n/app_languages.dart';
import 'package:halkyone_halkyon_flutter/src/feature/home/model/study_activity.dart';
import 'package:halkyone_halkyon_flutter/src/feature/home/widget/week_overview.dart';
import 'package:material_ui/material_ui.dart';

/// The week on Home, whose days put their mark beside the date only where
/// each day has the room, whatever the window (the developer's screenshot,
/// 29 Nov 2026: a desktop's card of about 470 broke every date letter by
/// letter).
void main() {
  final today = DateTime(2026, 11, 29);
  final week = [
    for (var i = 6; i >= 0; i--)
      (
        day: today.subtract(Duration(days: i)),
        state: i == 0 ? DayState.today : DayState.studied,
        studied: 1,
      ),
  ];

  Future<void> pumpWeek(WidgetTester tester, double width) async {
    tester.view.physicalSize = const Size(1400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: appLocalizationsDelegates,
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: width,
              child: WeekOverview(
                selected: today,
                today: today,
                week: week,
                due: const {},
                restDays: const {},
                onSelect: (_) {},
                onToggleRestDay: () {},
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
  }

  /// Every weekday on one line, as tall as one line of its text.
  void expectWeekdaysOnOneLine(WidgetTester tester) {
    for (final name in ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun']) {
      final text = find.text(name);
      final style = tester.widget<Text>(text).style;
      final height = tester.getSize(text).height;
      expect(
        height,
        lessThan((style?.fontSize ?? 14) * 2),
        reason: '$name breaks',
      );
    }
  }

  testWidgets('in a narrow card on a wide window, each mark goes below its '
      'date, and no weekday breaks', (tester) async {
    await pumpWeek(tester, 470);

    expectWeekdaysOnOneLine(tester);
    final date = tester.getRect(find.text('29'));
    final mark = tester.getRect(
      find.byKey(const ValueKey('week-mark-2026-11-29')),
    );
    expect(mark.top, greaterThanOrEqualTo(date.bottom));
  });

  testWidgets('with room enough, each mark sits beside its date', (
    tester,
  ) async {
    await pumpWeek(tester, 1000);

    expectWeekdaysOnOneLine(tester);
    final date = tester.getRect(find.text('29'));
    final mark = tester.getRect(
      find.byKey(const ValueKey('week-mark-2026-11-29')),
    );
    expect(mark.left, greaterThanOrEqualTo(date.right));
  });
}
