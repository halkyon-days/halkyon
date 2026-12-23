import 'package:flutter/widgets.dart';

/// Rows coming in one after another, top to bottom, as the open sidebar's
/// labels do: each fading in and sliding a little from the start, [step]
/// after the one above it, in [each]. At once without animations.
abstract final class Stagger() {
  /// Each row's start after the one above it.
  static const step = Duration(milliseconds: 40);

  /// How long each row takes.
  static const each = Duration(milliseconds: 200);

  /// How long [count] rows take, the last starting after all above it.
  static Duration total(int count) => each + step * count;

  /// Row [index]'s share of [parent], running for [total] ([Stagger.total]
  /// of the rows it brings in).
  static Animation<double> row(
    Animation<double> parent,
    int index, {
    required Duration total,
  }) {
    final whole = total.inMilliseconds;
    final start = ((step * index).inMilliseconds / whole).clamp(0.0, 1.0);
    return CurvedAnimation(
      parent: parent,
      curve: Interval(
        start,
        (start + each.inMilliseconds / whole).clamp(0, 1),
        curve: Curves.easeOutCubic,
      ),
    );
  }
}

/// [child] fading in as [animation] runs, sliding from a little before its
/// place (8 % of its width).
class const StaggeredRowTransition({
  required final Animation<double> animation,
  required final Widget child,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => FadeTransition(
    opacity: animation,
    child: SlideTransition(
      position: Tween(
        begin: const Offset(-0.08, 0),
        end: Offset.zero,
      ).animate(animation),
      child: child,
    ),
  );
}

/// [child] coming in once, when it first shows, as row [index] of rows
/// coming in together ([Stagger]): for rows that appear by themselves, such
/// as those a fold opens, each its own clock. At once without animations.
class const StaggeredEntrance({
  /// Where it stands among the rows coming in, the first 0.
  required final int index,
  required final Widget child,
  super.key,
}) extends StatefulWidget {
  @override
  State<StaggeredEntrance> createState() => _StaggeredEntranceState();
}

class _StaggeredEntranceState()
    extends State<StaggeredEntrance>
    with SingleTickerProviderStateMixin {
  late final _total = Stagger.total(widget.index);
  late final _controller = AnimationController(vsync: this, duration: _total);
  late final _animation = Stagger.row(
    _controller,
    widget.index,
    total: _total,
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_controller.isDismissed) {
      if (MediaQuery.disableAnimationsOf(context)) {
        _controller.value = 1;
      } else {
        _controller.forward();
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      StaggeredRowTransition(animation: _animation, child: widget.child);
}
