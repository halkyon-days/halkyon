import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:halkyone_halkyon_flutter/src/core/asset/widget/studyset_files.dart';
import 'package:halkyone_halkyon_flutter/src/core/editor/rich_text_screen.dart';
import 'package:halkyone_halkyon_flutter/src/core/l10n/app_languages.dart';
import 'package:material_ui/material_ui.dart';

/// Rich text written on a screen of its own (`editRichText`).
void main() {
  testWidgets('on a phone its format bar sits on the keyboard, no room '
      "between, as lists open in the keyboard's place below it (ADR 0076, "
      'A2)', (tester) async {
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1;
    tester.view.viewInsets = const FakeViewPadding(bottom: 300);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: appLocalizationsDelegates,
        home: StudysetFiles(
          studysetId: 'studyset-1',
          child: Builder(
            builder: (context) => TextButton(
              onPressed: () => editRichText(
                context,
                RichContent.empty(),
                title: 'Description',
              ),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    expect(find.byType(FormatBar), findsOneWidget, reason: 'opened to write');
    expect(tester.getBottomLeft(find.byType(FormatBar)).dy, 900 - 300);
  });
}
