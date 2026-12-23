import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';

/// A row of `leading` (tabs, a title) and, at its end, the first of
/// `levels` that leaves `leading` all the width it would take: the levels
/// are the same tools from the widest (every button with its label) to
/// the narrowest (all of them in a ⋮ menu), so where room runs short the
/// tools fold one by one rather than cutting `leading` off. `leading`
/// takes what the level chosen leaves, its natural width at most; the
/// level stands at the row's end. Only the level chosen shows; the others
/// are kept, unseen, untouchable and passed over by Tab, so their state
/// stays.
// Not const: no constant can ask whether a list is empty.
// ignore: prefer_const_constructors_in_immutables
class CollapsingRow({
  required final Widget leading,
  required final List<Widget> levels,
  super.key,
}) extends StatefulWidget {
  this : assert(levels.isNotEmpty, 'There is always a level to choose');

  @override
  State<CollapsingRow> createState() => _CollapsingRowState();
}

class _CollapsingRowState() extends State<CollapsingRow> {
  /// The level shown, once laid out.
  int? _chosen;

  /// Takes the level chosen after the frame: it is known as the row is laid
  /// out, too late to build anew in that frame.
  void _onChosen(int chosen) {
    if (chosen == _chosen) {
      return;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && chosen != _chosen) {
        setState(() => _chosen = chosen);
      }
    });
  }

  @override
  Widget build(BuildContext context) => _Levels(
    onChosen: _onChosen,
    leading: widget.leading,
    levels: [
      for (final (index, level) in widget.levels.indexed)
        ExcludeFocus(excluding: index != _chosen, child: level),
    ],
  );
}

// Not const: its children are a list made of the leading child and the
// levels.
// ignore: prefer_const_constructors_in_immutables
class _Levels({
  required final ValueChanged<int> onChosen,
  required Widget leading,
  required List<Widget> levels,
}) extends MultiChildRenderObjectWidget {
  this : super(children: [leading, ...levels]);

  @override
  RenderObject createRenderObject(BuildContext context) =>
      RenderCollapsingRow()..onChosen = onChosen;

  @override
  void updateRenderObject(
    BuildContext context,
    RenderCollapsingRow renderObject,
  ) => renderObject.onChosen = onChosen;
}

/// Lays out a [CollapsingRow]: its first child the leading one, the rest
/// the levels, widest first.
class RenderCollapsingRow()
    extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, _RowParentData>,
        RenderBoxContainerDefaultsMixin<RenderBox, _RowParentData> {
  /// The level shown, by its index among the levels.
  @visibleForTesting
  int chosen = 0;

  /// Called with the level shown whenever it is laid out.
  ValueChanged<int>? onChosen;

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! _RowParentData) {
      child.parentData = _RowParentData();
    }
  }

  List<RenderBox> get _children => getChildrenAsList();

  RenderBox get _leading => _children.first;

  List<RenderBox> get _levels => _children.sublist(1);

  /// The widest level leaving the leading child its natural width in
  /// [width]; the narrowest when none does.
  int _choose(double width) {
    final need = _leading.getMaxIntrinsicWidth(double.infinity);
    final levels = _levels;
    for (final (index, level) in levels.indexed) {
      if (need + level.getMaxIntrinsicWidth(double.infinity) <= width) {
        return index;
      }
    }
    return levels.length - 1;
  }

  @override
  double computeMinIntrinsicWidth(double height) =>
      _levels.last.getMinIntrinsicWidth(height);

  @override
  double computeMaxIntrinsicWidth(double height) =>
      _leading.getMaxIntrinsicWidth(height) +
      _levels.first.getMaxIntrinsicWidth(height);

  @override
  double computeMinIntrinsicHeight(double width) => _children.fold(
    0,
    (most, child) => math.max(most, child.getMinIntrinsicHeight(width)),
  );

  @override
  double computeMaxIntrinsicHeight(double width) => _children.fold(
    0,
    (most, child) => math.max(most, child.getMaxIntrinsicHeight(width)),
  );

  @override
  Size computeDryLayout(BoxConstraints constraints) {
    final width = constraints.maxWidth;
    final level = _levels[_choose(width)].getDryLayout(
      BoxConstraints(maxHeight: constraints.maxHeight),
    );
    final leading = _leading.getDryLayout(
      BoxConstraints(
        maxWidth: math.max(0, width - level.width),
        maxHeight: constraints.maxHeight,
      ),
    );
    return constraints.constrain(
      Size(width, math.max(level.height, leading.height)),
    );
  }

  @override
  void performLayout() {
    final width = constraints.maxWidth;
    chosen = _choose(width);
    onChosen?.call(chosen);
    final levels = _levels;
    for (final (index, level) in levels.indexed) {
      level.layout(
        index == chosen
            ? BoxConstraints(maxHeight: constraints.maxHeight)
            : BoxConstraints.tight(Size.zero),
        parentUsesSize: true,
      );
    }
    final level = levels[chosen];
    final leading = _leading
      ..layout(
        BoxConstraints(
          maxWidth: math.max(0, width - level.size.width),
          maxHeight: constraints.maxHeight,
        ),
        parentUsesSize: true,
      );
    size = constraints.constrain(
      Size(width, math.max(level.size.height, leading.size.height)),
    );
    (leading.parentData! as _RowParentData).offset = Offset(
      0,
      (size.height - leading.size.height) / 2,
    );
    (level.parentData! as _RowParentData).offset = Offset(
      size.width - level.size.width,
      (size.height - level.size.height) / 2,
    );
  }

  /// The children that show: the leading one and the level chosen.
  Iterable<RenderBox> get _shown => [_leading, _levels[chosen]];

  @override
  void paint(PaintingContext context, Offset offset) {
    for (final child in _shown) {
      context.paintChild(
        child,
        (child.parentData! as _RowParentData).offset + offset,
      );
    }
  }

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) {
    for (final child in _shown.toList().reversed) {
      final offset = (child.parentData! as _RowParentData).offset;
      if (result.addWithPaintOffset(
        offset: offset,
        position: position,
        hitTest: (result, transformed) =>
            child.hitTest(result, position: transformed),
      )) {
        return true;
      }
    }
    return false;
  }

  @override
  void visitChildrenForSemantics(RenderObjectVisitor visitor) =>
      _shown.forEach(visitor);
}

class _RowParentData() extends ContainerBoxParentData<RenderBox>;
