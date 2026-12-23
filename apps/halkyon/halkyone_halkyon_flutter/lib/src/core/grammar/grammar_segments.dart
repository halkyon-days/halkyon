import 'package:appflowy_editor/appflowy_editor.dart';
import 'package:equatable/equatable.dart';
import 'package:halkyone_editor/halkyone_editor.dart';

/// A paragraph to check (ADR 0024): the text of the node at [path], so what
/// is found at an offset of [text] is at that offset of the node. The
/// editor's nodes are checked one at a time for that: a whole document
/// would need its offsets mapped back, and a match could span two nodes.
final class const GrammarSegment({
  /// The node's path in the document.
  required final Path path,

  /// The node's text, what isn't prose ([masked]) as spaces of its length.
  required final String text,

  /// Where [text] holds spaces in place of a formula or code, from start to
  /// past the end.
  final List<(int, int)> masked = const [],
}) with Equatable {
  /// Whether [start] to [end] touches what was masked: what is found there
  /// is the masking's (the spaces), not the writer's.
  bool touchesMask(int start, int end) =>
      masked.any((range) => start < range.$2 && end > range.$1);

  @override
  List<Object?> get props => [path, text, masked];
}

/// The paragraphs of [document] to check, in its order: every node with
/// text that isn't blank, nested ones too. Formulas within lines (their
/// LaTeX) and code are masked: a checker reads them as broken prose.
List<GrammarSegment> grammarSegmentsOf(Document document) {
  final segments = <GrammarSegment>[];
  void walk(Node parent) {
    for (final node in parent.children) {
      if (node.delta case final delta?) {
        final text = StringBuffer();
        final masked = <(int, int)>[];
        for (final operation in delta.whereType<TextInsert>()) {
          final attributes = operation.attributes;
          if (attributes?[inlineMathKey] == true ||
              attributes?[AppFlowyRichTextKeys.code] == true) {
            masked.add((text.length, text.length + operation.text.length));
            text.write(' ' * operation.text.length);
          } else {
            text.write(operation.text);
          }
        }
        final written = text.toString();
        if (written.trim().isNotEmpty) {
          segments.add(
            GrammarSegment(path: node.path, text: written, masked: masked),
          );
        }
      }
      walk(node);
    }
  }

  walk(document.root);
  return segments;
}
