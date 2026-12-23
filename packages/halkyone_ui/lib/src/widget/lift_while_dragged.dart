import 'package:material_ui/material_ui.dart';

/// How a row of a [SliverReorderableList] shows while it is dragged
/// elsewhere: rising onto a shadow, on a surface of its own, as Material's
/// own reorderable lists show it.
Widget liftWhileDragged(
  Widget child,
  int index,
  Animation<double> animation,
) => AnimatedBuilder(
  animation: animation,
  builder: (context, child) => Material(
    elevation: 6 * Curves.easeInOut.transform(animation.value),
    child: child,
  ),
  child: child,
);
