import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_halkyon_flutter/src/feature/studyset/widget/sliver_card_rows.dart';
import 'package:material_ui/material_ui.dart';

// The Library's cards in rows as tall as their tallest card (the
// developer's, 18 Nov 2026), in place of a grid of cards all 212 high.

/// A card [height] tall at most by its content, stretched to its row's.
class const _Box(final double height, {super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Column(
    children: [
      SizedBox(height: height),
      const Spacer(),
    ],
  );
}

void main() {
  Future<void> show(WidgetTester tester, double width, List<double> heights) {
    tester.view.physicalSize = Size(width, 2000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    return tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: CustomScrollView(
          slivers: [
            SliverCardRows(
              count: heights.length,
              builder: (context, index) =>
                  _Box(heights[index], key: ValueKey(index)),
            ),
          ],
        ),
      ),
    );
  }

  Rect box(WidgetTester tester, int index) =>
      tester.getRect(find.byKey(ValueKey(index)));

  testWidgets('as many columns as fit cards up to 400 wide, 12 apart', (
    tester,
  ) async {
    await show(tester, 1236, [100, 100, 100, 100]);

    expect(box(tester, 0).width, 404);
    expect(box(tester, 1).left - box(tester, 0).right, 12);
    expect(box(tester, 2).top, box(tester, 0).top);
    expect(box(tester, 3).top, box(tester, 0).bottom + 12);

    await show(tester, 380, [100, 100]);
    expect(box(tester, 0).width, 380);
    expect(box(tester, 1).top, box(tester, 0).bottom + 12);
  });

  testWidgets('each row as tall as its tallest card, every card in it '
      'stretched to it', (tester) async {
    await show(tester, 1236, [100, 140, 100, 90, 90, 90]);

    for (final index in [0, 1, 2]) {
      expect(box(tester, index).height, 140, reason: '$index');
    }
    for (final index in [3, 4, 5]) {
      expect(box(tester, index).height, 90, reason: '$index');
    }
  });

  testWidgets('a last row not full keeps its cards as wide', (tester) async {
    await show(tester, 1236, [100, 100, 100, 100]);

    expect(box(tester, 3).width, box(tester, 0).width);
    expect(box(tester, 3).left, box(tester, 0).left);

    await show(tester, 1236, [100]);
    expect(box(tester, 0).width, 404, reason: 'one card alone');
  });
}
