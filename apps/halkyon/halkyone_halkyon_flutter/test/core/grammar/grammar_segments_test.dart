import 'package:appflowy_editor/appflowy_editor.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_editor/halkyone_editor.dart';
import 'package:halkyone_halkyon_flutter/src/core/grammar/grammar_segments.dart';

void main() {
  test("are the document's paragraphs with text, nested ones too, each at "
      'its path; blank ones are left out', () {
    final document = Document(
      root: pageNode(
        children: [
          paragraphNode(text: 'Ein Fehler.'),
          paragraphNode(text: '   '),
          bulletedListNode(
            text: 'An item',
            children: [paragraphNode(text: 'Below it')],
          ),
        ],
      ),
    );

    expect(grammarSegmentsOf(document), const [
      GrammarSegment(path: [0], text: 'Ein Fehler.'),
      GrammarSegment(path: [2], text: 'An item'),
      GrammarSegment(path: [2, 0], text: 'Below it'),
    ]);
  });

  test('mask formulas and code as spaces of their length, so offsets stay '
      "the node's, and what touches them is the masking's", () {
    final document = Document(
      root: pageNode(
        children: [
          paragraphNode(
            delta: Delta()
              ..insert('Take ')
              ..insert('x^2', attributes: {inlineMathKey: true})
              ..insert(' and ')
              ..insert('print()', attributes: {AppFlowyRichTextKeys.code: true})
              ..insert(' now'),
          ),
        ],
      ),
    );

    final segment = grammarSegmentsOf(document).single;

    expect(segment.text, 'Take     and         now');
    expect(segment.text.length, 'Take x^2 and print() now'.length);
    expect(segment.masked, [(5, 8), (13, 20)]);
    expect(segment.touchesMask(4, 6), isTrue);
    expect(segment.touchesMask(12, 13), isFalse);
    expect(segment.touchesMask(0, 4), isFalse);
    expect(segment.touchesMask(19, 24), isTrue);
  });
}
