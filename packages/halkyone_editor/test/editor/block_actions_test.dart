import 'package:appflowy_editor/appflowy_editor.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:halkyone_editor/halkyone_editor.dart';

Map<String, Object?> _text(
  String type,
  String text, {
  Map<String, Object?> data = const {},
  List<Map<String, Object?>> children = const [],
}) => {
  'type': type,
  'data': {
    ...data,
    'delta': [
      if (text.isNotEmpty) {'insert': text},
    ],
  },
  if (children.isNotEmpty) 'children': children,
};

EditorState _state(List<Map<String, Object?>> blocks) => EditorState(
  document: Document.fromJson({
    'document': {'type': 'page', 'children': blocks},
  }),
);

/// Each block below the page: its type, its text or code, and its
/// children's, in order.
List<Object> _blocks(Node node) => [
  for (final child in node.children)
    (
      child.type,
      child.attributes['level'] ?? child.attributes[codeLanguageKey],
      textOfNode(child) ?? '',
      _blocks(child),
    ),
];

const _none = <Object>[];

/// Records compare the lists in them by identity: as text, then.
void _expectBlocks(EditorState state, List<Object> expected) =>
    expect('${_blocks(state.document.root)}', '$expected');

List<String> texts(EditorState state) => [
  for (final node in state.document.root.children) textOfNode(node)!,
];

BlockKind _kind(String type) =>
    basicBlocks.kinds.singleWhere((kind) => kind.type == type);

/// Moving blocks and turning them into others, as Notion does (Halkyon's
/// ADR 0076).
void main() {
  group('Turn into (D2)', () {
    test('keeps the text and its formats, and the caret', () async {
      final state = _state([
        {
          'type': 'paragraph',
          'data': {
            'delta': [
              {
                'insert': 'Go ',
                'attributes': {'bold': true},
              },
              {'insert': 'tour'},
            ],
          },
        },
      ])..selection = Selection.collapsed(Position(path: [0], offset: 4));

      await turnInto(
        state,
        basicBlocks.kinds.singleWhere(
          (kind) => kind.type == 'heading' && kind.attributes['level'] == 2,
        ),
      );

      final node = state.getNodeAtPath([0])!;
      expect(node.type, 'heading');
      expect(node.attributes['level'], 2);
      expect(node.delta!.toJson(), [
        {
          'insert': 'Go ',
          'attributes': {'bold': true},
        },
        {'insert': 'tour'},
      ]);
      expect(
        state.selection,
        Selection.collapsed(Position(path: [0], offset: 4)),
      );
    });

    test('a list keeps what is nested in it; a heading leaves it after '
        'itself', () async {
      final state = _state([
        _text('bulleted_list', 'Types', children: [_text('paragraph', 'int')]),
      ])..selection = Selection.collapsed(Position(path: [0]));

      await turnInto(state, _kind('numbered_list'));
      _expectBlocks(state, [
        ('numbered_list', null, 'Types', [('paragraph', null, 'int', _none)]),
      ]);

      await turnInto(
        state,
        basicBlocks.kinds.firstWhere((kind) => kind.type == 'heading'),
      );
      _expectBlocks(state, [
        ('heading', 1, 'Types', _none),
        ('paragraph', null, 'int', _none),
      ]);
    });

    test('turns every block selected; into code, one block of their '
        'lines', () async {
      final state =
          _state([
              _text('paragraph', 'x := 1'),
              _text('bulleted_list', 'fmt.Println(x)'),
              _text('paragraph', 'after'),
            ])
            ..selection = Selection(
              start: Position(path: [0]),
              end: Position(path: [1], offset: 3),
            );

      await turnInto(state, _kind(codeBlockType), codeLanguage: 'go');

      _expectBlocks(state, [
        (codeBlockType, 'go', 'x := 1\nfmt.Println(x)', _none),
        ('paragraph', null, 'after', _none),
      ]);
    });

    test('code turns into a block of the kind for each of its lines', () async {
      final state = _state([
        {
          'type': codeBlockType,
          'data': {codeTextKey: 'one\ntwo'},
        },
      ])..selection = Selection.collapsed(Position(path: [0]));

      await turnInto(state, _kind('bulleted_list'));

      _expectBlocks(state, [
        ('bulleted_list', null, 'one', _none),
        ('bulleted_list', null, 'two', _none),
      ]);
    });

    test(
      'a block holding no text, or a table cell, turns into nothing',
      () async {
        final state = _state([
          {'type': 'divider'},
        ])..selection = Selection.collapsed(Position(path: [0]));

        expect(await turnInto(state, _kind('quote')), isFalse);
        _expectBlocks(state, [('divider', null, '', _none)]);
      },
    );

    test("Notion's keys: 0 text, 1 to 3 headings, 4 to-do, 5 bulleted, 6 "
        'numbered, 8 code', () {
      expect(
        {
          for (final kind in basicBlocks.kinds)
            ?kind.key: (kind.type, kind.attributes['level']),
        },
        {
          0: ('paragraph', null),
          1: ('heading', 1),
          2: ('heading', 2),
          3: ('heading', 3),
          4: ('todo_list', null),
          5: ('bulleted_list', null),
          6: ('numbered_list', null),
          8: (codeBlockType, null),
        },
      );
    });
  });

  group('Duplicate (D1, D3)', () {
    test('copies the blocks selected, with what is nested in them, after '
        'them; the caret goes along', () async {
      final state = _state([
        _text('bulleted_list', 'a', children: [_text('paragraph', 'b')]),
        _text('paragraph', 'c'),
      ])..selection = Selection.collapsed(Position(path: [0], offset: 1));

      await duplicateBlocks(state);

      _expectBlocks(state, [
        ('bulleted_list', null, 'a', [('paragraph', null, 'b', _none)]),
        ('bulleted_list', null, 'a', [('paragraph', null, 'b', _none)]),
        ('paragraph', null, 'c', _none),
      ]);
      expect(
        state.selection,
        Selection.collapsed(Position(path: [1], offset: 1)),
      );
    });
  });

  group('Move up and down (D1, D3)', () {
    test('swaps the block with the one before or after it, the caret '
        'along', () async {
      final state = _state([
        _text('paragraph', 'a'),
        _text('paragraph', 'b'),
        _text('paragraph', 'c'),
      ])..selection = Selection.collapsed(Position(path: [1], offset: 1));

      await moveBlocks(state, up: true);
      expect(texts(state), ['b', 'a', 'c']);
      expect(
        state.selection,
        Selection.collapsed(Position(path: [0], offset: 1)),
      );

      await moveBlocks(state, up: false);
      await moveBlocks(state, up: false);
      expect(texts(state), ['a', 'c', 'b']);
      expect(
        state.selection,
        Selection.collapsed(Position(path: [2], offset: 1)),
      );
    });

    test('moves the blocks selected together', () async {
      final state =
          _state([
              _text('paragraph', 'a'),
              _text('paragraph', 'b'),
              _text('paragraph', 'c'),
            ])
            ..selection = Selection(
              start: Position(path: [1]),
              end: Position(path: [2], offset: 1),
            );

      await moveBlocks(state, up: true);

      expect(texts(state), ['b', 'c', 'a']);
    });

    test('at the first of a list, moves out of it, before it', () async {
      final state = _state([
        _text('paragraph', 'before'),
        _text('bulleted_list', 'a', children: [_text('paragraph', 'b')]),
      ])..selection = Selection.collapsed(Position(path: [1, 0]));

      await moveBlocks(state, up: true);

      _expectBlocks(state, [
        ('paragraph', null, 'before', _none),
        ('paragraph', null, 'b', _none),
        ('bulleted_list', null, 'a', _none),
      ]);
      expect(state.selection, Selection.collapsed(Position(path: [1])));
    });

    test('the first block of all stays', () async {
      final state = _state([_text('paragraph', 'a'), _text('paragraph', 'b')])
        ..selection = Selection.collapsed(Position(path: [0]));

      expect(await moveBlocks(state, up: true), isFalse);
      expect(texts(state), ['a', 'b']);
    });
  });

  group('Dragged (D1)', () {
    EditorState abc() => _state([
      _text('paragraph', 'a'),
      _text('bulleted_list', 'b', children: [_text('paragraph', 'b1')]),
      _text('paragraph', 'c'),
    ]);

    test('lands before or after the block it is dropped on, with what is '
        'nested in it, the caret on it', () async {
      final state = abc();
      final root = state.document.root;

      await moveBlockTo(state, root.children.elementAt(2), root.children.first);
      expect(texts(state), ['c', 'a', 'b']);
      expect(state.selection, Selection.collapsed(Position(path: [0])));

      await moveBlockTo(
        state,
        root.children.elementAt(2),
        root.children.first,
        after: true,
      );
      _expectBlocks(state, [
        ('paragraph', null, 'c', _none),
        ('bulleted_list', null, 'b', [('paragraph', null, 'b1', _none)]),
        ('paragraph', null, 'a', _none),
      ]);
      expect(state.selection, Selection.collapsed(Position(path: [1])));
    });

    test('dropped on a block nested in a list, goes into the list', () async {
      final state = abc();
      final root = state.document.root;

      await moveBlockTo(
        state,
        root.children.first,
        state.getNodeAtPath([1, 0])!,
        after: true,
      );

      _expectBlocks(state, [
        (
          'bulleted_list',
          null,
          'b',
          [('paragraph', null, 'b1', _none), ('paragraph', null, 'a', _none)],
        ),
        ('paragraph', null, 'c', _none),
      ]);
      expect(state.selection, Selection.collapsed(Position(path: [0, 1])));
    });

    test('never into itself', () async {
      final state = abc();

      expect(
        await moveBlockTo(
          state,
          state.getNodeAtPath([1])!,
          state.getNodeAtPath([1, 0])!,
        ),
        isFalse,
      );
      expect(texts(state), ['a', 'b', 'c']);
    });
  });

  group('Delete (D1)', () {
    test(
      'takes the blocks selected away, the caret to the block before',
      () async {
        final state = _state([
          _text('paragraph', 'a'),
          _text('paragraph', 'b'),
          _text('paragraph', 'c'),
        ])..selection = Selection.collapsed(Position(path: [1], offset: 1));

        await deleteBlocks(state);

        expect(texts(state), ['a', 'c']);
        expect(
          state.selection,
          Selection.collapsed(Position(path: [0], offset: 1)),
        );
      },
    );
  });
}
