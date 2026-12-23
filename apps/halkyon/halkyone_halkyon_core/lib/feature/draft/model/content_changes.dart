import 'dart:convert';

import 'package:halkyone_content/rich_text.dart';

/// The attribute marking what a suggestion does to a run of text, or to a
/// block without text (in its `data`), in content [markChanges] made:
/// [suggestionAdded] or [suggestionRemoved]. Content as people write it
/// never holds it.
const suggestionKey = 'suggestion';

/// Added by the suggestion: shown highlighted.
const suggestionAdded = 'added';

/// Removed by the suggestion: shown struck through.
const suggestionRemoved = 'removed';

/// The type of the block [markChanges] puts where a suggestion replaces an
/// image with another: its `data` holds the two images' own, under `now`
/// and `proposed`, to be compared as one picture, dragged across.
const imageChangeBlockType = 'suggestion_image';

/// [proposed] with what it changes in [now] marked in place, as Google
/// Docs' suggesting mode marks it (Halkyon's ADR 0065, D17): the words it
/// removes kept, struck through ([suggestionRemoved]), before the words
/// it puts in their place ([suggestionAdded]); whole words, and single
/// characters in Japanese and Chinese, which separate no words. A block
/// added or removed is marked whole where it stands, one rewritten between
/// blocks left as they were by its words; formatting is kept, and a word
/// formatted otherwise is a change.
RichContent markChanges({
  required RichContent now,
  required RichContent proposed,
}) => RichContent(
  {
    ...proposed.editorJson,
    'document': {
      ..._documentOf(proposed),
      'children': _markBlocks(_blocksOf(now), _blocksOf(proposed)),
    },
  },
  formatVersion: proposed.formatVersion,
);

/// Whether [proposed] changes anything in [now].
bool hasChanges({required RichContent now, required RichContent proposed}) =>
    _key(_blocksOf(now)) != _key(_blocksOf(proposed));

/// [proposed], a plain text such as a title, in runs: each its text and
/// what the suggestion does to it, null where it leaves it, as
/// [markChanges] marks rich text.
List<(String, String?)> textChanges(String now, String proposed) => [
  for (final run in _diff(
    [for (final token in _tokens(now)) _Token(token, null)],
    [for (final token in _tokens(proposed)) _Token(token, null)],
  ))
    (run.tokens.map((token) => token.text).join(), run.kind),
];

Map<String, Object?> _documentOf(RichContent content) =>
    switch (content.editorJson['document']) {
      final Map<String, Object?> document => document,
      _ => const {'type': 'page'},
    };

List<Map<String, Object?>> _blocksOf(RichContent content) =>
    _childrenOf(_documentOf(content));

List<Map<String, Object?>> _childrenOf(Map<String, Object?> block) => [
  for (final child in switch (block['children']) {
    final List<Object?> children => children,
    _ => const <Object?>[],
  })
    if (child case final Map<String, Object?> map) map,
];

/// [blocks] in a form that is equal for equal blocks, whatever order their
/// maps' keys came in.
String _key(Object? blocks) => jsonEncode(_canonical(blocks));

Object? _canonical(Object? value) => switch (value) {
  final Map<Object?, Object?> map => {
    for (final key in map.keys.map((key) => '$key').toList()..sort())
      key: _canonical(map[key]),
  },
  final List<Object?> list => [for (final item in list) _canonical(item)],
  _ => value,
};

List<Map<String, Object?>> _markBlocks(
  List<Map<String, Object?>> now,
  List<Map<String, Object?>> proposed,
) {
  final nowKeys = [for (final block in now) _key(block)];
  final proposedKeys = [for (final block in proposed) _key(block)];
  final marked = <Map<String, Object?>>[];
  var removed = <Map<String, Object?>>[];
  var added = <Map<String, Object?>>[];
  void flush() {
    marked.addAll(_markGap(removed, added));
    removed = [];
    added = [];
  }

  for (final run in _diff(
    [for (final (i, key) in nowKeys.indexed) _Token(key, null, i)],
    [for (final (i, key) in proposedKeys.indexed) _Token(key, null, i)],
  )) {
    switch (run.kind) {
      case null:
        flush();
        marked.addAll([for (final token in run.tokens) proposed[token.index]]);
      case suggestionRemoved:
        removed.addAll([for (final token in run.tokens) now[token.index]]);
      case _:
        added.addAll([for (final token in run.tokens) proposed[token.index]]);
    }
  }
  flush();
  return marked;
}

/// Blocks [removed] where [added] stand, between blocks left as they were:
/// each one rewritten (the same type, with text on both sides) marked by
/// its words, the rest whole, what is removed first.
List<Map<String, Object?>> _markGap(
  List<Map<String, Object?>> removed,
  List<Map<String, Object?>> added,
) {
  final paired = removed.length < added.length ? removed.length : added.length;
  final marked = <Map<String, Object?>>[];
  final leftRemoved = <Map<String, Object?>>[];
  final leftAdded = <Map<String, Object?>>[];
  for (var i = 0; i < paired; i++) {
    final before = removed[i];
    final after = added[i];
    if (before['type'] == 'image' && after['type'] == 'image') {
      marked.add({
        'type': imageChangeBlockType,
        'data': {'now': before['data'], 'proposed': after['data']},
      });
    } else if (before['type'] == after['type'] &&
        _deltaOf(before) != null &&
        _deltaOf(after) != null) {
      marked.add({
        ...after,
        'data': {
          ...?(after['data'] as Map<String, Object?>?),
          'delta': _markDelta(_deltaOf(before)!, _deltaOf(after)!),
        },
        if (after.containsKey('children') || before.containsKey('children'))
          'children': _markBlocks(_childrenOf(before), _childrenOf(after)),
      });
    } else {
      leftRemoved.add(before);
      leftAdded.add(after);
    }
  }
  return [
    ...marked,
    for (final block in [...leftRemoved, ...removed.skip(paired)])
      _markWhole(block, suggestionRemoved),
    for (final block in [...leftAdded, ...added.skip(paired)])
      _markWhole(block, suggestionAdded),
  ];
}

List<Map<String, Object?>>? _deltaOf(Map<String, Object?> block) =>
    switch (block['data']) {
      {'delta': final List<Object?> delta} => [
        for (final op in delta)
          if (op case final Map<String, Object?> map) map,
      ],
      _ => null,
    };

/// [block] and what is inside it marked [kind] whole: its text, or the
/// block itself where it has none.
Map<String, Object?> _markWhole(Map<String, Object?> block, String kind) {
  final data = block['data'] as Map<String, Object?>? ?? const {};
  final delta = _deltaOf(block);
  return {
    ...block,
    'data': {
      ...data,
      if (delta != null && delta.isNotEmpty)
        'delta': [for (final op in delta) _withKind(op, kind)]
      else
        suggestionKey: kind,
    },
    if (block.containsKey('children'))
      'children': [
        for (final child in _childrenOf(block)) _markWhole(child, kind),
      ],
  };
}

Map<String, Object?> _withKind(Map<String, Object?> op, String? kind) {
  final attributes = {
    ...?(op['attributes'] as Map<String, Object?>?),
    suggestionKey: ?kind,
  };
  return {
    'insert': op['insert'],
    if (attributes.isNotEmpty) 'attributes': attributes,
  };
}

/// A word, a space, a sign, or a character of a script without spaces,
/// with the formatting it has.
///
/// Its index is where a block stands among its own side's, apart from
/// its key, so that blocks alike stay apart.
final class const _Token(
  final String text,
  final Map<String, Object?>? attributes, [
  final int index = -1,
]) {
  String get key => switch (attributes) {
    final attributes? when attributes.isNotEmpty =>
      '$text\u0000${_key(attributes)}',
    _ => text,
  };
}

/// A run of tokens the suggestion leaves (its kind null), removes or adds.
typedef _Run = ({String? kind, List<_Token> tokens});

List<Map<String, Object?>> _markDelta(
  List<Map<String, Object?>> now,
  List<Map<String, Object?>> proposed,
) {
  List<_Token> tokensOf(List<Map<String, Object?>> delta) => [
    for (final op in delta)
      if (op['insert'] case final String text)
        for (final token in _tokens(text))
          _Token(token, op['attributes'] as Map<String, Object?>?),
  ];
  final ops = <Map<String, Object?>>[];
  for (final run in _diff(tokensOf(now), tokensOf(proposed))) {
    for (final token in run.tokens) {
      final op = _withKind({
        'insert': token.text,
        'attributes': ?token.attributes,
      }, run.kind);
      // Runs of the same formatting and mark go together.
      if (ops.isNotEmpty &&
          _key(ops.last['attributes']) == _key(op['attributes'])) {
        ops.last = {
          ...ops.last,
          'insert': '${ops.last['insert']}${op['insert']}',
        };
      } else {
        ops.add(op);
      }
    }
  }
  return ops;
}

final _tokenPattern = RegExp(
  r'[\p{Script=Han}\p{Script=Hiragana}\p{Script=Katakana}]'
  r'|(?:(?![\p{Script=Han}\p{Script=Hiragana}\p{Script=Katakana}])'
  r"[\p{L}\p{N}\p{M}_'’])+"
  r'|\s+'
  '|.',
  unicode: true,
  dotAll: true,
);

List<String> _tokens(String text) => [
  for (final match in _tokenPattern.allMatches(text)) match[0]!,
];

/// Beyond this many comparisons a text is taken as removed and added
/// whole, rather than compared word by word.
const _comparisonsAtMost = 4000000;

/// [now] into [proposed] as runs: the longest common subsequence of their
/// tokens left as it is, the rest removed and added, what is removed
/// first; a run beginning with a space moved to begin with a word.
List<_Run> _diff(List<_Token> now, List<_Token> proposed) {
  var start = 0;
  while (start < now.length &&
      start < proposed.length &&
      now[start].key == proposed[start].key) {
    start++;
  }
  var end = 0;
  while (end < now.length - start &&
      end < proposed.length - start &&
      now[now.length - 1 - end].key ==
          proposed[proposed.length - 1 - end].key) {
    end++;
  }
  final a = now.sublist(start, now.length - end);
  final b = proposed.sublist(start, proposed.length - end);
  final middle = <_Run>[];
  if (a.length * b.length > _comparisonsAtMost) {
    middle.addAll([
      if (a.isNotEmpty) (kind: suggestionRemoved, tokens: a),
      if (b.isNotEmpty) (kind: suggestionAdded, tokens: b),
    ]);
  } else {
    // The length of the longest common subsequence of a[i..] and b[j..].
    final width = b.length + 1;
    final lengths = List.filled((a.length + 1) * width, 0);
    for (var i = a.length - 1; i >= 0; i--) {
      for (var j = b.length - 1; j >= 0; j--) {
        lengths[i * width + j] = a[i].key == b[j].key
            ? lengths[(i + 1) * width + j + 1] + 1
            : _max(lengths[(i + 1) * width + j], lengths[i * width + j + 1]);
      }
    }
    var i = 0;
    var j = 0;
    void add(String? kind, _Token token) {
      if (middle.isNotEmpty && middle.last.kind == kind) {
        middle.last.tokens.add(token);
      } else {
        middle.add((kind: kind, tokens: [token]));
      }
    }

    while (i < a.length || j < b.length) {
      if (i < a.length && j < b.length && a[i].key == b[j].key) {
        add(null, b[j]);
        i++;
        j++;
      } else if (j >= b.length ||
          (i < a.length &&
              lengths[(i + 1) * width + j] >= lengths[i * width + j + 1])) {
        add(suggestionRemoved, a[i]);
        i++;
      } else {
        add(suggestionAdded, b[j]);
        j++;
      }
    }
    _removedFirst(middle);
  }
  final runs = <_Run>[
    if (start > 0) (kind: null, tokens: proposed.sublist(0, start)),
    ...middle,
    if (end > 0) (kind: null, tokens: proposed.sublist(proposed.length - end)),
  ];
  return _wordsFirst(_joined(runs));
}

int _max(int a, int b) => a > b ? a : b;

/// [runs] with each change's removed tokens before its added ones, as a
/// change reads: the old words struck, then the new.
void _removedFirst(List<_Run> runs) {
  for (var i = 0; i + 1 < runs.length; i++) {
    if (runs[i].kind == suggestionAdded &&
        runs[i + 1].kind == suggestionRemoved) {
      final added = runs[i];
      runs[i] = runs[i + 1];
      runs[i + 1] = added;
      i = i > 0 ? i - 2 : -1;
    }
  }
}

/// [runs] with neighbours of the same kind joined.
List<_Run> _joined(List<_Run> runs) {
  final joined = <_Run>[];
  for (final run in runs) {
    if (run.tokens.isEmpty) {
      continue;
    }
    if (joined.isNotEmpty && joined.last.kind == run.kind) {
      joined.last.tokens.addAll(run.tokens);
    } else {
      joined.add((kind: run.kind, tokens: [...run.tokens]));
    }
  }
  return joined;
}

/// [runs] with a change that begins with a space, after unchanged text
/// ending in the same space, moved back by it, so it begins with its word
/// and the space before it stays unchanged: "The | Flutter |app" rather
/// than "The| Flutter| app".
List<_Run> _wordsFirst(List<_Run> runs) {
  for (var i = 1; i < runs.length; i++) {
    final before = runs[i - 1];
    final change = runs[i];
    if (before.kind != null ||
        change.kind == null ||
        change.tokens.length < 2 ||
        change.tokens.first.text.trim().isNotEmpty ||
        before.tokens.last.key != change.tokens.last.key) {
      continue;
    }
    final last = change.tokens.removeLast();
    change.tokens.insert(0, before.tokens.removeLast());
    if (i + 1 < runs.length && runs[i + 1].kind == null) {
      runs[i + 1].tokens.insert(0, last);
    } else {
      runs.insert(i + 1, (kind: null, tokens: [last]));
    }
  }
  return _joined(runs);
}
