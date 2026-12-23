import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_myrmex_flutter/src/tabs/today_icon.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets("today's day of the month, in halkyone_ui's calendar, whose "
      "digits halkyone_ui places (the developer's review, 7 Nov 2026)", (
    tester,
  ) async {
    await withClock(Clock.fixed(DateTime(2026, 11, 28, 9)), () async {
      await tester.pumpWidget(
        const Directionality(
          textDirection: TextDirection.ltr,
          child: Center(child: TodayIcon()),
        ),
      );
    });

    expect(
      tester.widget<DayCalendarIcon>(find.byType(DayCalendarIcon)).day,
      28,
    );
    expect(find.text('28'), findsOneWidget);
  });
}
