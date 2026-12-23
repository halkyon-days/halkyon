import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_enhydra_flutter/l10n/app_localizations.dart';
import 'package:halkyone_enhydra_flutter/src/app/enhydra_frame.dart';
import 'package:halkyone_enhydra_flutter/src/app/enhydra_languages.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Enhydra's own animal (ADR 0031, D14): the sea otter is its icon and
/// stands on its launch screen, in place of Lucide's sprout and the
/// kingfisher.
void main() {
  testWidgets('the launch screen shows the otter', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        localizationsDelegates: enhydraLocalizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: EnhydraLaunchScreen(),
      ),
    );

    final screen = tester.widget<LaunchScreen>(find.byType(LaunchScreen));
    expect(screen.emblem, enhydraOtter);
    expect(enhydraOtter.assetName, 'assets/icon/enhydra_otter.png');
  });

  testWidgets('the otter and the icon are bundled, the kingfisher no more', (
    tester,
  ) async {
    final bundled = await tester.runAsync(
      () => AssetManifest.loadFromAssetBundle(rootBundle),
    );

    expect(
      bundled!.listAssets().where((name) => name.startsWith('assets/icon/')),
      unorderedEquals([
        'assets/icon/enhydra_icon.png',
        'assets/icon/enhydra_otter.png',
      ]),
    );
  });
}
