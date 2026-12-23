import 'dart:async';

import 'package:expressive_loading_indicator/expressive_loading_indicator.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// The app's spinner for anything still loading: Material 3 Expressive's
/// morphing indicator, which Flutter doesn't ship yet. Every loading state
/// shows this widget, a button's too ([ButtonLoadingIndicator]) and pulling
/// a list down ([AppRefreshIndicator]), so swapping in the SDK's own
/// indicator one day changes one file. Determinate progress (a mastery
/// ring) stays a [CircularProgressIndicator].
class const AppLoadingIndicator({
  /// The side of its square; Material's 48 dp when null.
  final double? size,

  /// Its colour; the theme's primary colour when null.
  final Color? color,
  super.key,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => ExpressiveLoadingIndicator(
    color: color,
    constraints: switch (size) {
      final size? => BoxConstraints.tightFor(width: size, height: size),
      null => null,
    },
  );
}

/// The app's spinner in a button, in place of its icon or label while what
/// it started is under way: small, in the button's own colour.
class const ButtonLoadingIndicator({super.key}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => AppLoadingIndicator(
    size: 20,
    color:
        IconTheme.of(context).color ?? DefaultTextStyle.of(context).style.color,
  );
}

/// Pulling [child] down runs [onRefresh], the app's spinner showing
/// meanwhile, as Material 3 Expressive's pull to refresh has it: in a small
/// round container that comes down with the pull and stays while it
/// refreshes. Flutter's own [RefreshIndicator] draws the older spinner, so
/// it only does the pulling here (its `noSpinner` kind). A pull far enough
/// to refresh ticks, lightly, as a choice on the navigation bar does.
class const AppRefreshIndicator({
  required final RefreshCallback onRefresh,
  required final Widget child,
  super.key,
}) extends StatefulWidget {
  /// How far down the container comes at most, and stays while refreshing.
  static const restingTop = 24.0;

  /// The container's side.
  static const containerSize = 44.0;

  @override
  State<AppRefreshIndicator> createState() => _AppRefreshIndicatorState();
}

class _AppRefreshIndicatorState() extends State<AppRefreshIndicator> {
  RefreshIndicatorStatus? _status;

  /// How far the list was pulled past its top, in logical pixels.
  var _pulled = 0.0;

  bool _tracked(ScrollNotification notification) {
    if (notification.depth != 0 || notification.metrics.axis != Axis.vertical) {
      return false;
    }
    switch (notification) {
      case ScrollStartNotification():
        if (_status != RefreshIndicatorStatus.refresh) {
          _pulled = 0;
        }
      case OverscrollNotification(:final overscroll)
          when overscroll < 0 && notification.metrics.extentBefore == 0:
        setState(() => _pulled -= overscroll);
      case ScrollUpdateNotification(:final scrollDelta?)
          when _pulled > 0 && scrollDelta > 0:
        setState(() => _pulled = (_pulled - scrollDelta).clamp(0, _pulled));
      // A list that bounces (iOS) goes past its top by itself.
      case ScrollUpdateNotification(:final metrics)
          when metrics.pixels < metrics.minScrollExtent:
        setState(() => _pulled = metrics.minScrollExtent - metrics.pixels);
      default:
        break;
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final status = _status;
    final refreshing =
        status == RefreshIndicatorStatus.refresh ||
        status == RefreshIndicatorStatus.snap;
    final pulling =
        status == RefreshIndicatorStatus.drag ||
        status == RefreshIndicatorStatus.armed;
    const size = AppRefreshIndicator.containerSize;
    // Comes down with the pull, half as fast as the finger, to rest.
    final top = refreshing
        ? AppRefreshIndicator.restingTop
        : (_pulled / 2 - size).clamp(-size, AppRefreshIndicator.restingTop);
    final shown = refreshing || (pulling && _pulled > 0);
    return Stack(
      children: [
        NotificationListener<ScrollNotification>(
          onNotification: _tracked,
          child: RefreshIndicator.noSpinner(
            onRefresh: widget.onRefresh,
            onStatusChange: (status) => setState(() {
              // Snapping back to refresh, or refreshing at once: let go
              // far enough, whichever comes first.
              const committed = {
                RefreshIndicatorStatus.snap,
                RefreshIndicatorStatus.refresh,
              };
              if (committed.contains(status) && !committed.contains(_status)) {
                unawaited(HapticFeedback.selectionClick());
              }
              _status = status;
              if (status == RefreshIndicatorStatus.done ||
                  status == RefreshIndicatorStatus.canceled) {
                _pulled = 0;
              }
            }),
            child: widget.child,
          ),
        ),
        Positioned(
          top: top,
          left: 0,
          right: 0,
          child: IgnorePointer(
            child: AnimatedOpacity(
              opacity: shown ? 1 : 0,
              duration: const Duration(milliseconds: 150),
              child: Center(
                child: Material(
                  color: colors.primaryContainer,
                  shape: const CircleBorder(),
                  elevation: 3,
                  child: SizedBox.square(
                    dimension: size,
                    child: Padding(
                      padding: const EdgeInsets.all(4),
                      child: shown
                          ? AppLoadingIndicator(
                              color: colors.onPrimaryContainer,
                            )
                          : null,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
