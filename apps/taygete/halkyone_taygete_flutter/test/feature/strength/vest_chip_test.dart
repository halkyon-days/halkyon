import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_taygete_flutter/l10n/app_localizations.dart';
import 'package:halkyone_taygete_flutter/src/feature/equipment/model/equipment.dart';
import 'package:halkyone_taygete_flutter/src/feature/strength/widget/vest_chip.dart';
import 'package:material_ui/material_ui.dart';

/// The vest offered at a set of the body (ADR 0034, D7).
void main() {
  Future<void> pump(
    WidgetTester tester,
    EquipmentItem vest,
    void Function(int) onWear,
  ) => tester.pumpWidget(
    MaterialApp(
      locale: const Locale('en'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(
        body: VestChip(vest: vest, onWear: onWear),
      ),
    ),
  );

  testWidgets('an adjustable vest shows its range and gives its lightest', (
    tester,
  ) async {
    int? worn;
    await pump(
      tester,
      const EquipmentItem(
        kind: EquipmentKind.weightVest,
        grams: 6000,
        gramsUpTo: 10000,
      ),
      (grams) => worn = grams,
    );

    expect(find.text('Weight vest, 6–10 kg'), findsOneWidget);
    await tester.tap(find.byType(ActionChip));
    expect(worn, 6000);
  });

  testWidgets('a vest of one weight shows that weight', (tester) async {
    await pump(
      tester,
      const EquipmentItem(kind: EquipmentKind.weightVest, grams: 8000),
      (_) {},
    );

    expect(find.text('Weight vest, 8 kg'), findsOneWidget);
  });
}
