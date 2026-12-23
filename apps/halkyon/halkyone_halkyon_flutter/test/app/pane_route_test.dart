import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:halkyone_halkyon_flutter/src/app/pane_route.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:material_ui/material_ui.dart';

/// The tabs' routes stack as Vaia's pages do beside the rail (the
/// developer's, 18 and 19 Dec 2026): a page above another settles as a
/// card below the top, the page beneath peeking out above it; a tab's
/// first page, and a screen over the tabs, fill their space.
void main() {
  Widget page(String label) => SizedBox.expand(
    key: ValueKey(label),
    child: Align(alignment: Alignment.topLeft, child: Text(label)),
  );

  Future<GoRouter> show(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1200, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final tint = ScreenTint();
    addTearDown(tint.dispose);
    final router = GoRouter(
      initialLocation: '/library',
      routes: [
        // The tabs' panel beside the rail, as the app's shell has it.
        ShellRoute(
          builder: (context, state, child) => TintFrame(
            tint: tint,
            rail: const SizedBox(width: 80),
            child: child,
          ),
          routes: [
            PaneRoute(
              path: '/library',
              build: (context, state) => page('Library'),
              routes: [
                PaneRoute(
                  path: 'studysets/:id',
                  build: (context, state) =>
                      page('Studyset ${state.pathParameters['id']}'),
                ),
              ],
            ),
          ],
        ),
        GoRoute(
          path: '/study',
          builder: (context, state) => page('Study'),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MaterialApp.router(
        theme: appTheme(Brightness.light),
        routerConfig: router,
      ),
    );
    return router;
  }

  Rect rectOf(WidgetTester tester, String label) =>
      tester.getRect(find.byKey(ValueKey(label), skipOffstage: false));

  testWidgets('a page above another settles as a card, the page beneath '
      'peeking out above it; the first fills the pane', (tester) async {
    final router = await show(tester);
    final pane = tester.getRect(find.byKey(TintFrame.bodyKey));
    expect(rectOf(tester, 'Library'), pane);

    router.go('/library/studysets/a');
    await tester.pumpAndSettle();
    expect(
      rectOf(tester, 'Studyset a'),
      Rect.fromLTRB(pane.left, pane.top + 12, pane.right, pane.bottom),
    );
    expect(
      find.text('Library', skipOffstage: false),
      findsOneWidget,
      reason: 'beneath, in view',
    );
    expect(rectOf(tester, 'Library').top, pane.top, reason: 'peeking out');
    expect(rectOf(tester, 'Library').left, pane.left + 12, reason: 'narrower');

    router.go('/library');
    await tester.pumpAndSettle();
    expect(find.text('Studyset a'), findsNothing);
    expect(rectOf(tester, 'Library'), pane);
  });

  testWidgets('a screen over the tabs fills the window, hiding the pane', (
    tester,
  ) async {
    final router = await show(tester);
    unawaited(router.push('/study'));
    await tester.pumpAndSettle();
    expect(rectOf(tester, 'Study'), const Rect.fromLTWH(0, 0, 1200, 800));
    expect(find.text('Library'), findsNothing);
  });
}
