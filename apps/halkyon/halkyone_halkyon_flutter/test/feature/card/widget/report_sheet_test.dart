import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_halkyon_flutter/src/core/l10n/app_languages.dart';
import 'package:halkyone_halkyon_flutter/src/feature/card/widget/report_sheet.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('picking a category moves no chip, in any frame of its '
      "animation (the developer's review, 20 Nov 2026: the chips' checks "
      'grew and shrank, so the row wrapped otherwise for a moment and the '
      'sheet jumped)', (tester) async {
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: appLocalizationsDelegates,
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () => showReportSheet(context),
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();

    final chips = find.byType(ChoiceChip);
    List<Rect> places() => [
      for (var i = 0; i < 4; i++) tester.getRect(chips.at(i)),
    ];
    final before = places();
    for (final category in ['Grammar', 'Other', 'Typo']) {
      await tester.tap(find.text(category));
      for (var frame = 0; frame < 30; frame++) {
        await tester.pump(const Duration(milliseconds: 16));
        expect(places(), before, reason: '$category, frame $frame');
      }
    }
  });
}
