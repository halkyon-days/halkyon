import 'package:material_ui/material_ui.dart';

/// [child] in the middle of the room a scrolling list leaves below what
/// comes before it, inside [padding]: what a list shows in place of its rows
/// while they load, or when there are none.
///
/// The padding sits inside the room rather than around it, as a
/// [SliverPadding] would put its bottom below the screen's edge.
class const SliverCentered({
  /// What it shows.
  required final Widget child,

  /// The space kept clear around the room, e.g. for a bar over the list's
  /// bottom.
  final EdgeInsets padding = EdgeInsets.zero,

  /// Where in the room it stands: in the middle, or at the top where
  /// messages of different heights should start alike.
  final AlignmentGeometry alignment = Alignment.center,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => SliverFillRemaining(
    hasScrollBody: false,
    child: Padding(
      padding: padding,
      child: Align(alignment: alignment, child: child),
    ),
  );
}
