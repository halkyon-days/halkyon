import 'package:halkyone_halkyon_flutter/src/core/theme/halkyon_colors.dart';
import 'package:halkyone_halkyon_flutter/src/feature/study/model/rating.dart';
import 'package:halkyone_ui/halkyone_ui.dart';
import 'package:material_ui/material_ui.dart';

/// On phones, [child], a card, can be swiped away to rate it: to the right
/// Good, to the left Bad. It follows the finger, tilting slightly, over a
/// tint of the rating it is heading for; let go past a quarter of the
/// window's width, or flung, it flies off and [onRated] is called, else it
/// springs back. Larger windows show [child] as it is.
class const SwipeToRate({
  /// The card.
  required final Widget child,

  /// Called with the rating once the card has flown off.
  required final ValueChanged<Rating> onRated,
  super.key,
}) extends StatefulWidget {
  @override
  State<SwipeToRate> createState() => _SwipeToRateState();
}

class _SwipeToRateState()
    extends State<SwipeToRate>
    with SingleTickerProviderStateMixin {
  /// How far along the window's width a card has to go to be rated.
  static const _rateFraction = 0.25;

  /// How fast a fling rates a card, wherever it is let go.
  static const _flingSpeed = 800.0;

  late final _settling = AnimationController(vsync: this)
    ..addStatusListener(_settled);
  var _dragX = 0.0;
  Animation<double>? _settle;
  Rating? _rating;

  @override
  void dispose() {
    _settling.dispose();
    super.dispose();
  }

  void _settled(AnimationStatus status) {
    if (status != AnimationStatus.completed || !mounted) {
      return;
    }
    if (_rating case final rating?) {
      widget.onRated(rating);
    } else {
      setState(() {
        _dragX = 0;
        _settle = null;
      });
    }
  }

  void _dragged(DragUpdateDetails details) {
    if (_rating == null) {
      setState(() {
        _settle = null;
        _dragX += details.delta.dx;
      });
    }
  }

  void _let(DragEndDetails details) {
    if (_rating != null) {
      return;
    }
    final width = MediaQuery.sizeOf(context).width;
    final speed = details.velocity.pixelsPerSecond.dx;
    final far = width * _rateFraction;
    if (_dragX > far || speed > _flingSpeed) {
      _fly(to: width * 1.2, rating: Rating.good);
    } else if (_dragX < -far || speed < -_flingSpeed) {
      _fly(to: -width * 1.2, rating: Rating.again);
    } else {
      _fly(to: 0, rating: null);
    }
  }

  void _fly({required double to, required Rating? rating}) {
    _settling.duration = rating == null
        ? const Duration(milliseconds: 180)
        : const Duration(milliseconds: 220);
    setState(() {
      _rating = rating;
      _settle = Tween(begin: _dragX, end: to).animate(
        CurvedAnimation(parent: _settling, curve: Curves.easeOutCubic),
      );
    });
    _settling.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    final child = RepaintBoundary(child: widget.child);
    if (context.windowSize != WindowSize.compact) {
      return child;
    }
    final colors = Theme.of(context).halkyonColors;
    final width = MediaQuery.sizeOf(context).width;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onHorizontalDragUpdate: _dragged,
      onHorizontalDragEnd: _let,
      child: AnimatedBuilder(
        animation: _settling,
        builder: (context, child) {
          final x = _settle?.value ?? _dragX;
          final progress = (x.abs() / (width * _rateFraction)).clamp(0.0, 1.0);
          return Stack(
            children: [
              if (progress >= 0.02)
                Positioned.fill(
                  child: IgnorePointer(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: (x > 0 ? colors.fsrsGood : colors.fsrsAgain)
                            .withValues(alpha: 0.15 * progress),
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                  ),
                ),
              Transform.translate(
                offset: Offset(x, 0),
                child: Transform.rotate(
                  angle: x / width * 0.08,
                  alignment: Alignment.bottomCenter,
                  child: child,
                ),
              ),
            ],
          );
        },
        child: child,
      ),
    );
  }
}
