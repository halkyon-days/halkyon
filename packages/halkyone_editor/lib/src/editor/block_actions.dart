import 'package:appflowy_editor/appflowy_editor.dart';
import 'package:halkyone_content/rich_text.dart';
import 'package:halkyone_editor/src/editor/code_block.dart';
import 'package:halkyone_editor/src/editor/editor_blocks.dart';

// Moving blocks and turning them into others, as Notion does (Halkyon's ADR
// 0076): on the blocks the selection touches, those nested in another of them
// going with it. Blocks in a table's cells are left be.

/// The blocks the selection of [state] touches, outermost alone, in their
/// order; none in a table.
List<Node> selectedBlocks(EditorState state) {
  final selection = state.selection;
  if (selection == null) {
    return const [];
  }
  final nodes = state.getNodesInSelection(selection.normalized);
  bool within(Node node, Node other) =>
      node.path.length > other.path.length &&
      node.path.sublist(0, other.path.length).equals(other.path);
  return [
    for (final node in nodes)
      if (!nodes.any((other) => within(node, other)) && !_inTable(node)) node,
  ];
}

bool _inTable(Node node) =>
    node.type == TableBlockKeys.type ||
    node.type == TableCellBlockKeys.type ||
    node.findParent((each) => each.type == TableBlockKeys.type) != null;

/// Whether [node] may be turned into another kind: it holds text, or code.
bool canTurn(Node node) => node.delta != null || node.type == codeBlockType;

/// Turns the blocks selected in [state] into [kind], their text and its
/// formats kept; into code, one block of their lines, in [codeLanguage].
/// Code turns into a block of [kind] for each of its lines. Whether any
/// turned.
Future<bool> turnInto(
  EditorState state,
  BlockKind kind, {
  String? codeLanguage,
}) async {
  final selection = state.selection;
  final blocks = selectedBlocks(state).where(canTurn).toList();
  if (selection == null || blocks.isEmpty) {
    return false;
  }
  final transaction = state.transaction;
  if (kind.type == codeBlockType) {
    final first = blocks.first.path;
    final code = codeNode((
      text: [for (final block in blocks) textOfNode(block)!].join('\n'),
      language: codeLanguage,
    ));
    final after = [
      for (final block in blocks)
        for (final child in block.children) child.deepCopy(),
    ];
    // From the last, so the paths before stay as they are.
    blocks.reversed.forEach(transaction.deleteAt);
    transaction
      ..insertAt(first, [code])
      ..insertAt(first.next, after)
      ..afterSelection = Selection.collapsed(Position(path: first));
    await state.apply(transaction);
    return true;
  }
  var lifted = false;
  for (final block in blocks.reversed) {
    final path = block.path;
    final children = [for (final child in block.children) child.deepCopy()];
    final List<Node> made;
    if (block.type == codeBlockType) {
      made = [
        for (final line in textOfNode(block)!.split('\n'))
          _ofKind(kind, Delta()..insert(line), const []),
      ];
    } else {
      made = [_ofKind(kind, block.delta!, kind.nests ? children : const [])];
    }
    transaction
      ..deleteAt(block)
      ..insertAt(path, made);
    if (!kind.nests && children.isNotEmpty) {
      transaction.insertAt(path.next, children);
      lifted = true;
    }
  }
  final turnedCode = blocks.any((block) => block.type == codeBlockType);
  transaction.afterSelection = lifted || turnedCode
      ? Selection.collapsed(Position(path: blocks.first.path))
      : selection;
  await state.apply(transaction);
  return true;
}

Node _ofKind(BlockKind kind, Delta delta, List<Node> children) => Node(
  type: kind.type,
  attributes: {...kind.attributes, blockComponentDelta: delta.toJson()},
  children: children,
);

/// [path] with its part at [depth] moved by [by]: where a position inside a
/// block moved among its siblings ends up.
Path _shifted(Path path, int depth, int by) => [
  ...path.sublist(0, depth),
  path[depth] + by,
  ...path.sublist(depth + 1),
];

/// [selection] with each position inside one of [blocks] moved by [by]
/// among their siblings.
Selection _following(Selection selection, List<Node> blocks, int by) {
  final depth = blocks.first.path.length - 1;
  Position moved(Position position) =>
      blocks.any(
        (block) =>
            position.path.length > depth &&
            position.path.sublist(0, depth + 1).equals(block.path),
      )
      ? Position(
          path: _shifted(position.path, depth, by),
          offset: position.offset,
        )
      : position;
  return Selection(start: moved(selection.start), end: moved(selection.end));
}

/// The blocks selected in [state] that share the first's parent: what moves
/// and is copied together.
List<Node> _siblings(EditorState state) {
  final blocks = selectedBlocks(state);
  if (blocks.isEmpty) {
    return const [];
  }
  return [
    for (final block in blocks)
      if (block.parent == blocks.first.parent) block,
  ];
}

/// Copies the blocks selected in [state], with what is nested in them,
/// after them; the selection goes along to the copies.
Future<bool> duplicateBlocks(EditorState state) async {
  final selection = state.selection;
  final blocks = _siblings(state);
  if (selection == null || blocks.isEmpty) {
    return false;
  }
  final transaction = state.transaction
    ..insertAt(blocks.last.path.next, [
      for (final block in blocks) block.deepCopy(),
    ])
    ..afterSelection = _following(selection, blocks, blocks.length);
  await state.apply(transaction);
  return true;
}

/// Moves the blocks selected in [state] past the block before them ([up])
/// or after them; at the first or last within another block, out of it,
/// before or after it. The selection goes along. Whether they moved.
Future<bool> moveBlocks(EditorState state, {required bool up}) async {
  final selection = state.selection;
  final blocks = _siblings(state);
  if (selection == null || blocks.isEmpty) {
    return false;
  }
  final depth = blocks.first.path.length - 1;
  final transaction = state.transaction;
  final neighbour = up ? blocks.first.previous : blocks.last.next;
  if (neighbour != null) {
    // The neighbour goes to the other side of them.
    transaction
      ..deleteAt(neighbour)
      ..insertAt(up ? blocks.last.path : blocks.first.path, [
        neighbour.deepCopy(),
      ])
      ..afterSelection = _following(selection, blocks, up ? -1 : 1);
    await state.apply(transaction);
    return true;
  }
  final parent = blocks.first.parent;
  if (parent == null || parent.path.isEmpty || _inTable(parent)) {
    return false;
  }
  // Out of the parent, before or after it.
  final to = up ? parent.path : parent.path.next;
  blocks.reversed.forEach(transaction.deleteAt);
  transaction.insertAt(to, [for (final block in blocks) block.deepCopy()]);
  Position moved(Position position) {
    final index = blocks.indexWhere(
      (block) =>
          position.path.length > depth &&
          position.path.sublist(0, depth + 1).equals(block.path),
    );
    if (index < 0) {
      return position;
    }
    return Position(
      path: [
        ...to.sublist(0, to.length - 1),
        to.last + index,
        ...position.path.sublist(depth + 1),
      ],
      offset: position.offset,
    );
  }

  transaction.afterSelection = Selection(
    start: moved(selection.start),
    end: moved(selection.end),
  );
  await state.apply(transaction);
  return true;
}

/// Takes the blocks selected in [state] away; the caret goes to the end of
/// the block before them, else to the start of the one after. A document
/// left empty gets an empty line.
Future<bool> deleteBlocks(EditorState state) async {
  final blocks = _siblings(state);
  if (blocks.isEmpty) {
    return false;
  }
  final before = blocks.first.previous;
  final first = blocks.first.path;
  final transaction = state.transaction;
  blocks.reversed.forEach(transaction.deleteAt);
  if (before != null) {
    transaction.afterSelection = Selection.collapsed(
      Position(path: before.path, offset: before.delta?.length ?? 0),
    );
  } else if (blocks.last.next != null) {
    transaction.afterSelection = Selection.collapsed(Position(path: first));
  } else if (blocks.first.parent case final parent?
      when parent.path.isNotEmpty) {
    transaction.afterSelection = Selection.collapsed(
      Position(path: parent.path, offset: parent.delta?.length ?? 0),
    );
  } else {
    transaction
      ..insertAt(first, [paragraphNode()])
      ..afterSelection = Selection.collapsed(Position(path: first));
  }
  await state.apply(transaction);
  return true;
}

/// Operations in the order they apply, each path in the document as the one
/// before leaves it: appflowy's own helpers read every path in the document
/// as it was before the transaction.
extension on Transaction {
  void deleteAt(Node node) =>
      add(DeleteOperation(node.path, [node]), transform: false);

  void insertAt(Path path, List<Node> nodes) {
    if (nodes.isNotEmpty) {
      add(InsertOperation(path, nodes), transform: false);
    }
  }
}

/// Moves [node], with what is nested in it, before [target] or [after] it,
/// as a block dragged and dropped there (Halkyon's ADR 0076, D1): into a list
/// where [target] is nested in one. Never into [node] itself. The caret goes
/// to it.
Future<bool> moveBlockTo(
  EditorState state,
  Node node,
  Node target, {
  bool after = false,
}) async {
  if (target == node || node.path.isAncestorOf(target.path)) {
    return false;
  }
  final to = after ? target.path.next : target.path;
  if (to.equals(node.path) || to.equals(node.path.next)) {
    return true;
  }
  // appflowy's moveNode reads both paths in the document as it was.
  final landed = transformPath(node.path, to, -1);
  final transaction = state.transaction
    ..moveNode(to, node)
    ..afterSelection = Selection.collapsed(Position(path: landed));
  await state.apply(transaction);
  return true;
}
