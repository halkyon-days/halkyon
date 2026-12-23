import 'package:flutter/gestures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

import '../support/test_app.dart';

/// A section of the open sidebar folding (the developer's, 17 Nov 2026):
/// its whole heading folds and unfolds it, a chevron at its end showing
/// under a mouse or the keyboard's focus, always without a mouse.
void main() {
  /// The section [folded], its choices going into [chosen].
  Future<void> show(
    WidgetTester tester, {
    required bool folded,
    List<bool>? chosen,
  }) async {
    await tester.pumpWidget(
      testApp(
        Scaffold(
          body: SizedBox(
            width: 256,
            child: SidebarSection(
              title: 'Favourites',
              folded: folded,
              onFolded: (folded) => chosen?.add(folded),
              children: const [Text('Japanese'), Text('Kanji')],
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('unfolded, its rows under its heading; the whole heading '
      'folds it', (tester) async {
    final chosen = <bool>[];
    await show(tester, folded: false, chosen: chosen);
    expect(find.text('Japanese'), findsOneWidget);

    // Its start, far from the chevron at its end.
    await tester.tapAt(
      tester.getTopLeft(find.text('Favourites')) + const Offset(2, 8),
    );
    await tester.pump();
    expect(chosen, [true]);
  });

  testWidgets('folded, its heading alone, which unfolds it', (tester) async {
    final chosen = <bool>[];
    await show(tester, folded: true, chosen: chosen);
    expect(find.text('Japanese'), findsNothing);
    expect(find.text('Favourites'), findsOneWidget);

    await tester.tap(find.text('Favourites'));
    await tester.pump();
    expect(chosen, [false]);
  });

  testWidgets('it reads out as a button, expanded or not', (tester) async {
    await show(tester, folded: false);
    expect(
      tester.getSemantics(find.text('Favourites')),
      isSemantics(isButton: true, isExpanded: true),
    );
    await show(tester, folded: true);
    expect(
      tester.getSemantics(find.text('Favourites')),
      isSemantics(isButton: true, isExpanded: false),
    );
  });

  testWidgets('without a mouse the chevron always shows, pointing down '
      'unfolded and to the end folded', (tester) async {
    await show(tester, folded: false);
    expect(find.byIcon(LucideIcons.chevronDown), findsOneWidget);
    await show(tester, folded: true);
    expect(find.byIcon(LucideIcons.chevronRight), findsOneWidget);
  });

  testWidgets('with a mouse, the chevron shows under it or with the '
      "keyboard's focus alone", (tester) async {
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    addTearDown(mouse.removePointer);
    await mouse.addPointer(location: Offset.zero);
    await show(tester, folded: false);
    expect(find.byIcon(LucideIcons.chevronDown), findsNothing);

    await mouse.moveTo(tester.getCenter(find.text('Favourites')));
    await tester.pumpAndSettle();
    expect(find.byIcon(LucideIcons.chevronDown), findsOneWidget);

    await mouse.moveTo(const Offset(500, 500));
    await tester.pumpAndSettle();
    expect(find.byIcon(LucideIcons.chevronDown), findsNothing);

    FocusManager.instance.highlightStrategy =
        FocusHighlightStrategy.alwaysTraditional;
    addTearDown(
      () => FocusManager.instance.highlightStrategy =
          FocusHighlightStrategy.automatic,
    );
    Focus.of(tester.element(find.text('Favourites'))).requestFocus();
    await tester.pumpAndSettle();
    expect(find.byIcon(LucideIcons.chevronDown), findsOneWidget);
  });
}
