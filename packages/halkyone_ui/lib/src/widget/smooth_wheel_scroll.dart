import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/rendering.dart' show ScrollDirection;
import 'package:flutter/widgets.dart';

/// A [ScrollController] whose scroll views glide a notch of a mouse's
/// wheel rather than jumping a whole step at once, as Flutter does on the
/// desktop (the developer's decision of 17 Nov 2026): each notch eases out
/// over [duration], and notches arriving meanwhile add to where it is
/// going, never beyond either end.
///
/// Only the wheel changes: Flutter hands a scroll view a wheel's notch as
/// [ScrollPosition.pointerScroll], which this controller's positions
/// animate. A touchpad's two fingers come as pan and zoom events, which
/// drag the view as a finger does; a finger, the keyboard and the
/// scrollbar move it as they did.
///
/// Given to a scroll view as its `controller`, as any other; a screen
/// keeping one disposes it.
class SmoothWheelScrollController({
  super.initialScrollOffset,
  super.keepScrollOffset,
  super.debugLabel,
  super.onAttach,
  super.onDetach,

  /// How long a notch glides.
  final Duration duration = const Duration(milliseconds: 150),

  /// How it glides: fast at first, easing into where it leads.
  final Curve curve = Curves.easeOut,
}) extends ScrollController {
  @override
  ScrollPosition createScrollPosition(
    ScrollPhysics physics,
    ScrollContext context,
    ScrollPosition? oldPosition,
  ) => _SmoothWheelPosition(
    physics: physics,
    context: context,
    initialPixels: initialScrollOffset,
    keepScrollOffset: keepScrollOffset,
    oldPosition: oldPosition,
    debugLabel: debugLabel,
    duration: duration,
    curve: curve,
  );
}

/// A position animating each notch of a wheel to where it leads, from
/// where the glide under way was going.
class _SmoothWheelPosition({
  required super.physics,
  required super.context,
  super.initialPixels,
  super.keepScrollOffset,
  super.oldPosition,
  super.debugLabel,
  required final Duration _duration,
  required final Curve _curve,
}) extends ScrollPositionWithSingleContext {
  /// Whether a glide is beginning, its activity not yet known.
  var _beginning = false;

  /// Where the glide under way leads.
  double? _target;

  /// The glide under way, to tell it from what another animation, a drag
  /// or a jump began since.
  ScrollActivity? _glide;

  @override
  void pointerScroll(double delta) {
    if (delta == 0) {
      super.pointerScroll(delta);
      return;
    }
    final gliding = _target != null && identical(activity, _glide);
    final from = gliding ? _target! : pixels;
    final target = math.min(
      math.max(from + delta, minScrollExtent),
      maxScrollExtent,
    );
    if (target == pixels && !gliding) {
      return;
    }
    _target = target;
    updateUserScrollDirection(
      delta > 0 ? ScrollDirection.reverse : ScrollDirection.forward,
    );
    _beginning = true;
    try {
      unawaited(animateTo(target, duration: _duration, curve: _curve));
    } finally {
      _beginning = false;
    }
    _glide = activity;
  }

  @override
  void beginActivity(ScrollActivity? newActivity) {
    super.beginActivity(newActivity);
    if (!_beginning && !identical(newActivity, _glide)) {
      // A drag, a jump or another animation: the next notch starts from
      // where the view is.
      _target = null;
      _glide = null;
    }
  }
}
