import 'dart:math' as math;

import 'package:halkyone_ui/src/widget/cut_text.dart';
import 'package:halkyone_ui/src/widget/haptics.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

/// A list pulled down from its top narrows itself, as Molly's chats pull
/// down to the unread ones (the developer's list of 17 Dec 2026): pulled
/// past [threshold], [label] says to let go, a tick marks it, and letting
/// go calls [onPulled]. Where pulling refreshes nothing, as the Library,
/// whose content syncs by itself.
///
/// [child] is the scrollable, at its top; its own pull shows the strip
/// above it where the platform stretches a list (iOS and macOS), and the
/// list moves down with the finger where it doesn't (Android and the
/// rest). [label] is what the strip says: given whether letting go acts.
class const PullToFilter({
  required final Widget child,
  required final VoidCallback onPulled,
  required final String Function({required bool armed}) label,
  final IconData icon = LucideIcons.listFilter,

  /// Whether pulling does anything.
  final bool enabled = true,
  super.key,
}) extends StatefulWidget {
  /// How far it is pulled before letting go acts.
  static const threshold = 72.0;

  @override
  State<PullToFilter> createState() => _PullToFilterState();
}

class _PullToFilterState()
    extends State<PullToFilter>
    with SingleTickerProviderStateMixin {
  /// How far the list stretched past its top by itself.
  double _stretched = 0;

  /// How far it was pulled where the list doesn't stretch, the list moved
  /// down by it; going back once let go.
  late final _pulled = AnimationController.unbounded(vsync: this);

  /// Whether a finger or a trackpad holds the list.
  var _holding = false;

  double get _pull => math.max(_stretched, _pulled.value);

  bool get _armed => _pull >= PullToFilter.threshold;

  @override
  void dispose() {
    _pulled.dispose();
    super.dispose();
  }

  void _setPulled(double value) {
    final armed = _armed;
    _pulled.value = value;
    _tickOnArming(armed);
  }

  void _setStretched(double value) {
    final armed = _armed;
    setState(() => _stretched = value);
    _tickOnArming(armed);
  }

  void _tickOnArming(bool before) {
    if (_holding && !before && _armed) {
      tick();
    }
  }

  bool _onScroll(ScrollNotification notification) {
    if (!widget.enabled ||
        notification.depth != 0 ||
        notification.metrics.axis != Axis.vertical) {
      return false;
    }
    final metrics = notification.metrics;
    switch (notification) {
      // A list that doesn't stretch: what goes past its top, held back.
      case OverscrollNotification(:final overscroll, dragDetails: _?)
          when overscroll < 0 && metrics.pixels <= metrics.minScrollExtent:
        _pulled.stop();
        _setPulled(_pulled.value - overscroll / 2);
      // Pushed back up while pulled: the pull goes first.
      case ScrollUpdateNotification(:final scrollDelta?, dragDetails: _?)
          when scrollDelta > 0 && _pulled.value > 0:
        _setPulled(math.max(0, _pulled.value - scrollDelta));
      // A list that stretches: how far it is past its top.
      case ScrollUpdateNotification():
        final past = metrics.minScrollExtent - metrics.pixels;
        if (past > 0 || _stretched > 0) {
          _setStretched(math.max(0, past));
        }
      default:
    }
    return false;
  }

  void _hold(PointerEvent _) => _holding = true;

  void _letGo(PointerEvent _) {
    if (!_holding) {
      return;
    }
    _holding = false;
    if (widget.enabled && _armed) {
      widget.onPulled();
    }
    if (_pulled.value > 0) {
      _pulled.animateTo(
        0,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOutCubic,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Listener(
      onPointerDown: _hold,
      onPointerPanZoomStart: _hold,
      onPointerUp: _letGo,
      onPointerCancel: _letGo,
      onPointerPanZoomEnd: _letGo,
      child: NotificationListener<ScrollNotification>(
        onNotification: _onScroll,
        child: AnimatedBuilder(
          animation: _pulled,
          child: widget.child,
          builder: (context, child) {
            final pull = _pull;
            return Stack(
              children: [
                Transform.translate(
                  offset: Offset(0, _pulled.value),
                  child: child,
                ),
                if (pull > 0)
                  Positioned(
                    top: 0,
                    left: 0,
                    right: 0,
                    height: pull,
                    child: ClipRect(
                      child: Opacity(
                        opacity: math.min(1, pull / PullToFilter.threshold),
                        child: Center(
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                widget.icon,
                                size: 18,
                                color: _armed
                                    ? theme.colorScheme.primary
                                    : theme.colorScheme.onSurfaceVariant,
                              ),
                              const SizedBox(width: 8),
                              Flexible(
                                child: CutText(
                                  widget.label(armed: _armed),
                                  maxLines: 1,
                                  style: theme.textTheme.labelLarge?.copyWith(
                                    color: _armed
                                        ? theme.colorScheme.primary
                                        : theme.colorScheme.onSurfaceVariant,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}
