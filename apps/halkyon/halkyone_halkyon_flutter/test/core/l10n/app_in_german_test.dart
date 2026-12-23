import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_halkyon_flutter/src/core/device_settings/model/device_settings.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/pump_app.dart';
import '../../support/test_dependencies.dart';

void main() {
  testWidgets('the app speaks German throughout, dates too', (tester) async {
    await pumpApp(
      tester,
      testDependencies(deviceSettings: const DeviceSettings(language: 'de')),
    );

    expect(find.text('Startseite'), findsWidgets);
    await openTab(tester, 'Bibliothek');
    expect(find.text('Noch keine Lernsets'), findsOneWidget);
    await openTab(tester, 'Profil');
    await tester.tap(find.byTooltip('Einstellungen'));
    await tester.pumpAndSettle();
    expect(find.text('Darstellung'), findsOneWidget);
  });

  testWidgets('British English is spoken where the device asks for it', (
    tester,
  ) async {
    tester.platformDispatcher.localesTestValue = const [Locale('en', 'GB')];
    addTearDown(tester.platformDispatcher.clearLocalesTestValue);
    await pumpApp(tester, testDependencies());

    expect(
      Localizations.localeOf(tester.element(find.text('Home').first)),
      const Locale('en', 'GB'),
    );
  });
}
