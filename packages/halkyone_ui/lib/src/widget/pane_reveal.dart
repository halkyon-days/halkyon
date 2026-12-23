import 'package:material_ui/material_ui.dart';

/// A pane at the window's end coming in and going (the developer's, 17 Nov
/// 2026): opened, it widens from nothing to [width] and the body beside it
/// narrows; closed, it narrows back to nothing as the body regains its
/// width, rather than either jumping. [child] is laid out at its full
/// [width] all along, aligned to the window's end and clipped, so that its
/// text never wraps anew while it moves; a closed pane's last child stays
/// built, and keeps its state, until it is gone. Where not [animate] (a
/// border being dragged, a layout changing with the window) and where the
/// system asks for no animations, it comes and goes at once; a new [width]
/// always applies at once.
class const PaneReveal({
  /// The pane; none where null.
  required final Widget? child,

  /// How wide the pane is, shown whole.
  required final double width,
  final bool animate = true,

  /// Whether the pane stands at the window's start, revealed from the
  /// rail's side outwards (Halkyon's assistant, 27 Nov 2026).
  final bool atStart = false,
  super.key,
}) extends StatefulWidget {
  /// How long it takes to open, and to close: Material 3's emphasized
  /// easing in about a quarter second, entering a little slower than it
  /// leaves.
  static const openDuration = Duration(milliseconds: 250);
  static const closeDuration = Duration(milliseconds: 200);

  @override
  State<PaneReveal> createState() => _PaneRevealState();
}

class _PaneRevealState()
    extends State<PaneReveal>
    with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
    vsync: this,
    duration: PaneReveal.openDuration,
    reverseDuration: PaneReveal.closeDuration,
  )..addStatusListener(_settled);

  late final _shown = CurvedAnimation(
    parent: _controller,
    curve: Easing.emphasizedDecelerate,
    reverseCurve: Easing.emphasizedAccelerate,
  );

  /// The pane shown, or going: the last child given.
  Widget? _last;

  @override
  void initState() {
    super.initState();
    // Not lazily: made at the first change, it would start where that
    // change ends.
    _last = widget.child;
    _controller.value = widget.child == null ? 0 : 1;
  }

  void _settled(AnimationStatus status) {
    if (mounted &&
        status.isDismissed &&
        widget.child == null &&
        _last != null) {
      setState(() => _last = null);
    }
  }

  @override
  void didUpdateWidget(PaneReveal oldWidget) {
    super.didUpdateWidget(oldWidget);
    final child = widget.child;
    if (child != null) {
      _last = child;
    }
    final animate = widget.animate && !MediaQuery.disableAnimationsOf(context);
    if (child != null) {
      if (!animate) {
        _controller.value = 1;
      } else if (!_controller.isForwardOrCompleted) {
        _controller.forward().ignore();
      }
    } else if (!animate) {
      // Closed, or going as the layout changed: gone at once.
      _last = null;
      _controller.value = 0;
    } else if (oldWidget.child != null) {
      _controller.reverse().ignore();
    }
  }

  @override
  void dispose() {
    _shown.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final child = _last;
    if (child == null) {
      return const SizedBox.shrink();
    }
    final width = widget.width;
    // The same widgets whether moving or not, so the pane keeps its state.
    return AnimatedBuilder(
      animation: _shown,
      builder: (context, child) {
        final shown = _shown.value.clamp(0.0, 1.0);
        return ClipRect(
          clipBehavior: shown < 1 ? Clip.hardEdge : Clip.none,
          child: SizedBox(
            width: width * shown,
            child: OverflowBox(
              alignment: widget.atStart
                  ? AlignmentDirectional.centerStart
                  : AlignmentDirectional.centerEnd,
              minWidth: width,
              maxWidth: width,
              // A pane going takes no more taps.
              child: IgnorePointer(
                ignoring: widget.child == null,
                child: child,
              ),
            ),
          ),
        );
      },
      child: child,
    );
  }
}
