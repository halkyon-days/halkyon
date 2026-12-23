import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_halkyon_flutter/src/core/router/route_paths.dart';
import 'package:halkyone_practice_link/halkyone_practice_link.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:material_ui/material_ui.dart';

import '../../../support/fake_loopback_host.dart';
import '../../../support/pump_app.dart';
import '../../../support/test_dependencies.dart';

/// Settings' card for practising in VS Code (ADR 0082, D7).
void main() {
  /// The code the sheet shows.
  final codeShown = find.descendant(
    of: find.byType(SheetScaffold),
    matching: find.byType(SelectableText),
  );

  Future<void> showSettings(
    WidgetTester tester, {
    FakeLoopbackHost? editors,
  }) async {
    tester.view.physicalSize = const Size(1200, 4000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await pumpApp(
      tester,
      testDependencies(editors: editors),
      location: RoutePaths.settings,
    );
    await tester.pumpAndSettle();
  }

  testWidgets("where editors can't be paired, there is no card", (
    tester,
  ) async {
    await showSettings(tester);
    expect(find.text('Practice in VS Code'), findsNothing);
  });

  testWidgets('a code pairs an editor, listed until it is unpaired', (
    tester,
  ) async {
    final editors = FakeLoopbackHost();
    await showSettings(tester, editors: editors);
    expect(find.text('Practice in VS Code'), findsOneWidget);

    expect(find.text('Get the extension'), findsOneWidget);
    await tester.tap(find.text('Pair an editor'));
    await tester.pumpAndSettle();
    final code = PairingCode.tryParse(
      tester.widget<SelectableText>(codeShown).data!,
    )!;
    await editors.ask(code, const AskHello('VSCodium'));
    await tester.pumpAndSettle();

    expect(codeShown, findsNothing, reason: 'closed itself');
    expect(find.text('Paired with VSCodium'), findsOneWidget);
    expect(find.text('VSCodium'), findsOneWidget);

    await tester.tap(find.byTooltip('Unpair'));
    await tester.pumpAndSettle();
    expect(find.text('Unpair VSCodium?'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Unpair'));
    await tester.pumpAndSettle();
    expect(find.text('VSCodium'), findsNothing);
    expect(editors.listening, isFalse);
  });

  testWidgets('closed without an editor, the code is worth nothing', (
    tester,
  ) async {
    final editors = FakeLoopbackHost();
    await showSettings(tester, editors: editors);
    await tester.tap(find.text('Pair an editor'));
    await tester.pumpAndSettle();
    expect(editors.listening, isTrue);
    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();
    expect(editors.listening, isFalse);
  });

  testWidgets('it says so where no port is free', (tester) async {
    await showSettings(tester, editors: FakeLoopbackHost(taken: true));
    await tester.tap(find.text('Pair an editor'));
    await tester.pumpAndSettle();
    expect(
      find.textContaining("Editors can't reach Halkyon"),
      findsOneWidget,
    );
  });
}
