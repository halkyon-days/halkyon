import 'package:flutter/gestures.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  /// A screen with something typed into it, as a study session or a card
  /// being written holds what was done.
  Future<void> typeIn(
    WidgetTester tester,
    Widget Function(Widget) around,
  ) async {
    tester.view.physicalSize = const Size(1200, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: appTheme(Brightness.light),
        home: around(const Scaffold(body: TextField())),
      ),
    );
    await tester.enterText(find.byType(TextField), 'kept');
  }

  /// Crosses every line where the frame or the snack bars change: medium,
  /// compact, medium again.
  Future<void> resize(WidgetTester tester) async {
    for (final width in const [700.0, 400.0, 1200.0]) {
      tester.view.physicalSize = Size(width, 800);
      await tester.pumpAndSettle();
    }
  }

  testWidgets('a framed screen keeps what it holds when the window crosses '
      'from medium to compact and back', (tester) async {
    await typeIn(tester, (screen) => FramedScreen(child: screen));
    await resize(tester);

    expect(find.text('kept'), findsOneWidget);
  });

  testWidgets("a framed screen's pane stands at the window's end from "
      "expanded windows on, as the tabs' does, the screen narrowing beside "
      'it and keeping what it holds; below, the screen alone', (tester) async {
    await typeIn(
      tester,
      (screen) => FramedScreen(pane: const Text('Pane'), child: screen),
    );
    await tester.pumpAndSettle();

    final pane = find.byKey(NavigationFrame.sidePaneKey);
    expect(pane, findsOneWidget);
    expect(find.descendant(of: pane, matching: find.text('Pane')), findsOne);
    expect(tester.getSize(pane).width, NavigationFrame.sidePaneWidth);
    expect(
      tester.getTopRight(find.byType(TextField)).dx,
      lessThanOrEqualTo(tester.getTopLeft(pane).dx),
    );

    tester.view.physicalSize = const Size(700, 800);
    await tester.pumpAndSettle();
    expect(pane, findsNothing);
    tester.view.physicalSize = const Size(1200, 800);
    await tester.pumpAndSettle();
    expect(pane, findsOneWidget);
    expect(find.text('kept'), findsOneWidget);
  });

  testWidgets('so does every screen under the snack bars fitted to the '
      'window', (tester) async {
    await typeIn(tester, (screen) => FittedSnackBars(child: screen));
    await resize(tester);

    expect(find.text('kept'), findsOneWidget);
  });

  group("the pane giving way as the window narrows (the developer's, 17 Nov "
      '2026)', () {
    const paneKey = Key('pane');

    /// A frame [window] wide, its rail 80, its pane kept [width] wide; what
    /// the body and the pane hold overflows if the body is narrower than
    /// 480 or the pane than 320. The widths told go into [told].
    Future<void> show(
      WidgetTester tester, {
      required double window,
      double width = TintFrame.paneDefaultWidth,
      List<double>? told,
      bool resizable = true,
    }) async {
      tester.view.physicalSize = Size(window, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final tint = ScreenTint();
      addTearDown(tint.dispose);
      await tester.pumpWidget(
        MaterialApp(
          theme: appTheme(Brightness.light),
          home: TintFrame(
            tint: tint,
            rail: const SizedBox(width: 80),
            // Each panel's edge is 1 wide; more than fits overflows.
            pane: const Row(children: [SizedBox(width: 318), Spacer()]),
            paneKey: paneKey,
            paneWidth: width,
            onPaneWidthChanged: resizable ? (told ?? []).add : null,
            child: Builder(
              builder: (context) => Row(
                children: [
                  const SizedBox(width: 478),
                  Flexible(
                    child: Text('room ${TintFrame.paneHasRoom(context)}'),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    Future<void> resize(WidgetTester tester, double window) async {
      tester.view.physicalSize = Size(window, 800);
      // One frame: the window's size changing animates nothing.
      await tester.pump();
    }

    final pane = find.byKey(paneKey);
    double paneWidth(WidgetTester tester) => tester.getSize(pane).width;
    double bodyWidth(WidgetTester tester) =>
        tester.getSize(find.byKey(TintFrame.bodyKey)).width;

    testWidgets('narrower than the room it was kept for, the pane narrows '
        'and the body keeps 480', (tester) async {
      final told = <double>[];
      await show(tester, window: 1400, told: told);
      expect(paneWidth(tester), 400);

      // 950 - 80 - 12 - 480 - 12 = 366 for the pane.
      await resize(tester, 950);
      expect(paneWidth(tester), 366);
      expect(bodyWidth(tester), 480);
      expect(tester.takeException(), isNull);

      await resize(tester, 1400);
      expect(paneWidth(tester), 400, reason: 'the width kept, as it was');
      expect(told, isEmpty, reason: 'the width kept never changes');
    });

    testWidgets('so does a pane whose border stays put', (tester) async {
      await show(tester, window: 950, resizable: false);
      expect(paneWidth(tester), 366);
      expect(bodyWidth(tester), 480);
    });

    testWidgets('where not even 320 fits beside 480, the pane is gone at '
        'once, and back as the window widens', (tester) async {
      await show(tester, window: 1400, width: 560);
      expect(find.text('room true'), findsOneWidget);

      // 900 - 80 - 12 - 480 - 12 = 316 for the pane.
      await resize(tester, 900);
      expect(pane, findsNothing);
      expect(bodyWidth(tester), 900 - 80 - 12);
      await tester.pump();
      expect(find.text('room false'), findsOneWidget);

      await resize(tester, 1400);
      expect(paneWidth(tester), 560);
      await tester.pump();
      expect(find.text('room true'), findsOneWidget);
    });

    testWidgets('nothing overflows at any width', (tester) async {
      await show(tester, window: 1400, width: TintFrame.paneMaxWidth);
      for (var window = 1400.0; window >= 840; window -= 7) {
        await resize(tester, window);
        expect(tester.takeException(), isNull, reason: 'at $window');
        expect(bodyWidth(tester), greaterThanOrEqualTo(480));
      }
      for (var window = 840.0; window <= 1400; window += 13) {
        await resize(tester, window);
        expect(tester.takeException(), isNull, reason: 'at $window');
      }
      expect(paneWidth(tester), TintFrame.paneMaxWidth);
    });
  });

  group("the pane's border dragged (the developer's, 17 Nov 2026)", () {
    const paneKey = Key('pane');

    /// A frame [window] wide, its pane [width] wide, the widths it is
    /// dragged to going into [widths] and kept, as an app keeps them. Its
    /// rail is 80 wide.
    Future<void> show(
      WidgetTester tester, {
      required List<double> widths,
      double width = TintFrame.paneDefaultWidth,
      double window = 1400,
    }) async {
      tester.view.physicalSize = Size(window, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final tint = ScreenTint();
      addTearDown(tint.dispose);
      var kept = width;
      await tester.pumpWidget(
        MaterialApp(
          theme: appTheme(Brightness.light),
          home: StatefulBuilder(
            builder: (context, setState) => TintFrame(
              tint: tint,
              rail: const SizedBox(width: 80),
              pane: const Text('The pane'),
              paneKey: paneKey,
              paneWidth: kept,
              onPaneWidthChanged: (width) {
                widths.add(width);
                setState(() => kept = width);
              },
              child: const Text('The body'),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    double paneWidth(WidgetTester tester) =>
        tester.getSize(find.byKey(paneKey)).width;

    /// The border's middle.
    Offset border(WidgetTester tester) =>
        tester.getCenter(find.byKey(TintFrame.paneHandleKey));

    /// How wide the pane may be at most in a [window] wide: 80 the rail
    /// (the body beside it), 12 between, 12 after the pane.
    double widest(double window) => window - 80 - 480 - 12 - 12;

    testWidgets('dragged, the pane follows, and its width is told at the '
        'end', (tester) async {
      final widths = <double>[];
      await show(tester, widths: widths);
      expect(paneWidth(tester), 400);
      expect(
        border(tester).dx,
        closeTo(tester.getTopLeft(find.byKey(paneKey)).dx - 6, 1),
        reason: 'in the gap before the pane',
      );

      final drag = await tester.startGesture(border(tester));
      await drag.moveBy(const Offset(-50, 0));
      await drag.moveBy(const Offset(-50, 0));
      await tester.pump();
      expect(paneWidth(tester), 500);
      expect(widths, isEmpty, reason: 'told once let go');
      await drag.up();
      await tester.pump(kDoubleTapTimeout);
      expect(widths, [500]);
      expect(paneWidth(tester), 500);
    });

    testWidgets('it keeps between 320 and 640', (tester) async {
      final widths = <double>[];
      await show(tester, widths: widths);

      await tester.dragFrom(border(tester), const Offset(-600, 0));
      await tester.pump(kDoubleTapTimeout);
      expect(paneWidth(tester), 640);
      await tester.dragFrom(border(tester), const Offset(600, 0));
      await tester.pump(kDoubleTapTimeout);
      expect(paneWidth(tester), 320);
      expect(widths, [640, 320]);
    });

    testWidgets('it never leaves the body narrower than 480', (tester) async {
      final widths = <double>[];
      await show(tester, widths: widths, window: 1100);

      await tester.dragFrom(border(tester), const Offset(-600, 0));
      await tester.pump(kDoubleTapTimeout);
      expect(paneWidth(tester), widest(1100));
      expect(tester.getSize(find.byKey(TintFrame.bodyKey)).width, 480);
    });

    testWidgets('a width kept that no longer fits narrows to what does', (
      tester,
    ) async {
      await show(tester, widths: [], width: 640, window: 1100);
      expect(paneWidth(tester), widest(1100));
      await show(tester, widths: [], width: 9000);
      expect(paneWidth(tester), 640);
    });

    testWidgets('a double click puts it back to 400', (tester) async {
      final widths = <double>[];
      await show(tester, widths: widths, width: 560);

      await tester.tapAt(border(tester));
      await tester.pump(const Duration(milliseconds: 50));
      await tester.tapAt(border(tester));
      await tester.pumpAndSettle();
      expect(widths, [400]);
    });

    testWidgets('a mouse over it shows the resize cursor', (tester) async {
      await show(tester, widths: []);
      final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
      addTearDown(mouse.removePointer);
      await mouse.addPointer(location: border(tester));
      await tester.pump();
      expect(
        RendererBinding.instance.mouseTracker.debugDeviceActiveCursor(1),
        SystemMouseCursors.resizeColumn,
      );
    });

    testWidgets('without a callback the border stays put', (tester) async {
      tester.view.physicalSize = const Size(1400, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final tint = ScreenTint();
      addTearDown(tint.dispose);
      await tester.pumpWidget(
        MaterialApp(
          theme: appTheme(Brightness.light),
          home: TintFrame(
            tint: tint,
            pane: const Text('The pane'),
            paneKey: paneKey,
            child: const Text('The body'),
          ),
        ),
      );
      expect(find.byKey(TintFrame.paneHandleKey), findsNothing);
      expect(paneWidth(tester), 400);
    });

    testWidgets('a framed screen holds a pane too, as the tabs do', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1400, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final widths = <double>[];
      await tester.pumpWidget(
        MaterialApp(
          theme: appTheme(Brightness.light),
          home: FramedScreen(
            pane: const Text('The pane'),
            paneKey: paneKey,
            paneWidth: 450,
            onPaneWidthChanged: widths.add,
            child: const Text('The session'),
          ),
        ),
      );
      expect(paneWidth(tester), 450);
      await tester.dragFrom(border(tester), const Offset(-50, 0));
      expect(widths, [500]);

      tester.view.physicalSize = const Size(500, 800);
      await tester.pumpAndSettle();
      expect(find.text('The pane'), findsNothing, reason: 'none on a phone');
    });
  });

  group("a pane at the window's start, beside the rail (Halkyon's "
      "assistant, the developer's, 27 Nov 2026, as Vaia's opens)", () {
    const paneKey = Key('pane');

    Future<List<double>> show(WidgetTester tester, {Widget? rail}) async {
      tester.view.physicalSize = const Size(1400, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final tint = ScreenTint();
      addTearDown(tint.dispose);
      final widths = <double>[];
      var kept = TintFrame.paneDefaultWidth;
      await tester.pumpWidget(
        MaterialApp(
          theme: appTheme(Brightness.light),
          home: StatefulBuilder(
            builder: (context, setState) => TintFrame(
              tint: tint,
              rail: rail,
              pane: const Text('The pane'),
              paneKey: paneKey,
              paneAtStart: true,
              paneWidth: kept,
              onPaneWidthChanged: (width) {
                widths.add(width);
                setState(() => kept = width);
              },
              child: const Text('The body'),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      return widths;
    }

    testWidgets('it stands after the rail and before the screen, its border '
        'between them dragged rightwards to widen it', (tester) async {
      final widths = await show(
        tester,
        rail: const SizedBox(width: 80, key: Key('rail')),
      );
      final pane = find.byKey(paneKey);
      expect(tester.getTopLeft(pane).dx, 80);
      expect(tester.getSize(pane).width, 400);
      final handle = find.byKey(TintFrame.paneHandleKey);
      expect(tester.getCenter(handle).dx, closeTo(80 + 400 + 6, 1));
      expect(
        tester.getTopLeft(find.byKey(TintFrame.bodyKey)).dx,
        80 + 400 + 12,
      );

      await tester.dragFrom(tester.getCenter(handle), const Offset(60, 0));
      await tester.pump(kDoubleTapTimeout);
      expect(widths, [460]);
      expect(tester.getSize(pane).width, 460);
    });

    testWidgets("without a rail it keeps the window's gap before it; closed, "
        'the screen has it back', (tester) async {
      await show(tester);
      expect(tester.getTopLeft(find.byKey(paneKey)).dx, 12);

      final tint = ScreenTint();
      addTearDown(tint.dispose);
      await tester.pumpWidget(
        MaterialApp(
          theme: appTheme(Brightness.light),
          home: TintFrame(
            tint: tint,
            paneAtStart: true,
            child: const Text('The body'),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(find.byKey(TintFrame.bodyKey)).dx, 12);
    });
  });
}
