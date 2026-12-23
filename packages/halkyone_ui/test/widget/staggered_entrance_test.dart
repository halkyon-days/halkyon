import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:material_ui/material_ui.dart';

/// Rows coming in one after another, top to bottom, as the open sidebar's
/// labels do (the developer's, 2 Dec 2026): each fading in, the later after
/// the earlier, at once without animations.
void main() {
  Widget rows({bool disableAnimations = false}) => MediaQuery(
    data: MediaQueryData(disableAnimations: disableAnimations),
    child: Directionality(
      textDirection: TextDirection.ltr,
      child: Column(
        children: [
          for (var i = 0; i < 3; i++)
            StaggeredEntrance(index: i, child: Text('Row $i')),
        ],
      ),
    ),
  );

  double opacityOf(WidgetTester tester, String text) => tester
      .widget<FadeTransition>(
        find.ancestor(
          of: find.text(text),
          matching: find.byType(FadeTransition),
        ),
      )
      .opacity
      .value;

  testWidgets('each row comes in after the one above it, and stays', (
    tester,
  ) async {
    await tester.pumpWidget(rows());
    await tester.pump(const Duration(milliseconds: 60));

    expect(opacityOf(tester, 'Row 0'), greaterThan(opacityOf(tester, 'Row 1')));
    expect(opacityOf(tester, 'Row 1'), greaterThan(opacityOf(tester, 'Row 2')));

    await tester.pumpAndSettle();
    for (var i = 0; i < 3; i++) {
      expect(opacityOf(tester, 'Row $i'), 1);
    }
  });

  testWidgets('without animations, every row is there at once', (
    tester,
  ) async {
    await tester.pumpWidget(rows(disableAnimations: true));

    for (var i = 0; i < 3; i++) {
      expect(opacityOf(tester, 'Row $i'), 1);
    }
  });

  testWidgets('a row coming in once does not come in again when rebuilt', (
    tester,
  ) async {
    await tester.pumpWidget(rows());
    await tester.pumpAndSettle();

    await tester.pumpWidget(rows());
    expect(opacityOf(tester, 'Row 2'), 1);
  });
}
