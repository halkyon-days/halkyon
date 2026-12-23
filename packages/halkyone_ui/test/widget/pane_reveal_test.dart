import 'package:flutter/gestures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:material_ui/material_ui.dart';

/// A pane at the window's end comes in and goes as the body beside it
/// narrows and widens again, not at once (the developer's, 17 Nov 2026).
void main() {
  const paneKey = Key('pane');
  const contentKey = Key('content');

  /// A frame 1400 wide, its rail 80, with the pane where [open]; the body
  /// alone then is 1400 - 80 - 12 = 1308 wide, beside the pane 1400 - 80 -
  /// 12 - 400 - 12 = 896.
  Future<void> show(
    WidgetTester tester, {
    required bool open,
    bool still = false,
    ValueChanged<double>? onPaneWidthChanged,
  }) async {
    tester.view.physicalSize = const Size(1400, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final tint = ScreenTint();
    addTearDown(tint.dispose);
    await tester.pumpWidget(
      MaterialApp(
        theme: appTheme(Brightness.light),
        home: MediaQuery(
          data: MediaQueryData(
            size: const Size(1400, 800),
            disableAnimations: still,
          ),
          child: TintFrame(
            tint: tint,
            rail: const SizedBox(width: 80),
            pane: open
                ? const SizedBox.expand(
                    key: contentKey,
                    child: Text('The pane'),
                  )
                : null,
            paneKey: paneKey,
            onPaneWidthChanged: onPaneWidthChanged,
            child: const Text('The body'),
          ),
        ),
      ),
    );
  }

  double bodyWidth(WidgetTester tester) =>
      tester.getSize(find.byKey(TintFrame.bodyKey)).width;

  const alone = 1308.0;
  const beside = 896.0;

  testWidgets('closing, the body widens over frames, the pane still there '
      'until it is gone', (tester) async {
    await show(tester, open: true);
    expect(bodyWidth(tester), beside);

    await show(tester, open: false);
    await tester.pump(const Duration(milliseconds: 100));
    expect(bodyWidth(tester), greaterThan(beside));
    expect(bodyWidth(tester), lessThan(alone));
    expect(find.text('The pane'), findsOneWidget);
    expect(
      tester.getSize(find.byKey(paneKey)).width,
      TintFrame.paneDefaultWidth,
      reason: 'laid out at its width, clipped, not squeezed',
    );

    await tester.pumpAndSettle();
    expect(find.text('The pane'), findsNothing);
    expect(bodyWidth(tester), alone);
  });

  testWidgets('opening, the body narrows over frames, the pane at its '
      'width from the start', (tester) async {
    await show(tester, open: false);
    expect(bodyWidth(tester), alone);

    await show(tester, open: true);
    await tester.pump(const Duration(milliseconds: 100));
    expect(bodyWidth(tester), greaterThan(beside));
    expect(bodyWidth(tester), lessThan(alone));
    expect(
      tester.getSize(find.byKey(paneKey)).width,
      TintFrame.paneDefaultWidth,
    );

    await tester.pumpAndSettle();
    expect(bodyWidth(tester), beside);
  });

  testWidgets('reopened while it goes, the pane keeps its state', (
    tester,
  ) async {
    await show(tester, open: true);
    final state = tester.state(find.byType(TintFrame));
    final content = tester.element(find.byKey(contentKey));

    await show(tester, open: false);
    await tester.pump(const Duration(milliseconds: 100));
    await show(tester, open: true);
    await tester.pumpAndSettle();

    expect(tester.state(find.byType(TintFrame)), same(state));
    expect(tester.element(find.byKey(contentKey)), same(content));
    expect(bodyWidth(tester), beside);
  });

  testWidgets('with animations off, it comes and goes at once', (
    tester,
  ) async {
    await show(tester, open: true, still: true);
    await show(tester, open: false, still: true);
    expect(find.text('The pane'), findsNothing);
    expect(bodyWidth(tester), alone);

    await show(tester, open: true, still: true);
    expect(bodyWidth(tester), beside);
  });

  testWidgets('its border dragged, the body follows at once', (tester) async {
    await show(tester, open: true, onPaneWidthChanged: (_) {});
    final gesture = await tester.startGesture(
      tester.getCenter(find.byKey(TintFrame.paneHandleKey)),
    );
    await gesture.moveBy(const Offset(-30, 0));
    await gesture.moveBy(const Offset(-30, 0));
    await tester.pump();
    expect(bodyWidth(tester), beside - 60);
    await gesture.up();
    await tester.pump(kDoubleTapTimeout);
  });

  testWidgets('taken away by a window narrowing below expanded, it goes '
      'at once', (tester) async {
    tester.view.physicalSize = const Size(1400, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: appTheme(Brightness.light),
        home: const FramedScreen(
          pane: Text('The pane'),
          child: Text('The session'),
        ),
      ),
    );
    expect(find.text('The pane'), findsOneWidget);

    tester.view.physicalSize = const Size(700, 800);
    await tester.pump();
    expect(find.text('The pane'), findsNothing);
  });
}
