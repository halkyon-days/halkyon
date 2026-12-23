import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:material_ui/material_ui.dart';

import '../support/test_app.dart';

/// The wordmark stays centred wherever it is laid out wider than itself, as
/// the first start lays it, in a column stretched to 400 dp.
void main() {
  for (final alone in [false, true]) {
    testWidgets('centred in a stretched column (alone: $alone)', (
      tester,
    ) async {
      await tester.pumpWidget(
        testApp(
          Center(
            child: SizedBox(
              width: 400,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  BrandWordmark(product: 'Halkyon', alone: alone),
                  // The first start's subtitle below it.
                  const Text('Choose the instance.'),
                ],
              ),
            ),
          ),
        ),
      );

      final column = tester.getRect(find.byType(Column).first);
      final word = tester.getRect(find.text('Halkyon').last);
      // The text itself, not the box it fills: where its glyphs start.
      final paragraph = tester.renderObject<RenderParagraph>(
        find.text('Halkyon').last,
      );
      final glyphs = paragraph.getBoxesForSelection(
        const TextSelection(baseOffset: 0, extentOffset: 7),
      );
      final left = word.left + glyphs.first.left;
      final right = word.left + glyphs.last.right;

      expect(left - column.left, closeTo(column.right - right, 1));
    });
  }
}
