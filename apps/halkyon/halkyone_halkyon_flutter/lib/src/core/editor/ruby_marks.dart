import 'package:halkyone_editor/halkyone_editor.dart';

// What content says of its readings (text above, `rubyKey`), in pure Dart
// for the models; the editor draws them (ruby.dart).

/// The key a paragraph's data marks readings with that no one wrote or
/// checked: Tatoeba's made by MeCab, or its automatic pinyin (decided
/// 9 Nov 2026).
const rubyUnreviewedKey = 'rubyUnreviewed';

/// The blocks of [content], and the blocks within them.
Iterable<Map<Object?, Object?>> _blocksOf(RichContent content) sync* {
  Iterable<Map<Object?, Object?>> walk(Object? node) sync* {
    if (node is! Map) {
      return;
    }
    yield node;
    for (final child in node['children'] as List? ?? const []) {
      yield* walk(child);
    }
  }

  yield* walk(content.editorJson['document']);
}

/// The readings over text in [content], in order.
Iterable<String> readingsOf(RichContent content) sync* {
  for (final block in _blocksOf(content)) {
    if (block['data'] case {'delta': final List<Object?> delta}) {
      for (final op in delta) {
        if (op case {'attributes': {rubyKey: final String reading}}
            when reading.isNotEmpty) {
          yield reading;
        }
      }
    }
  }
}

/// Whether [content] has text with a reading over it.
bool hasReadings(RichContent content) => readingsOf(content).isNotEmpty;

/// Whether [content] holds readings no one reviewed ([rubyUnreviewedKey]).
bool readingsUnreviewed(RichContent content) => _blocksOf(
  content,
).any((block) => (block['data'] as Map?)?[rubyUnreviewedKey] == true);
