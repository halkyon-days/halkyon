import 'dart:math' as math;

import 'package:halkyone_halkyon_flutter/src/feature/study/model/rating.dart';
import 'package:material_ui/material_ui.dart';

/// The card studied, [child], lying on a stack of those to come (the
/// developer's list of 17 Dec 2026): up to two of them peek out beneath
/// it, each a little narrower and lower. As another card is [shown], the
/// one before flies off, tilting, to the right when it was rated OK or
/// better and to the left when rated Bad, while the next rises from the
/// stack; one that left unrated (buried, deleted, taken back) fades. With
/// reduced motion the next card shows at once.
class const CardStack({
  /// Who the card shown is: another starts the change.
  required final Object shown,

  /// The card.
  required final Widget child,

  /// How many cards are still to come after it; up to two peek out.
  required final int behind,

  /// How the card [shown] last was rated as it left, if it was.
  required final Rating? Function(Object left) leftWith,

  /// Whether the cards to come peek out beneath it, room kept below the
  /// card for them however many there are: not for cards answered within
  /// themselves, whose ratings sit at their foot.
  final bool peeking = true,
  super.key,
}) extends StatefulWidget {
  /// The key of each card peeking out, for tests.
  static const peekKey = ValueKey('card-stack-peek');

  /// The room below the card the stack peeks out in.
  static const room = 16.0;

  /// How much narrower, on each side, and lower each card below is.
  static const _inset = 12.0;
  static const _drop = 8.0;

  @override
  State<CardStack> createState() => _CardStackState();
}

class _CardStackState()
    extends State<CardStack>
    with SingleTickerProviderStateMixin {
  late final _change = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 320),
  )..addStatusListener(_changed);

  /// The card leaving, while it does, and how it was rated.
  ({Object shown, Widget child, Rating? rating})? _leaving;

  @override
  void didUpdateWidget(CardStack oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.shown == widget.shown) {
      return;
    }
    if (MediaQuery.disableAnimationsOf(context)) {
      _leaving = null;
      _change.value = 1;
      return;
    }
    _leaving = (
      shown: oldWidget.shown,
      child: oldWidget.child,
      rating: widget.leftWith(oldWidget.shown),
    );
    _change.forward(from: 0);
  }

  void _changed(AnimationStatus status) {
    if (status == AnimationStatus.completed && _leaving != null && mounted) {
      setState(() => _leaving = null);
    }
  }

  @override
  void dispose() {
    _change.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final peeks = widget.peeking ? math.min(widget.behind, 2) : 0;
    return LayoutBuilder(
      builder: (context, constraints) => AnimatedBuilder(
        animation: _change,
        builder: (context, _) {
          final leaving = _leaving;
          final t = leaving == null
              ? 1.0
              : Curves.easeOutCubic.transform(_change.value);
          final width = constraints.maxWidth;
          return Stack(
            fit: StackFit.expand,
            children: [
              // The farthest first, so the nearer lies over it.
              for (var depth = peeks; depth >= 1; depth--)
                Positioned(
                  left: CardStack._inset * depth,
                  right: CardStack._inset * depth,
                  top: CardStack._drop * depth,
                  bottom: CardStack.room - CardStack._drop * depth,
                  child: DecoratedBox(
                    key: CardStack.peekKey,
                    decoration: BoxDecoration(
                      color: Color.lerp(
                        theme.colorScheme.surfaceContainerLow,
                        theme.colorScheme.surfaceContainerHighest,
                        depth / 2,
                      ),
                      border: Border.all(
                        color: theme.colorScheme.outlineVariant,
                      ),
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                ),
              Padding(
                padding: EdgeInsets.only(
                  bottom: widget.peeking ? CardStack.room : 0,
                ),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    // Each card keeps its place in the tree as it goes from
                    // shown to leaving, its state with it (a swipe's).
                    _placed(
                      shown: widget.shown,
                      leaving: false,
                      // Rising from where the nearest card below lay.
                      transform:
                          Matrix4.translationValues(
                            0,
                            CardStack._drop * (1 - t),
                            0,
                          )..scaleByDouble(
                            1 -
                                (1 - t) *
                                    2 *
                                    CardStack._inset /
                                    math.max(width, 1),
                            1 -
                                (1 - t) *
                                    2 *
                                    CardStack._inset /
                                    math.max(width, 1),
                            1,
                            1,
                          ),
                      child: widget.child,
                    ),
                    if (leaving != null)
                      _placed(
                        shown: leaving.shown,
                        leaving: true,
                        // Flown off to the side of its rating, tilting; faded
                        // when it had none.
                        transform: switch (leaving.rating) {
                          null => Matrix4.identity(),
                          final rating => Matrix4.translationValues(
                            _side(rating) * width * 1.2 * t,
                            0,
                            0,
                          )..rotateZ(_side(rating) * 0.12 * t),
                        },
                        opacity: leaving.rating == null ? 1 - t : 1,
                        child: leaving.child,
                      ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  /// Which way a card rated [rating] flies: Bad to the left, the others
  /// to the right, as a swipe rates them.
  static double _side(Rating rating) => rating == Rating.again ? -1 : 1;

  /// A card of the stack, the one [shown] or the one [leaving], placed by
  /// [transform] about its foot.
  static Widget _placed({
    required Object shown,
    required bool leaving,
    required Matrix4 transform,
    required Widget child,
    double opacity = 1,
  }) => KeyedSubtree(
    key: ValueKey(('shown', shown)),
    child: IgnorePointer(
      ignoring: leaving,
      child: ExcludeFocus(
        excluding: leaving,
        child: Opacity(
          opacity: opacity,
          child: Transform(
            transform: transform,
            alignment: Alignment.bottomCenter,
            child: child,
          ),
        ),
      ),
    ),
  );
}
