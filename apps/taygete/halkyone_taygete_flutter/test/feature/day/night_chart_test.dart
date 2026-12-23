import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_taygete_flutter/l10n/app_localizations.dart';
import 'package:halkyone_taygete_flutter/src/feature/day/model/day.dart';
import 'package:halkyone_taygete_flutter/src/feature/day/widget/night_chart.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets("a phase starting at the night's end or after it paints "
      'nothing out of its row rather than throwing mid-paint, which left '
      'the rows and the charts below drawn out of place (3 Nov 2026)', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: SizedBox(
            width: 320,
            child: NightChart(
              phases: [
                (Duration.zero, SleepState.light),
                (Duration(hours: 2), SleepState.rem),
                (Duration(hours: 3), SleepState.deep),
                // Polar's last phase, at the night's very end, and one past
                // it.
                (Duration(hours: 4), SleepState.wake),
                (Duration(hours: 5), SleepState.rem),
              ],
              length: Duration(hours: 4),
            ),
          ),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
  });
}
