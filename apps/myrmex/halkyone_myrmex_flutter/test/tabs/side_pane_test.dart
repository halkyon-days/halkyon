import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';

import 'package:halkyone_core/halkyone_core.dart';
import 'package:halkyone_myrmex_flutter/l10n/app_localizations.dart';
import 'package:halkyone_myrmex_flutter/src/tabs/pane_widths.dart';
import 'package:halkyone_myrmex_flutter/src/tabs/side_pane.dart';
import 'package:material_ui/material_ui.dart';

/// The line beside a pane dragged (ADR 0033, D33).
void main() {
  const paneKey = ValueKey('pane');
  const mainKey = ValueKey('main');

  Future<void> pump(
    WidgetTester tester,
    PaneWidths widths, {
    bool open = true,
  }) async {
    tester.view.physicalSize = const Size(1200, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: SidePane(
            kind: SidePaneKind.task,
            widths: widths,
            fallback: 420,
            main: const SizedBox.expand(key: mainKey),
            pane: open ? const SizedBox.expand(key: paneKey) : null,
          ),
        ),
      ),
    );
  }

  double width(WidgetTester tester) =>
      tester.getSize(find.byKey(paneKey)).width;

  Future<void> drag(WidgetTester tester, double dx) async {
    await tester.timedDrag(
      find.byKey(SidePane.gripKey(SidePaneKind.task)),
      Offset(dx, 0),
      const Duration(milliseconds: 200),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('starts at its width, and the line dragged widens it', (
    tester,
  ) async {
    await pump(tester, PaneWidths());
    expect(width(tester), 420);

    await drag(tester, -100);
    expect(width(tester), closeTo(520, 40));
    final wider = width(tester);

    await drag(tester, 60);
    expect(width(tester), lessThan(wider));
  });

  testWidgets('closed, the pane goes over frames, at its width until it is '
      "gone, and its line with it (the developer's, 17 Nov 2026)", (
    tester,
  ) async {
    final widths = PaneWidths();
    await pump(tester, widths);
    await pump(tester, widths, open: false);
    await tester.pump(const Duration(milliseconds: 100));
    expect(width(tester), 420, reason: 'clipped, not squeezed');
    expect(tester.getSize(find.byKey(mainKey)).width, greaterThan(1200 - 421));

    await tester.pumpAndSettle();
    expect(find.byKey(paneKey), findsNothing);
    expect(find.byKey(SidePane.gripKey(SidePaneKind.task)), findsNothing);
  });

  testWidgets('stops short of too narrow a pane, and of too narrow a '
      'calendar', (tester) async {
    await pump(tester, PaneWidths());

    await drag(tester, 800);
    expect(width(tester), SidePane.least);

    await drag(tester, -1100);
    expect(width(tester), 1200 - SidePane.mainLeast);
  });

  testWidgets('a width from a wider window fits this one, and is kept', (
    tester,
  ) async {
    final widths = PaneWidths()..drag(SidePaneKind.task, 1000);
    await pump(tester, widths);

    expect(width(tester), 1200 - SidePane.mainLeast);
    expect(widths.of(SidePaneKind.task), 1000);
  });

  test(
    'the width chosen is there at the next start, each pane its own',
    () async {
      final document = MemoryDocumentShelf().document('panes.json');

      final widths = await PaneWidths.open(document);
      expect(widths.of(SidePaneKind.plan), isNull);
      widths
        ..drag(SidePaneKind.plan, 380)
        ..drag(SidePaneKind.task, 500);
      await widths.save();

      final again = await PaneWidths.open(document);
      expect(again.of(SidePaneKind.plan), 380);
      expect(again.of(SidePaneKind.task), 500);
    },
  );

  test("a document that can't be read means no choice yet", () async {
    final document = MemoryDocumentShelf().document('panes.json');
    await document.write(jsonEncode([1]));

    expect((await PaneWidths.open(document)).of(SidePaneKind.task), isNull);
    await document.write('{');
    expect((await PaneWidths.open(document)).of(SidePaneKind.task), isNull);
  });
}
