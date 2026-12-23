import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_halkyon_flutter/l10n/app_localizations.dart';
import 'package:halkyone_halkyon_flutter/src/app/halkyon_frame.dart';
import 'package:halkyone_halkyon_flutter/src/core/l10n/app_languages.dart';
import 'package:halkyone_halkyon_flutter/src/core/widget/app_launch_screen.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('shows the kingfisher, and "Halkyon" alone in cobalt, read '
      "out as the app's name (Halkyon Days' ADR 0045, D18)", (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        localizationsDelegates: appLocalizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: AppLaunchScreen(),
      ),
    );

    // Halkyon's kingfisher in its own colours (ADR 0031, D12), as the
    // other apps show it in theirs (D11).
    final image = tester.widget<Image>(find.byType(Image)).image;
    expect(image, isA<ResizeImage>());
    expect((image as ResizeImage).imageProvider, halkyonKingfisher);
    expect(find.text('Halkyon'), findsOneWidget);
    expect(find.text('Learn'), findsNothing);
    expect(find.bySemanticsLabel('Halkyon'), findsOneWidget);
  });
}
